"""Skládá ukázky hudby (MIDI + FluidSynth). Ve hře: hudba/udoli=udoli1, soutez=soutez1, brod=pravek2, pravek=pravek1, les=les3."""
import mido, numpy as np, subprocess, wave, random, sys
from scipy.signal import butter, sosfilt, fftconvolve
SF = '/usr/share/sounds/sf2/FluidR3_GM.sf2'
SR = 44100
TPB = 480
rng = random.Random(1)
NOTE = dict(C=0, Cs=1, D=2, Eb=3, E=4, F=5, Fs=6, G=7, Ab=8, A=9, Bb=10, B=11)
def n(name, octave): return 12 * (octave + 1) + NOTE[name]
KICK, STICK, SNARE, CLAP, LFT, HAT, HFT, PHAT, LT, OHAT, LMT, HMT, CRASH, HT, RIDE = 36, 37, 38, 39, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51
TAMB, COW, HCONGA, LCONGA = 54, 56, 63, 64

class Song:
    def __init__(s, bpm, bars, swing=0.0):
        s.bpm, s.bars, s.swing = bpm, bars, swing
        s.parts = {}   # name -> dict(prog, amp, vol, pan, notes)
    def part(s, name, prog=0, amp=0.0, vol=1.0, pan=0.0, drums=False, rev=0.12, double=False):
        s.parts[name] = dict(prog=prog, amp=amp, vol=vol, pan=pan, drums=drums, rev=rev, double=double, notes=[])
    def add(s, name, beat, pitch, length, vel=90):
        # swing posouvá druhé osminy
        f = beat % 1
        if s.swing and abs(f - .5) < .01:
            beat += s.swing
        j = rng.uniform(-.008, .008)
        s.parts[name]['notes'].append((max(0, beat + j), pitch, length, max(1, min(127, int(vel + rng.uniform(-6, 6))))))
    def chord(s, name, beat, pitches, length, vel=90, strum=0.0):
        for i, p in enumerate(pitches):
            s.add(name, beat + i * strum, p, length - i * strum, vel)

def power(root): return [root, root + 7, root + 12]
def maj(root): return [root, root + 7, root + 12, root + 16, root + 19]
def mnr(root): return [root, root + 7, root + 12, root + 15, root + 19]

def render_part(song, p, loops=2):
    mid = mido.MidiFile(ticks_per_beat=TPB)
    tr = mido.MidiTrack(); mid.tracks.append(tr)
    tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(song.bpm)))
    ch = 9 if p['drums'] else 0
    if not p['drums']:
        tr.append(mido.Message('program_change', channel=ch, program=p['prog']))
    ev = []
    length = song.bars * 4
    for k in range(loops):
        for beat, pitch, dur, vel in p['notes']:
            a = int((beat + k * length) * TPB); b = int((beat + k * length + dur) * TPB)
            ev.append((a, 1, pitch, vel)); ev.append((max(a + 10, b - 2), 0, pitch, 0))
    ev.append((int((length * loops + 8) * TPB), 0, 0, 0))
    t = 0
    for at, on, pitch, vel in sorted(ev):
        tr.append(mido.Message('note_on' if on else 'note_off', channel=ch, note=pitch, velocity=vel, time=at - t)); t = at
    mid.save('/tmp/hudba/p.mid')
    subprocess.run(['fluidsynth', '-ni', '-g', '0.6', '-R', '0', '-C', '0', '-r', str(SR), '-F', '/tmp/hudba/p.wav', SF, '/tmp/hudba/p.mid'], check=True, capture_output=True)
    w = wave.open('/tmp/hudba/p.wav')
    x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).reshape(-1, 2).astype(np.float64) / 32768
    return x

def filt(x, kind, f):
    return sosfilt(butter(2, f, kind, fs=SR, output='sos'), x, axis=0)

