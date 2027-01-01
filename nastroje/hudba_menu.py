"""Hudba Údolí (Pastýř) a zvuky menu: smyčce, řeka a ptáci. Spouštět z kořene projektu."""
import importlib.util, os, subprocess, wave, pathlib
import numpy as np
from scipy.signal import butter, sosfilt
HERE = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('h', HERE / 'hudba.py'); h = importlib.util.module_from_spec(spec); spec.loader.exec_module(h)
SR = h.SR
os.makedirs('/tmp/hudba', exist_ok=True)
P = dict(C=0, Cs=1, D=2, Ds=3, E=4, F=5, Fs=6, G=7, Gs=8, A=9, Bb=10, B=11)

def tune(text):
    out = []
    for t in text.split():
        p, d = t.split(':')
        out.append((0 if p == '-' else 12 * (int(p[-1]) + 1) + P[p[:-1]], float(d)))
    return out

def chord(name):
    m = name.endswith('m'); r = name[:-1] if m else name
    root = 36 + P[r]
    return root, [root + 12, root + 19, root + 24, root + 24 + (3 if m else 4), root + 31]

def lead(s, name, text, vel, octave=0):
    h.melody(s, name, 0, [(p + 12 * octave if p else 0, d) for p, d in tune(text)], vel)

def pastyr():
    mel = ("E5:.5 A5:1.5 G5:1 E5:1  D5:.5 G5:1.5 D5:2  C5:1 E5:1 G5:1.5 E5:.5  D5:3 -:1  "
           "E5:.5 A5:1.5 B5:1 C6:1  B5:1.5 A5:.5 G5:2  A5:1 F5:1 C5:1 D5:1  A4:3 -:1")
    s = h.Song(84, 16)
    s.part('lead', 75, vol=.6, rev=.5, pan=.15); s.part('comp', 24, vol=.75, rev=.35, pan=-.2); s.part('basa', 32, vol=.6); s.part('bici', drums=True, vol=.4, rev=.3)
    lead(s, 'lead', mel + ' ' + mel, 78)
    for i in range(16):
        r, ch = chord('Am G C G Am G F Am'.split()[i % 8]); o = i * 4
        for beat, idx, length, vel in ((0,0,1,70), (.75,2,.5,50), (1,3,1,58), (2,1,1,62), (2.75,2,.5,48), (3,4,1,56)): s.add('comp', o + beat, ch[idx], length, vel)
        low = r - 12 if r > 43 else r
        s.add('basa', o, low, 1.8, 70); s.add('basa', o + 2, low + 7, 1.6, 58)
        for beat, pitch, vel in [(0, h.KICK, 52), (2, h.KICK, 40), (1, 37, 40), (3, 37, 46)] + [(j * .5, 70, 30) for j in range(8)]: s.add('bici', o + beat, pitch, .2, vel)
    return s

def smycce():
    mel = ("A4:.5 D5:.5 F5:.5 A5:.5 A5:1 F5:1  Bb5:.75 A5:.25 G5:.5 F5:.5 D5:2  C5:.5 F5:.5 A5:.5 C6:.5 C6:1 A5:1  G5:.5 A5:.5 G5:.5 F5:.5 E5:2  "
           "A4:.5 D5:.5 F5:.5 A5:.5 D6:1 C6:1  Bb5:1 D5:1 F5:1 Bb5:1  A5:1 G5:1 E5:1 Cs5:1  D5:3 -:1")
    s = h.Song(112, 8)
    s.part('lead', 40, vol=.6, rev=.5); s.part('druhy', 73, vol=.45, rev=.55, pan=.2); s.part('smyce', 48, vol=.55, rev=.5, pan=-.2); s.part('basa', 43, vol=.7, rev=.3); s.part('tymp', 47, vol=.45, rev=.45)
    lead(s, 'lead', mel, 84); lead(s, 'druhy', mel, 66, -1)
    for i, c in enumerate('Dm Bb F C Dm Bb A Dm'.split()):
        r, ch = chord(c); o = i * 4
        for j, v in enumerate((0,1,2,3,2,1,2,1)): s.add('smyce', o + j * .5, ch[v], .45, 62)
        low = r - 12 if r > 43 else r
        s.add('basa', o, low, 1.9, 82); s.add('basa', o + 2, low + 7, 1.9, 70)
        if i % 4 == 3: s.add('tymp', o, r, 1, 60)
    return s

def save(x, path):
    w = wave.open('/tmp/hudba/z.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((np.clip(x, -.98, .98) * 32767).astype(np.int16).tobytes()); w.close()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', '/tmp/hudba/z.wav', '-c:a', 'libvorbis', '-q:a', '4', path], check=True)

# ---------- ptáci ----------
def sweep(f0, f1, length, amp=1.0, vib=0.0, rate=38.0):
    k = int(length * SR); x = np.linspace(0, 1, k)
    f = f0 + (f1 - f0) * x + vib * np.sin(2 * np.pi * rate * x * length)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(ph) + .18 * np.sin(2 * ph)) * np.sin(np.pi * x) ** 1.5 * amp

def song(parts):
    """[(začátek v s, zvuk)] -> jeden pták"""
    out = np.zeros(int(max(t + len(y) / SR for t, y in parts) * SR) + 200)
    for t, y in parts:
        i = int(t * SR); out[i:i + len(y)] += y
    return out * (.5 / np.abs(out).max())

def sykora(r):
    f = r.uniform(3600, 4300); return song([(k * .42 + d, sweep(g, g, l)) for k in range(r.randint(2, 5)) for d, g, l in ((0, f, .11), (.15, f * .78, .14))])
def vrabec(r):
    t, p = 0, []
    for _ in range(r.randint(4, 8)): f = r.uniform(2600, 3800); p.append((t, sweep(f, f * r.uniform(1.2, 1.5), .05))); t += r.uniform(.09, .2)
    return song(p)
def skrivan(r):
    f = r.uniform(3000, 3800); t, p = 0, []
    for g in range(r.randint(2, 4)):
        base = f * r.uniform(.85, 1.2)
        for _ in range(r.randint(7, 14)): p.append((t, sweep(base * 1.2, base, .035, .8))); t += .046
        t += .08
    return song(p)
def kos(r):
    t, p = 0, []
    for _ in range(r.randint(4, 7)): f = r.uniform(1600, 2900); l = r.uniform(.12, .28); p.append((t, sweep(f, f * r.uniform(.75, 1.3), l, 1, 90))); t += l + r.uniform(.02, .09)
    return song(p)
def kukacka(r):
    f = r.uniform(690, 760)
    return song([(k * .95 + d, sweep(g, g * .985, l, a)) for k in range(r.randint(2, 4)) for d, g, l, a in ((0, f, .16, 1.0), (.27, f * .8, .3, .9))])
def hrdlicka(r):
    f = r.uniform(470, 540)
    return song([(k * 1.25 + d, sweep(g, g * 1.02, l, a, 9, 14)) for k in range(r.randint(2, 3)) for d, g, l, a in ((0, f, .22, .7), (.3, f * 1.12, .45, 1.0), (.82, f * .94, .22, .6))])
def slavik(r):
    f = r.uniform(2200, 2800); t, p = 0, []
    for _ in range(r.randint(3, 6)): p.append((t, sweep(f, f * 1.35, .13, .9))); t += .19
    for _ in range(r.randint(8, 14)): p.append((t, sweep(f * 1.7, f * .9, .028, .7))); t += .042
    p.append((t + .08, sweep(f * .8, f * 1.6, .3, 1, 60)))
    return song(p)
def datel(r):
    t, gap, p = 0, r.uniform(.052, .065), []
    body = r.uniform(850, 1150)
    for k in range(r.randint(13, 20)):
        n = int(.05 * SR); x = np.arange(n) / SR
        knock = np.sin(2 * np.pi * body * x) * np.exp(-x * 140) + .5 * np.sin(2 * np.pi * body * 2.7 * x) * np.exp(-x * 260) + .35 * r.randn(n) * np.exp(-x * 700)
        p.append((t, knock * max(.35, 1 - k * .035))); t += gap; gap *= .975
    return song(p)

BIRDS = [sykora, vrabec, skrivan, kos, kukacka, hrdlicka, slavik, datel]

def river(dur=20.0):
    r = np.random.RandomState(23); fade = int(1.5 * SR); k = int(dur * SR) + fade
    noise = r.randn(k)
    y = sosfilt(butter(2, [180, 900], 'bandpass', fs=SR, output='sos'), noise) * .05 + sosfilt(butter(2, [1200, 3800], 'bandpass', fs=SR, output='sos'), noise) * .014
    t = np.arange(k) / SR
    y *= 1 + .25 * np.sin(2 * np.pi * .25 * t) + .15 * np.sin(2 * np.pi * .7 * t + 1)
    for _ in range(int(dur * 22)):
        i = r.randint(0, k - 3000); l = r.randint(700, 2600); x = np.linspace(0, 1, l); f = r.uniform(350, 1100)
        y[i:i + l] += np.sin(2 * np.pi * np.cumsum(f * (1 + .8 * x)) / SR) * np.exp(-5 * x) * np.minimum(1, x * 20) * r.uniform(.006, .03)
    ramp = np.linspace(0, 1, fade)                     # konec přechází do začátku
    loop = y[:-fade].copy(); loop[:fade] = y[:fade] * ramp + y[-fade:] * (1 - ramp)
    return loop * 1.6

if __name__ == '__main__':
    h.mix(pastyr(), 'hudba/udoli.ogg')
    h.mix(smycce(), 'hudba/menu.ogg')
    os.makedirs('zvuky/menu', exist_ok=True)
    save(river(), 'zvuky/menu/reka.ogg')
    for n, bird in enumerate(BIRDS):
        for v in range(3):
            save(bird(np.random.RandomState(100 * n + v)), f'zvuky/menu/{bird.__name__}{v}.ogg')
    print('hotovo')