def amp(x, gain):
    """Kytarový zesilovač: zkreslení a bedna."""
    m = filt(x.mean(axis=1), 'highpass', 110)
    m = m / (np.percentile(np.abs(m), 99.5) + 1e-9)
    y = np.tanh(gain * m + 0.15) - np.tanh(0.15)
    y = filt(y, 'highpass', 90)
    y = filt(y, 'lowpass', 4200); y = filt(y, 'lowpass', 5200)
    y = y + 0.5 * filt(y, 'bandpass', [600, 1600])
    return np.stack([y, y], axis=1)

ir_t = np.arange(int(SR * 1.3)) / SR
IR = np.random.RandomState(3).randn(len(ir_t), 2) * np.exp(-ir_t * 5.0)[:, None]
IR[:int(SR * .012)] = 0
IR = filt(IR, 'lowpass', 5000); IR /= np.sqrt((IR ** 2).sum(axis=0))

def mix(song, path):
    L = int(round(song.bars * 4 * 60 / song.bpm * SR))
    total = None; send = None
    for name, p in song.parts.items():
        x = render_part(song, p)
        if p['amp']:
            x = amp(x, p['amp'])
        x = x[:2 * L + SR * 3]
        x = np.pad(x, ((0, max(0, 2 * L + SR * 3 - len(x))), (0, 0)))
        loud = x[np.abs(x).max(axis=1) > .002]
        rms = np.sqrt((loud ** 2).mean()) if len(loud) else 1
        x = x * (0.1 * p['vol'] / (rms + 1e-9))
        if p['double']:
            d = int(.014 * SR)
            x = np.stack([x[:, 0], np.concatenate([np.zeros(d), x[:-d, 1]])], axis=1) * .9
        x = x * np.array([min(1, 1 - p['pan']), min(1, 1 + p['pan'])])
        total = x if total is None else total + x
        send = x * p['rev'] if send is None else send + x * p['rev']
    wet = np.stack([fftconvolve(send[:, c], IR[:, c])[:len(send)] for c in range(2)], axis=1)
    total = total + wet
    a = L - int(.03 * SR)          # řez těsně před první dobou, ať se neusekne nástup
    loop = filt(total[a - SR:a + L], 'highpass', 35)[SR:]
    loop = loop * (0.16 / np.sqrt((loop ** 2).mean()))
    loop = np.tanh(loop * 1.1) / 1.1
    loop *= 0.89 / max(0.89, np.abs(loop).max())
    k = 256                        # dorovnání švu, ať ve smyčce nelupne
    loop[-k:] += (loop[0] - loop[-1]) * np.linspace(0, 1, k)[:, None] ** 2
    w = wave.open('/tmp/hudba/l.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((loop * 32767).astype(np.int16).tobytes()); w.close()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/hudba/l.wav', '-c:a', 'libvorbis', '-q:a', '4', path], check=True)
    return L / SR

# ---------- pomocné vzory ----------
def beat(s, bar, kick, snare, hat=None, hv=62, kv=100, sv=92, name='bici'):
    o = bar * 4
    for b in kick: s.add(name, o + b, KICK, .25, kv)
    for b in snare: s.add(name, o + b, SNARE, .25, sv)
    for i, b in enumerate(hat or []): s.add(name, o + b, HAT, .2, hv + (8 if i % 2 == 0 else -6))

E8 = [i * .5 for i in range(8)]
E4 = [0, 1, 2, 3]

def bassline(s, bar, root, pattern, vel=88):
    for b, iv, d in pattern: s.add('basa', bar * 4 + b, root + iv, d, vel)

def melody(s, name, start, notes, vel=80):
    b = start
    for p, d in notes:
        if p: s.add(name, b, p, d * .95, vel)
        b += d

def fill(s, bar, at=3.0):
    for i, p in enumerate((HT, HMT, LT, LFT)): s.add('bici', bar * 4 + at + i * .25, p, .2, 80 + i * 6)

# ================= ÚDOLÍ: pohodový rock =================
def udoli1():
    s = Song(96, 8)
    s.part('kytara', 27, vol=.95, pan=-.25, rev=.25); s.part('basa', 33, vol=.85); s.part('bici', drums=True, vol=.75); s.part('solo', 26, amp=1.6, vol=.45, pan=.3, rev=.35)
    chords = [(n('G', 2), maj), (n('D', 2) , maj), (n('E', 2), mnr), (n('C', 3), maj)] * 2
    for i, (r, k) in enumerate(chords):
        c = k(r)
        for j, x in enumerate((0, 2, 3, 4, 2, 3, 4, 3)): s.add('kytara', i * 4 + j * .5, c[x % len(c)] + 12, 1.0, 74)
        bassline(s, i, r - 12 if r > 45 else r, [(0, 0, 1.4), (1.5, 0, .5), (2, 7, 1), (3, 0, 1)], 80)
        beat(s, i, [0, 2, 2.5], [1, 3], E8, 52, 84, 74)
    m = [(n('B', 4), 2), (n('A', 4), 1), (n('G', 4), 1), (n('A', 4), 3), (0, 1), (n('G', 4), 2), (n('E', 4), 2), (n('G', 4), 3), (0, 1)]
    melody(s, 'solo', 16, m, 70)
    return s

def udoli2():
    s = Song(104, 8, swing=.14)
    s.part('kytara', 27, amp=2.2, vol=.8, pan=-.2); s.part('basa', 33, vol=.9); s.part('bici', drums=True, vol=.8); s.part('klavir', 4, vol=.55, pan=.3, rev=.2)
    roots = [n('A', 2)] * 2 + [n('D', 3), n('A', 2)] + [n('G', 2), n('D', 3), n('A', 2), n('A', 2)]
    for i, r in enumerate(roots):
        for j in range(8):
            top = 7 if j % 4 < 2 else 9
            s.chord('kytara', i * 4 + j * .5, [r, r + top], .4, 80 if j % 2 == 0 else 62)
        bassline(s, i, r - 12 if r > 47 else r, [(0, 0, 1), (1, 4, 1), (2, 7, 1), (3, 9, 1)], 82)
        beat(s, i, [0, 2], [1, 3], E8, 54, 88, 80)
        for b in (1.5, 3.5): s.chord('klavir', i * 4 + b, [r + 24, r + 28, r + 31], .3, 62)
    fill(s, 7)
    return s

def udoli3():
    s = Song(82, 8)
    s.part('kytara', 25, vol=1.0, pan=-.2, rev=.25); s.part('basa', 33, vol=.8); s.part('bici', drums=True, vol=.6); s.part('solo', 26, amp=1.4, vol=.5, pan=.25, rev=.45); s.part('varhany', 16, vol=.25, rev=.3)
    chords = [(n('D', 3), maj), (n('A', 2), maj), (n('B', 2), mnr), (n('G', 2), maj)] * 2
    for i, (r, k) in enumerate(chords):
        c = k(r)
        for b, up in ((0, 0), (1, 0), (1.5, 1), (2.5, 1), (3, 0), (3.5, 1)):
            s.chord('kytara', i * 4 + b, list(reversed(c)) if up else c, .9, 60 if up else 74, .018)
        s.chord('varhany', i * 4, [c[2], c[3], c[4]], 3.9, 55)
        bassline(s, i, r - 12 if r > 45 else r, [(0, 0, 2.4), (2.5, 0, .5), (3, 7, 1)], 78)
        beat(s, i, [0, 2.5], [], E4, 46, 76)
        s.add('bici', i * 4 + 1, STICK, .2, 70); s.add('bici', i * 4 + 3, STICK, .2, 74)
    melody(s, 'solo', 0, [(n('Fs', 4), 3), (n('E', 4), 1), (n('E', 4), 4), (n('D', 4), 3), (n('Fs', 4), 1), (n('G', 4), 2), (n('A', 4), 2), (n('A', 4), 3), (n('B', 4), 1), (n('Cs', 5), 4), (n('D', 5), 3), (n('B', 4), 1), (n('A', 4), 4)], 68)
    return s

# ================= SOUTĚSKA: americký rock =================
def soutez1():
    s = Song(118, 8)
    s.part('kytara', 27, amp=5.0, vol=.85, double=True); s.part('basa', 34, vol=.9); s.part('bici', drums=True, vol=.85); s.part('solo', 26, amp=3.0, vol=.4, pan=.25, rev=.3)
    E = n('E', 2)
    for i in range(8):
        o = i * 4
        if i % 4 == 3:
            s.chord('kytara', o, power(n('G', 2)), 1.4); s.chord('kytara', o + 1.5, power(n('A', 2)), 1.4)
            s.chord('kytara', o + 3, power(E), .9)
            bassline(s, i, n('G', 1), [(0, 0, 1.4), (1.5, 2, 1.4), (3, -3, .9)])
        else:
            for b in (0, .5, 1): s.add('kytara', o + b, E, .3, 82)
            s.chord('kytara', o + 1.5, power(n('G', 2)), .4)
            for b in (2, 2.5): s.add('kytara', o + b, E, .3, 82)
            s.chord('kytara', o + 3, power(n('A', 2)), .9)
            bassline(s, i, n('E', 1), [(0, 0, .5), (.5, 0, .5), (1, 0, .5), (1.5, 3, .5), (2, 0, .5), (2.5, 0, .5), (3, 5, 1)])
        beat(s, i, [0, 2, 2.5], [1, 3], E8, 58)
    melody(s, 'solo', 16, [(n('E', 4), 1.5), (n('G', 4), .5), (n('A', 4), 2), (n('B', 4), 1), (n('A', 4), 1), (n('G', 4), 2), (n('E', 4), 1.5), (n('D', 4), .5), (n('E', 4), 6)], 76)
    fill(s, 7)
    return s

def soutez2():
    s = Song(124, 8, swing=.16)
    s.part('kytara', 27, amp=3.2, vol=.85, pan=-.25); s.part('basa', 33, vol=.95); s.part('bici', drums=True, vol=.85); s.part('harmonika', 22, vol=.45, pan=.3, rev=.25)
    A, D, E = n('A', 2), n('D', 3), n('E', 3)
    for i, r in enumerate([A, A, A, A, D, D, A, E]):
        for j in range(8):
            top = [7, 7, 9, 9, 10, 10, 9, 9][j]
            s.chord('kytara', i * 4 + j * .5, [r, r + top], .42, 84 if j % 2 == 0 else 66)
        low = r - 12 if r > 45 else r
        bassline(s, i, low, [(j, iv, .9) for j, iv in enumerate((0, 4, 7, 9))])
        beat(s, i, [0, 2], [1, 3], E8, 56, 96, 90)
        s.add('bici', i * 4 + 1, TAMB, .2, 50); s.add('bici', i * 4 + 3, TAMB, .2, 55)
    for st in (0, 8):
        melody(s, 'harmonika', st, [(0, .5), (n('C', 5), .5), (n('Cs', 5), .5), (n('E', 5), 1.5), (n('C', 5), .5), (n('A', 4), .5), (n('G', 4), 1), (n('A', 4), 3)], 72)
    fill(s, 7)
    return s

def soutez3():
    s = Song(108, 8)
    s.part('kytara', 25, vol=.95, pan=-.3); s.part('el', 27, amp=2.6, vol=.6, pan=.35); s.part('basa', 33, vol=.9); s.part('bici', drums=True, vol=.8); s.part('varhany', 18, vol=.35, rev=.3)
    D, C, G = n('D', 3), n('C', 3), n('G', 2)
    for i, r in enumerate([D, C, G, G] * 2):
        c = maj(r)
        for b in (0, .75, 1.5, 2, 2.5, 3.5): s.chord('kytara', i * 4 + b, c, .6, 72, .012)
        s.chord('varhany', i * 4, [c[2], c[3], c[4]], 3.9, 60)
        low = r - 12 if r > 45 else r
        bassline(s, i, low, [(0, 0, .75), (.75, 0, .75), (1.5, 7, .5), (2, 0, 1), (3, 4, .5), (3.5, 7, .5)])
        beat(s, i, [0, .75, 2, 2.75], [1, 3], E8, 52, 92, 88)
        for b, iv in ((1.5, 12), (1.75, 14), (2, 16), (3, 14), (3.5, 12)):
            if i % 2: s.add('el', i * 4 + b, r + iv + 12, .45, 72)
        if i % 2 == 0: s.chord('el', i * 4 + 2, power(r), 1.5, 70)
    return s

# ================= BROD: pochodový power metal =================
def gallop(s, name, bar, root, vel=86, chord=False):
    for b in range(4):
        for off, d, v in ((0, .28, vel), (.5, .14, vel - 14), (.75, .14, vel - 10)):
            if chord: s.chord(name, bar * 4 + b + off, power(root)[:2], d, v)
            else: s.add(name, bar * 4 + b + off, root, d, v)

def brod1():
    s = Song(116, 8)
    s.part('kytara', 27, amp=6.0, vol=.75, double=True); s.part('basa', 34, vol=.85); s.part('bici', drums=True, vol=.85)
    s.part('sbor', 52, vol=.6, rev=.45); s.part('zestoje', 61, vol=.45, pan=.2, rev=.3)
    roots = [n('D', 2), n('D', 2), n('Bb', 1) + 12, n('C', 2)] * 2
    for i, r in enumerate(roots):
        gallop(s, 'kytara', i, r, chord=True)
        gallop(s, 'basa', i, r - 12, 82)
        beat(s, i, [0, 1, 2, 3], [1, 3], None, kv=92, sv=96)
        for b in (0, .5, 1, 1.5, 2, 2.75, 3, 3.5): s.add('bici', i * 4 + b, RIDE if i >= 4 else HAT, .2, 58)
        minor = r == n('D', 2)
        s.chord('sbor', i * 4, [r + 24, r + 24 + (3 if minor else 4), r + 31], 3.9, 70)
    for b in (0, 16): s.add('bici', b, CRASH, 1, 80)
    melody(s, 'zestoje', 16, [(n('D', 4), 1.5), (n('E', 4), .5), (n('F', 4), 2), (n('A', 4), 3), (n('G', 4), 1), (n('F', 4), 2), (n('D', 4), 2), (n('E', 4), 2), (n('C', 4), 2)], 84)
    return s

def brod2():
    s = Song(132, 8)
    s.part('kytara', 27, amp=6.0, vol=.75, double=True); s.part('basa', 34, vol=.85); s.part('bici', drums=True, vol=.85)
    s.part('synt', 81, vol=.3, pan=.15, rev=.3); s.part('smyce', 48, vol=.45, rev=.4)
    roots = [n('E', 2), n('C', 2) + 12, n('D', 2), n('E', 2), n('E', 2), n('G', 2), n('D', 2), n('E', 2)]
    for i, r in enumerate(roots):
        for j in range(8):
            if j in (0, 3, 6): s.chord('kytara', i * 4 + j * .5, power(r), .6, 96)
            else: s.add('kytara', i * 4 + j * .5, r, .22, 74)
        for j in range(8): s.add('basa', i * 4 + j * .5, r - 12, .45, 84)
        beat(s, i, E8, [1, 3], E4, 56, 84, 96)
        s.chord('smyce', i * 4, [r + 24, r + 31, r + 36], 3.9, 62)
    tune = [(n('E', 5), 1), (n('B', 4), .5), (n('E', 5), .5), (n('G', 5), 1), (n('Fs', 5), 1), (n('E', 5), 2), (n('C', 5), 2), (n('D', 5), 1), (n('A', 4), .5), (n('D', 5), .5), (n('Fs', 5), 2), (n('E', 5), 4)]
    melody(s, 'synt', 0, tune, 80); melody(s, 'synt', 16, tune, 80)
    s.add('bici', 0, CRASH, 1, 84); s.add('bici', 16, CRASH, 1, 80); fill(s, 7)
    return s

def brod3():
    s = Song(100, 8)
    s.part('kytara', 27, amp=5.0, vol=.75, double=True); s.part('basa', 34, vol=.85); s.part('bici', drums=True, vol=.85)
    s.part('sbor', 52, vol=.75, rev=.5); s.part('rohy', 60, vol=.5, rev=.4); s.part('tympany', 47, vol=.55, rev=.4)
    roots = [n('A', 2), n('F', 2), n('C', 2) + 12, n('G', 2)] * 2
    for i, r in enumerate(roots):
        s.chord('kytara', i * 4, power(r), 1.9, 92)
        for b in (2, 2.5, 2.75, 3, 3.5): s.add('kytara', i * 4 + b, r, .2, 80)
        bassline(s, i, r - 12, [(0, 0, 1.9), (2, 0, .5), (2.5, 0, .5), (3, 0, .5), (3.5, 0, .5)])
        beat(s, i, [0, 2.5, 2.75], [2], E4, 52, 96, 100)
        for b in (3, 3.25, 3.5, 3.75): s.add('bici', i * 4 + b, SNARE, .1, 52 + int((b - 3) * 60))
        third = 3 if i % 4 == 0 else 4
        s.chord('sbor', i * 4, [r + 12, r + 24, r + 24 + third, r + 31], 3.9, 78)
        s.add('tympany', i * 4, r - 0, 1, 90)
    melody(s, 'rohy', 0, [(n('A', 3), 2), (n('C', 4), 1), (n('E', 4), 1), (n('F', 4), 3), (n('E', 4), 1), (n('E', 4), 2), (n('G', 4), 2), (n('D', 4), 4)] * 2, 82)
    return s

# ================= PRAVĚK: tři směry =================
def pravek1():   # kmenové bubny a kytara
    s = Song(98, 8)
    s.part('bici', drums=True, vol=1.0, rev=.3); s.part('basa', 33, vol=.8); s.part('kytara', 27, amp=3.5, vol=.55, double=True); s.part('fletna', 75, vol=.5, pan=.3, rev=.5)
    for i in range(8):
        o = i * 4
        for b, p, v in ((0, LFT, 110), (.75, LFT, 80), (1.5, LT, 90), (2, LFT, 105), (2.5, LMT, 74), (3, LT, 92), (3.5, HMT, 80)): s.add('bici', o + b, p, .3, v)
        for b in E8: s.add('bici', o + b + .25, HCONGA if int(b * 2) % 3 else LCONGA, .2, 56)
        for b in (0, 2): s.add('bici', o + b, KICK, .3, 90)
        r = n('D', 2) if i % 4 != 3 else n('F', 2)
        bassline(s, i, r - 12, [(0, 0, .75), (1.5, 0, .5), (2, 0, 1.5), (3.5, 3, .5)])
        if i >= 4: s.chord('kytara', o, power(r), 1.4, 90); s.add('kytara', o + 1.5, r, .4, 78); s.chord('kytara', o + 2, power(r), 1.8, 84)
    melody(s, 'fletna', 0, [(0, 2), (n('A', 4), .5), (n('C', 5), .5), (n('D', 5), 4), (0, 3), (n('F', 5), 1), (n('D', 5), .5), (n('C', 5), .5), (n('A', 4), 4), (0, 2)], 76)
    return s

def pravek2():   # pomalý těžký riff (stoner)
    s = Song(72, 4 * 2)
    s.part('kytara', 27, amp=7.0, vol=.85, double=True); s.part('basa', 33, amp=2.0, vol=.8); s.part('bici', drums=True, vol=.9, rev=.25)
    D = n('D', 2)
    for i in range(8):
        o = i * 4
        seq = [(0, 0, 1.2), (1.5, 0, .4), (2, 3, .9), (3, 5, .45), (3.5, 6, .45)] if i % 2 == 0 else [(0, 5, .9), (1, 3, .9), (2, 0, 1.9)]
        for b, iv, d in seq:
            s.chord('kytara', o + b, power(D + iv)[:2], d, 94)
            s.add('basa', o + b, D + iv - 12, d, 90)
        beat(s, i, [0, 1.5, 2.5], [1, 3], E4, 60, 104, 98)
        s.add('bici', o, CRASH if i % 4 == 0 else LFT, .5, 70)
    return s

def pravek3():   # lov: rychlé bubny, didgeridoo a kytara
    s = Song(112, 8)
    s.part('bici', drums=True, vol=1.0, rev=.25); s.part('dron', 109, vol=.5, rev=.3); s.part('basa', 33, vol=.8); s.part('kytara', 27, amp=4.0, vol=.55, pan=-.2); s.part('marimba', 12, vol=.55, pan=.3, rev=.3)
    for i in range(8):
        o = i * 4
        for j in range(16):
            p = [LFT, LCONGA, HCONGA, LT, HCONGA, LFT, LCONGA, HMT, LFT, HCONGA, LT, LCONGA, LFT, HCONGA, LT, HMT][j]
            s.add('bici', o + j * .25, p, .2, 98 if j % 4 == 0 else 60)
        for b in E4: s.add('bici', o + b, KICK, .2, 84)
        s.chord('dron', o, [n('E', 2), n('B', 2)], 3.9, 70)
        r = n('E', 2)
        bassline(s, i, r - 12, [(0, 0, .5), (.75, 0, .25), (1.5, 0, .5), (2, 3, .5), (3, 0, .5), (3.5, -2, .5)])
        if i % 2: 
            for b, iv in ((0, 0), (.5, 0), (1, 3), (1.5, 5), (2, 0), (3, 7)): s.add('kytara', o + b, r + iv, .4, 86)
        for b, p in ((0, 64), (.75, 67), (1.5, 64), (2.25, 71), (3, 69), (3.5, 67)): s.add('marimba', o + b, p, .3, 76)
    return s

# ================= TEMNÝ LES: metal =================
def les1():   # úplněk: pomalý temný metal se zvony
    s = Song(80, 8)
    s.part('kytara', 27, amp=8.0, vol=.75, double=True); s.part('basa', 34, vol=.85); s.part('bici', drums=True, vol=.85, rev=.25)
    s.part('zvony', 14, vol=.55, rev=.6); s.part('sbor', 52, vol=.55, rev=.6); s.part('cisty', 27, vol=.6, pan=.3, rev=.5)
    roots = [n('E', 2), n('F', 2), n('E', 2), n('C', 2) + 12] * 2
    for i, r in enumerate(roots):
        o = i * 4
        s.chord('kytara', o, power(r), 2.4, 96)
        for b in (2.5, 2.75, 3, 3.5): s.add('kytara', o + b, n('E', 2), .2, 76)
        bassline(s, i, r - 12, [(0, 0, 2.4), (2.5, 0, .25), (3, 0, .5)])
        beat(s, i, [0, .5, 2.5, 2.75], [2], E4, 58, 102, 102)
        s.chord('sbor', o, [r + 24, r + 27 if r != n('F', 2) else r + 28, r + 31], 3.9, 62)
        for j, p in enumerate((64, 71, 67, 71, 65, 71, 67, 71)): s.add('cisty', o + j * .5, p, .8, 56)
        if i % 2 == 0: s.add('zvony', o, n('E', 4), 4, 80)
    s.add('bici', 0, CRASH, 2, 82); s.add('bici', 16, CRASH, 2, 78)
    return s

def les2():   # hroby: rychlejší metal
    s = Song(140, 8)
    s.part('kytara', 27, amp=8.0, vol=.8, double=True); s.part('basa', 34, vol=.85); s.part('bici', drums=True, vol=.85); s.part('solo', 29, vol=.35, pan=.2, rev=.3)
    E = n('E', 2)
    for i in range(8):
        o = i * 4
        stab = [F for F in (1, 1)] 
        if i % 4 == 3:
            for b, iv in ((0, 6), (1, 5), (2, 3), (3, 1)): s.chord('kytara', o + b, power(E + iv), .8, 96); s.add('basa', o + b, E + iv - 12, .9, 90)
        else:
            gallop(s, 'kytara', i, E, 90)
            s.chord('kytara', o + 2, power(E + 1), .45, 100); s.chord('kytara', o + 3.5, power(E + 3), .45, 96)
            gallop(s, 'basa', i, E - 12, 84)
        beat(s, i, [0, .5, 1.5, 2, 2.5, 3.5], [1, 3], E8, 60, 94, 100)
    melody(s, 'solo', 16, [(n('E', 5), 2), (n('F', 5), 2), (n('G', 5), 3), (n('F', 5), 1), (n('E', 5), 2), (n('B', 4), 2), (n('C', 5), 2), (n('B', 4), 2)], 74)
    s.add('bici', 0, CRASH, 1, 84); fill(s, 7)
    return s

def les3():   # mlha: tichý strašidelný začátek a pak rána
    s = Song(92, 8)
    s.part('cisty', 27, vol=.9, pan=-.2, rev=.55); s.part('kytara', 27, amp=7.0, vol=.7, double=True); s.part('basa', 34, vol=.8); s.part('bici', drums=True, vol=.8, rev=.3); s.part('smyce', 49, vol=.45, rev=.5)
    roots = [n('B', 1) + 12, n('G', 2), n('E', 2), n('Fs', 2)] * 2
    for i, r in enumerate(roots):
        o = i * 4
        c = [r + 12, r + 19, r + 24, r + 27 if i % 4 != 3 else r + 28, r + 31]
        for j, x in enumerate((0, 2, 3, 4, 3, 2, 3, 1)): s.add('cisty', o + j * .5, c[x], 1.0, 66)
        s.chord('smyce', o, [c[2], c[3]], 3.9, 56)
        if i < 4:
            s.add('bici', o, KICK, .3, 80); s.add('bici', o + 2, STICK, .2, 60); s.add('basa', o, r - 12, 3.8, 70)
        else:
            s.chord('kytara', o, power(r), 1.4, 96)
            for b in (1.5, 2, 2.5, 3, 3.5): s.add('kytara', o + b, r, .28, 80)
            for j in range(8): s.add('basa', o + j * .5, r - 12, .45, 86)
            beat(s, i, [0, 1.5, 2, 3.5], [1, 3], E8, 56, 100, 98)
    fill(s, 3); s.add('bici', 16, CRASH, 2, 90)
    return s

TRACKS = [('udoli', 'Údolí', [(udoli1, 'Louka'), (udoli2, 'Pohodový šlapák'), (udoli3, 'U rybníka')]),
          ('soutez', 'Soutěska', [(soutez1, 'Dálnice'), (soutez2, 'Boogie v kaňonu'), (soutez3, 'Jižanský')]),
          ('brod', 'Brod', [(brod1, 'Pochod'), (brod2, 'Útok'), (brod3, 'Hymna')]),
          ('pravek', 'Pravěk', [(pravek1, 'Kmenové bubny'), (pravek2, 'Těžká stopa'), (pravek3, 'Lov')]),
          ('les', 'Temný les', [(les1, 'Úplněk'), (les2, 'Hroby'), (les3, 'Mlha')])]

if __name__ == '__main__':
    for key, title, items in TRACKS:
        for i, (f, name) in enumerate(items, 1):
            sec = mix(f(), f'/tmp/hudba/out/{key}{i}.ogg')
            print(title, i, name, round(sec, 1), 's', flush=True)
