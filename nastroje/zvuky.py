#!/usr/bin/env python3
"""Vyrobí všechny zvuky hry do složky zvuky/ (nic se nestahuje, jen se počítá).

Spuštění: python3 nastroje/zvuky.py
"""
import os
import shutil
import wave

import numpy as np
from scipy.signal import butter, lfilter

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "zvuky")
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def noise(seconds):
    return rng.uniform(-1, 1, int(RATE * seconds))


def band(x, low, high):
    b, a = butter(2, [low / (RATE / 2), min(high, RATE / 2 - 100) / (RATE / 2)], "bandpass")
    return lfilter(b, a, x)


def low(x, cut):
    b, a = butter(2, cut / (RATE / 2), "low")
    return lfilter(b, a, x)


def high(x, cut):
    b, a = butter(2, cut / (RATE / 2), "high")
    return lfilter(b, a, x)


def decay(x, tau, attack=0.003):
    """Rychlý náběh a doznění s časovou konstantou tau."""
    s = np.arange(len(x)) / RATE
    return x * np.minimum(1.0, s / attack) * np.exp(-s / tau)


def bell(x, peak=0.5, width=0.25):
    """Zesílí a zeslabí plynule (švih, zasyčení)."""
    s = np.linspace(0, 1, len(x))
    return x * np.exp(-((s - peak) / width) ** 2)


def sweep(f0, f1, seconds, shape=np.sin):
    f = np.geomspace(f0, f1, int(RATE * seconds))
    return shape(2 * np.pi * np.cumsum(f) / RATE)


def saw(phase):
    return 2 * ((phase / (2 * np.pi)) % 1.0) - 1


def tone(freq, seconds, harmonics=(1.0,)):
    s = t(seconds)
    return sum(a * np.sin(2 * np.pi * freq * (i + 1) * s) for i, a in enumerate(harmonics))


def mix(*parts):
    """parts = (začátek v sekundách, signál)."""
    length = max(int(RATE * at) + len(x) for at, x in parts)
    out = np.zeros(length)
    for at, x in parts:
        start = int(RATE * at)
        out[start:start + len(x)] += x
    return out


def pluck(freq, seconds, soft=0.5):
    """Brnknutí tětivy (Karplus-Strong)."""
    period = int(RATE / freq)
    buf = low(noise(period / RATE + 0.01), 1000 + 6000 * soft)[:period]
    out = np.empty(int(RATE * seconds))
    for i in range(len(out)):
        out[i] = buf[i % period]
        buf[i % period] = 0.495 * (buf[i % period] + buf[(i + 1) % period])
    return out


def save(name, x, level=0.8):
    x = x - np.mean(x)
    peak = np.max(np.abs(x))
    x = x / peak * level
    # Krátké zeslabení na konci, ať nic nelupne.
    fade = min(len(x), int(RATE * 0.008))
    x[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())


def animal(f0, f1, seconds, rough=0.0, buzz=0.5, cut=1800, wobble=0.0):
    """Hlas zvířete: klouzavý tón s chrapotem."""
    n = int(RATE * seconds)
    f = np.geomspace(f0, f1, n) * (1 + wobble * np.sin(2 * np.pi * 11 * t(seconds)[:n]))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    x = (1 - buzz) * np.sin(phase) + buzz * saw(phase)
    if rough:
        am = low(noise(seconds)[:n], 60)
        x *= 1 + rough * am / (np.max(np.abs(am)) + 1e-9)
    x = low(x, cut)
    s = np.linspace(0, 1, n)
    return x * np.minimum(1, s * 14) * (1 - s) ** 0.7


def battle():
    save("throw", bell(band(noise(0.2), 500, 3000), 0.45, 0.22), 0.55)
    save("bow", mix((0, decay(pluck(150, 0.22, 0.7), 0.07)), (0, decay(band(noise(0.03), 1500, 6000), 0.008)),
                    (0.01, 0.3 * bell(band(noise(0.16), 1500, 7000), 0.3, 0.2))), 0.6)
    save("thud", mix((0, decay(sweep(170, 70, 0.16), 0.045)), (0, decay(band(noise(0.08), 200, 1400), 0.018))), 0.8)
    ring = tone(2350, 0.25, (1.0,)) + 0.7 * tone(3710, 0.25) + 0.4 * tone(5200, 0.25)
    save("blade", mix((0, bell(band(noise(0.12), 2500, 8000), 0.45, 0.2)), (0.05, 0.25 * decay(ring, 0.05))), 0.45)
    creak = low(saw(2 * np.pi * np.cumsum(np.linspace(38, 75, int(RATE * 0.28))) / RATE), 900)
    save("catapult", mix((0, 0.5 * bell(creak, 0.6, 0.35)), (0.26, decay(sweep(130, 55, 0.22), 0.06)),
                         (0.26, 0.7 * decay(band(noise(0.1), 150, 2000), 0.02)),
                         (0.27, 0.4 * bell(band(noise(0.2), 400, 2000), 0.35, 0.2))), 0.7)
    save("boom", mix((0, decay(sweep(110, 38, 0.55), 0.14)), (0, 0.9 * decay(low(noise(0.5), 700), 0.11)),
                     (0.05, 0.35 * decay(band(noise(0.45), 800, 3500), 0.12))), 0.9)
    save("net", mix((0, bell(band(noise(0.26), 900, 4500), 0.5, 0.25)), (0.17, 0.5 * decay(low(noise(0.1), 900), 0.025))), 0.55)
    save("musket", mix((0, decay(noise(0.05), 0.012, 0.001)), (0, 0.9 * decay(low(noise(0.4), 1600), 0.08)),
                       (0, 0.6 * decay(sweep(180, 60, 0.2), 0.05))), 0.85)
    save("cannon", mix((0, decay(noise(0.07), 0.02, 0.001)), (0, decay(sweep(95, 30, 0.9), 0.24)),
                       (0, 1.1 * decay(low(noise(0.9), 450), 0.22))), 0.95)
    hiss = band(noise(0.55), 1200, 6000) * np.linspace(0.25, 1.0, int(RATE * 0.55))
    save("rocket", bell(hiss, 0.55, 0.3) + 0.25 * bell(sweep(380, 1100, 0.55), 0.6, 0.25), 0.5)
    save("pop", mix((0, 0.5 * decay(low(noise(0.04), 1400), 0.01, 0.003)), (0, decay(low(noise(0.22), 900), 0.045)),
                    (0, 0.8 * decay(sweep(160, 60, 0.14), 0.035))), 0.55)
    save("hit", mix((0, decay(sweep(240, 110, 0.08), 0.022)), (0, 0.6 * decay(band(noise(0.05), 300, 2500), 0.01))), 0.45)
    save("splat", mix((0, decay(band(noise(0.2), 180, 1500), 0.05)), (0.04, 0.8 * decay(sweep(500, 90, 0.14), 0.04)),
                      (0.11, 0.4 * decay(band(noise(0.08), 600, 2500), 0.02))), 0.65)
    # Zvířata hluboko a tlumeně, ať nepíská v uších.
    save("wolf", mix((0, animal(300, 150, 0.3, rough=0.4, buzz=0.3, cut=900, wobble=0.04))), 0.38)
    save("boar", mix((0, animal(150, 230, 0.12, rough=0.8, buzz=0.85, cut=900)),
                     (0.11, animal(240, 105, 0.22, rough=0.9, buzz=0.85, cut=850))), 0.45)
    # Medvěd: hluboký dvojitý řev s chrapotem.
    save("bear", mix((0, animal(96, 150, 0.22, rough=1.0, buzz=0.9, cut=800)),
                     (0.18, animal(158, 62, 0.85, rough=1.0, buzz=0.9, cut=950) + 0.45 * bell(low(noise(0.85), 700), 0.3, 0.28))), 0.8)
    save("roar", animal(215, 82, 0.9, rough=1.0, buzz=0.8, cut=1500) + 0.35 * bell(band(noise(0.9), 250, 1800), 0.3, 0.3), 0.65)
    save("hiss", bell(band(noise(0.75), 700, 2200), 0.35, 0.3), 0.3)
    save("neigh", animal(440, 165, 0.6, rough=0.3, buzz=0.45, cut=1300, wobble=0.12), 0.34)
    save("bellow", mix((0, animal(190, 260, 0.2, buzz=0.6, cut=1100)), (0.18, animal(262, 135, 0.6, rough=0.3, buzz=0.6, cut=1100, wobble=0.03))), 0.55)
    # Rána tlapou: tupý úder a trhnutí.
    save("swipe", mix((0, bell(band(noise(0.16), 400, 3200), 0.4, 0.22)), (0.09, decay(sweep(150, 48, 0.22), 0.06)),
                      (0.09, 0.6 * decay(band(noise(0.14), 900, 4500), 0.04))), 0.75)
    save("hippo", mix((0, animal(105, 92, 0.2, rough=0.5, buzz=0.8, cut=700)),
                      (0.22, animal(120, 70, 0.34, rough=0.5, buzz=0.8, cut=700))), 0.75)
    trumpet = mix((0, animal(160, 290, 0.22, buzz=0.8, cut=1200, wobble=0.04)),
                  (0.2, animal(290, 110, 0.62, rough=0.4, buzz=0.8, cut=1100, wobble=0.06)))
    save("mammoth", trumpet, 0.6)
    drum = decay(sweep(120, 55, 0.3), 0.09) + 0.5 * decay(low(noise(0.3), 500), 0.05)
    save("alarm", mix((0, drum), (0.14, 0.9 * drum), (0, 0.25 * decay(tone(440, 0.4, (1, 0.5, 0.3)), 0.15, 0.02))), 0.85)

    lose()
    save("mud", mix((0, decay(low(noise(0.22), 600), 0.06, 0.02)), (0.03, 0.7 * decay(sweep(130, 320, 0.12), 0.05, 0.02))), 0.5)
    save("stake", mix((0, decay(band(noise(0.1), 250, 1400), 0.015)), (0.015, 0.5 * decay(band(noise(0.06), 400, 1800), 0.012)),
                      (0, 0.9 * decay(sweep(170, 80, 0.08), 0.025))), 0.45)


def lose():
    """Prohra, sladěná s animací: srdce dotluče a praskne, smečka rve tábor, nakonec smutné rohy."""
    own = np.random.default_rng(11)

    def hiss(seconds):
        return own.uniform(-1, 1, int(RATE * seconds))

    def drum(f0, seconds=0.7, tau=0.17):
        n = int(RATE * seconds)
        body = sweep(f0 * 1.6, f0, seconds) + 0.45 * sweep(f0 * 3.1, f0 * 2.0, seconds)
        skin = low(hiss(seconds)[:n], 700)
        return decay(body[:n], tau, 0.004) + 0.7 * decay(skin, tau * 0.35, 0.002)

    def horn(freq, seconds, attack=0.16, release=0.45):
        """Hebký roh: pár nízkých harmonických, mírné chvění, pomalý náběh."""
        s = t(seconds)
        vib = 0.0045 * np.sin(2 * np.pi * 4.6 * s) * np.minimum(1, s / 0.5)
        phase = 2 * np.pi * freq * np.cumsum(1 + vib) / RATE
        x = sum(a * np.sin(phase * k) for k, a in ((1, 1.0), (2, 0.5), (3, 0.28), (4, 0.12), (5, 0.06)))
        x = x + 0.5 * sum(a * np.sin(phase * 1.004 * k) for k, a in ((1, 1.0), (2, 0.4)))
        x = low(x, 1300)
        return x * np.minimum(1, s / attack) ** 1.5 * np.minimum(1, (seconds - s) / release)

    def hall(x, mix_=0.32):
        """Dozvuk, ať to zní v krajině a ne z krabičky."""
        out = np.concatenate([x, np.zeros(int(RATE * 0.9))])
        wet = np.zeros_like(out)
        for delay, gain in ((0.043, 0.74), (0.059, 0.71), (0.071, 0.68), (0.089, 0.64)):
            d = int(RATE * delay)
            line = np.zeros(d + 1)
            line[0], line[d] = 1.0, -gain
            wet += lfilter([0.0] * d + [1.0], line, out)
        return out + mix_ * low(wet, 1800) / 4

    beat = drum(92, 0.35, 0.07)
    burst = mix((0, drum(62, 1.2, 0.33)), (0, 0.55 * decay(low(hiss(0.8), 420), 0.2, 0.004)))
    # Tichý temný tón pod trháním tábora (a moll), pomalu sílí.
    dread = mix((0, horn(110, 3.6, 1.6, 0.9)), (0, 0.6 * horn(130.8, 3.6, 2.0, 0.9)), (0.4, 0.45 * horn(164.8, 3.2, 2.0, 0.9)))
    song = mix((0, horn(329.6, 0.62, 0.09, 0.2)), (0.52, horn(261.6, 0.62, 0.09, 0.2)), (1.04, horn(246.9, 0.5, 0.08, 0.2)),
               (1.48, horn(220, 1.5, 0.12, 1.1)),
               (0, 0.5 * horn(220, 1.1, 0.12, 0.3)), (1.04, 0.5 * horn(164.8, 0.55, 0.1, 0.25)),
               (1.48, 0.55 * horn(130.8, 1.5, 0.2, 1.1)), (1.48, 0.55 * horn(110, 1.5, 0.2, 1.1)))
    x = mix((0.0, 0.75 * beat), (0.22, 0.6 * beat), (0.55, 1.5 * burst), (1.0, 0.22 * dread),
            (4.1, 1.2 * drum(70, 1.0, 0.28)), (4.3, 0.55 * song), (5.78, 0.9 * drum(66, 1.0, 0.3)))
    save("lose", hall(x), 0.85)


def knock(freq, tau, seconds=0.14, click=0.8):
    """Rána do dřeva: dva rezonující tóny a klapnutí."""
    body = decay(tone(freq, seconds), tau, 0.001) + 0.5 * decay(tone(freq * 2.63, seconds), tau * 0.5, 0.001)
    return body + click * decay(band(noise(seconds), 900, 5000), 0.006, 0.001)


def hammers():
    """Dvě rány palicí, hra je náhodně střídá. A = dřevěná palice na kolík, B = kladivo na hřebík."""
    own = np.random.default_rng(3)

    def click(low_, high_, tau):
        return decay(band(own.uniform(-1, 1, int(RATE * 0.05)), low_, high_), tau, 0.001)

    def ring(freqs, taus, amps):
        s = t(0.25)
        return sum(a * np.sin(2 * np.pi * f * s) * np.exp(-s / tau) for f, tau, a in zip(freqs, taus, amps))

    def thud(f0, f1, tau):
        x = sweep(f0, f1, 0.18)
        return x * np.exp(-np.arange(len(x)) / RATE / tau)

    save("hammer", mix((0, 0.9 * thud(160, 80, 0.035)), (0, 0.5 * ring((212, 437, 731, 1190), (.040, .022, .013, .008), (1, .6, .35, .2))),
                       (0, 1.1 * click(250, 2600, 0.006))), 0.6)
    save("hammer2", mix((0, 0.9 * click(2000, 8000, 0.003)), (0, 0.35 * ring((2140, 3470, 5230), (.045, .03, .018), (1, .6, .35))),
                        (0, 0.6 * ring((190, 410), (.028, .016), (1, .6))), (0, 0.5 * thud(130, 70, 0.025))), 0.5)


def soft(freq, tau, seconds):
    """Hluboký kulatý tón s pozvolným náběhem, pro tlačítka a hlášení (ať neřežou do uší)."""
    s = t(seconds)
    x = np.sin(2 * np.pi * freq * s) + 0.18 * np.sin(4 * np.pi * freq * s) * np.exp(-s / (tau * 0.5))
    return low(x * np.minimum(1.0, s / 0.014) * np.exp(-s / tau), 1100)


def marimba(freq, seconds=0.45):
    """Měkký dřevěný tón."""
    s = t(seconds)
    x = np.sin(2 * np.pi * freq * s) * np.exp(-s / (seconds * 0.35)) + 0.35 * np.sin(2 * np.pi * freq * 3.93 * s) * np.exp(-s / 0.035)
    return x * np.minimum(1.0, s / 0.004)


def making():
    """Výroba nástrojů: ťuknutí kamene o kámen a teplé dřevěné "hotovo"."""
    own = np.random.default_rng(11)
    s = t(0.09)
    stone = sum(a * np.sin(2 * np.pi * f * s) * np.exp(-s / tau) for f, tau, a in ((1180, .012, 1.0), (2040, .008, .6), (3150, .005, .35)))
    grit = decay(band(own.uniform(-1, 1, len(s)), 900, 4200), 0.004, 0.0005)
    save("knap", mix((0, 0.7 * stone), (0, 0.8 * grit), (0.028, 0.18 * grit)), 0.34)
    # "Hotovo" je bubínek, vybraná varianta B.
    shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), "hotovo.wav"), os.path.join(OUT, "made.wav"))


def chop():
    """Sekera do kmene: ostré seknutí, dřevěné zadunění a zapraskání třísek."""
    own = np.random.default_rng(21)

    def hiss(seconds, low_, high_, tau, attack=0.0005):
        return decay(band(own.uniform(-1, 1, int(RATE * seconds)), low_, high_), tau, attack)

    cut = hiss(0.05, 1500, 7000, 0.006)
    wood = sum(a * decay(tone(f, 0.22), tau, 0.001) for f, tau, a in ((165, .060, 1.0), (392, .030, .7), (676, .018, .45), (1130, .010, .25)))
    thump = decay(sweep(120, 55, 0.16), 0.045)
    crackle = mix(*[(at, a * hiss(0.02, 900, 4500, 0.003)) for at, a in ((0.028, .5), (0.047, .32), (0.072, .2))])
    save("chop", mix((0, 1.1 * cut), (0.004, wood), (0.004, 0.9 * thump), (0, crackle)), 0.85)


def village():
    making()
    chop()
    rasp = band(noise(0.22), 1400, 5200) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 62 * t(0.22))))
    save("saw", bell(rasp, 0.5, 0.24), 0.32)
    hammers()
    crack = mix(*[(at, decay(band(noise(0.06), 500, 4000), 0.012)) for at in (0.0, 0.07, 0.12, 0.2, 0.27, 0.31, 0.37)])
    creak = bell(low(saw(2 * np.pi * np.cumsum(np.linspace(90, 40, int(RATE * 0.6))) / RATE), 700), 0.5, 0.3)
    leaves = bell(band(noise(0.75), 1800, 7000), 0.45, 0.25)
    save("fall", mix((0, 0.6 * creak), (0.15, 0.6 * crack), (0.55, 0.7 * leaves),
                     (0.8, decay(sweep(90, 35, 0.45), 0.12)), (0.8, 0.8 * decay(low(noise(0.45), 500), 0.1))), 0.75)
    save("log", mix((0, knock(150, 0.05, 0.22, 0.6)), (0.09, 0.6 * knock(175, 0.04, 0.18, 0.5))), 0.55)
    rustle = bell(band(noise(0.3), 2000, 8000), 0.3, 0.2) + bell(band(noise(0.3), 1500, 6000), 0.7, 0.14)
    save("rustle", rustle * (0.6 + 0.4 * np.abs(low(noise(0.3), 40)) * 12), 0.3)
    save("apple", mix((0, decay(sweep(420, 180, 0.09), 0.025)), (0, 0.3 * decay(band(noise(0.04), 900, 3000), 0.008))), 0.4)
    save("pig", mix((0, animal(210, 320, 0.11, rough=0.9, buzz=0.9, cut=1500)),
                    (0.15, animal(300, 180, 0.17, rough=0.9, buzz=0.9, cut=1300))), 0.4)
    cluck = lambda f: animal(f, f * 0.72, 0.07, buzz=0.6, cut=2800)
    save("chicken", mix((0, cluck(620)), (0.12, cluck(560)), (0.22, animal(520, 880, 0.14, buzz=0.55, cut=3200))), 0.35)

    save("cow", mix((0, animal(120, 165, 0.28, rough=0.25, buzz=0.85, cut=1100)), (0.24, animal(165, 105, 0.6, rough=0.3, buzz=0.85, cut=950))), 0.3)

    save("food", mix((0, soft(392, 0.07, 0.24)), (0.08, soft(523, 0.09, 0.32))), 0.24)
    save("wood", mix((0, soft(196, 0.05, 0.2)), (0.09, soft(247, 0.07, 0.26))), 0.3)
    save("done", mix((0, soft(262, 0.16, 0.4)), (0.13, soft(330, 0.16, 0.4)), (0.26, soft(392, 0.18, 0.45)),
                     (0.39, soft(523, 0.3, 0.8))), 0.42)
    save("newcomer", mix((0, soft(330, 0.14, 0.4)), (0.15, soft(440, 0.22, 0.65))), 0.34)

    # Ptáci: místo pískání hluboké krákání.
    def caw(f0, f1, seconds=0.09):
        return animal(f0, f1, seconds, rough=0.5, buzz=0.6, cut=1400)

    save("bird1", mix((0, caw(520, 390)), (0.13, caw(480, 330, 0.13))), 0.2)
    save("bird2", mix((0, caw(380, 300, 0.13)), (0.19, caw(420, 290)), (0.31, caw(400, 260, 0.11))), 0.2)


def themed():
    """Vlna, smrt zvířete, stavění jednotek a pastí, chrastění kostí. Vlastní náhoda, ostatní zvuky se nemění."""
    own = np.random.default_rng(31)

    def air(seconds):
        return own.uniform(-1, 1, int(RATE * seconds))

    def skin(pitch, tau=0.2):
        """Velký kožený buben."""
        body = decay(sweep(pitch * 1.5, pitch, 0.6), tau, 0.004) + 0.45 * decay(sweep(pitch * 2.4, pitch * 1.6, 0.6), tau * 0.4, 0.004)
        return body + 0.5 * decay(low(air(0.6), 900), 0.03, 0.002)

    def horn_note(freq, seconds):
        """Zvířecí roh: hluboký, s pozvolným náběhem, žádná trubka."""
        s = t(seconds)
        bend = 1.0 - 0.06 * np.exp(-s / 0.12) + 0.006 * np.sin(2 * np.pi * 4.5 * s)
        phase = 2 * np.pi * np.cumsum(freq * bend) / RATE
        x = low(0.55 * saw(phase) + 0.45 * np.sin(phase), 620) + 0.05 * band(air(seconds), 250, 900)
        return x * np.minimum(1, s / 0.16) * np.minimum(1, (seconds - s) / 0.35)

    # Začátek vlny: tři bubny a za nimi dlouhé zatroubení na roh.
    save("horn", mix((0, skin(62)), (0.24, 0.7 * skin(62)), (0.48, 1.1 * skin(52, 0.3)),
                     (0.5, 0.55 * horn_note(131, 1.1)), (0.5, 0.25 * horn_note(196, 1.1))), 0.55)
    # Zvíře padne: krátké zabručení, tupé žuchnutí a zašustění.
    groan = animal(150, 70, 0.24, rough=0.6, buzz=0.55, cut=600)
    save("die", mix((0, 0.55 * groan), (0.14, decay(sweep(105, 45, 0.25), 0.07)),
                    (0.14, 0.7 * decay(low(air(0.25), 420), 0.05)), (0.18, 0.18 * bell(band(air(0.2), 500, 1800), 0.3, 0.2))), 0.42)
    # Jednotka přišla na místo: dva kroky, zavrzání kůže a ťuknutí holí o zem.
    step = decay(low(air(0.09), 700), 0.018) + 0.8 * decay(sweep(130, 70, 0.09), 0.022)
    creak = bell(low(saw(2 * np.pi * np.cumsum(np.linspace(70, 105, int(RATE * 0.12))) / RATE), 700), 0.5, 0.25)
    save("build", mix((0, 0.8 * step), (0.11, step), (0.13, 0.22 * creak), (0.24, 0.7 * knock(190, 0.035, 0.14, 0.35))), 0.5)

    # Kůl: dvě krátká říznutí nože do dřeva a zaražení do země.
    def shave(seconds):
        grain = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(110, 190, int(RATE * seconds))) / RATE))
        return bell(band(air(seconds), 450, 2100) * grain, 0.55, 0.22)

    save("place_stake", mix((0, shave(0.11)), (0.13, 0.9 * shave(0.1)), (0.26, knock(150, 0.04, 0.16, 0.4)),
                            (0.26, 0.9 * decay(sweep(120, 55, 0.16), 0.04))), 0.55)

    # Bahno: čvachtnutí a pár bublin.
    squelch = bell(low(air(0.3), 1100) * (0.5 + np.abs(low(air(0.3), 28)) * 9), 0.3, 0.22)

    def bubble(freq):
        return decay(sweep(freq, freq * 2.1, 0.07), 0.025, 0.006)

    save("place_mud", mix((0, squelch), (0, 0.7 * decay(sweep(150, 60, 0.2), 0.05, 0.01)),
                          (0.17, 0.45 * bubble(170)), (0.27, 0.3 * bubble(230)), (0.34, 0.2 * bubble(200))), 0.55)

    # Málo masa: tři duté kosti klesajícím tónem.
    def bone(freq):
        s = t(0.16)
        x = sum(a * np.sin(2 * np.pi * freq * k * s) * np.exp(-s / tau) for k, tau, a in ((1.0, .045, 1.0), (2.76, .018, .45), (5.4, .007, .15)))
        return x * np.minimum(1.0, s / 0.001) + 0.35 * decay(band(air(0.16), 800, 2800), 0.005, 0.0008)

    save("bones", mix((0, bone(520)), (0.085, 0.85 * bone(430)), (0.18, bone(310))), 0.5)


def controls():
    # Trhání stanu, vrčení smečky a závěrečná rána.
    d = t(0.34)
    rip = band(noise(0.34), 500, 3200) * np.minimum(1.0, d / 0.02) * np.exp(-d / 0.11) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * (34 + 60 * d) * d)))
    save("rip", rip, 0.4)
    d = t(0.9)
    wob = 1.0 + 0.6 * np.sin(2 * np.pi * 27 * d)
    growl = (np.sin(2 * np.pi * 82 * d) + 0.6 * np.sin(2 * np.pi * 123 * d + 2.5 * np.sin(2 * np.pi * 31 * d))) * wob + low(noise(0.9), 420) * 1.6
    save("growl", low(growl, 650) * np.minimum(1.0, d / 0.09) * np.exp(-d / 0.4), 0.45)
    d = t(0.8)
    smash = low(noise(0.8), 900) * np.exp(-d / 0.13) + np.sin(2 * np.pi * 58 * d) * np.exp(-d / 0.2) * 1.4
    save("smash", smash, 0.6)
    save("tap", soft(262, 0.03, 0.12), 0.2)
    save("upgrade", mix((0, soft(262, 0.1, 0.28)), (0.1, soft(330, 0.1, 0.28)), (0.2, soft(392, 0.22, 0.6))), 0.36)


def trumpet():
    """Zatroubení parasaurolopha: dva duté tóny. Bez šumu, ať se nezmění ostatní zvuky."""
    def note(freq, seconds):
        s = t(seconds)
        phase = 2 * np.pi * np.cumsum(freq * (1.0 + 0.012 * np.sin(2 * np.pi * 6 * s))) / RATE
        x = low(0.5 * saw(phase) + 0.8 * np.sin(phase), 900)
        return x * np.minimum(1, s / 0.07) * np.minimum(1, (seconds - s) / 0.2)
    save("trumpet", mix((0, note(196, 0.4)), (0.34, note(262, 0.65))), 0.45)


def gags():
    """Hříčky: vítr se suchým keřem, sklapnutí krokodýla, šplouchnutí."""
    n = int(RATE * 2.8)
    s = np.linspace(0, 1, n)
    gust = band(noise(2.8), 180, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * 1.3 * s * 2.8)) + 0.35 * band(noise(2.8), 1200, 3200) * np.sin(np.pi * s) ** 3
    wind = gust * np.sin(np.pi * s) ** 1.2
    hop = lambda: decay(band(noise(0.09), 1200, 6000), 0.02)
    save("wind", mix((0, wind), *[(at, 0.55 * hop()) for at in (0.25, 0.62, 1.02, 1.4, 1.83, 2.2)]), 0.45)
    snap = lambda: mix((0, decay(band(noise(0.05), 600, 5000), 0.008)), (0, decay(sweep(240, 90, 0.12), 0.035)))
    save("snap", mix((0, snap()), (0.07, 0.6 * snap())), 0.6)
    splash = bell(band(noise(0.45), 700, 4500), 0.12, 0.3) * (1 - np.linspace(0, 1, int(RATE * 0.45)))
    save("splash", mix((0, splash), (0.05, 0.4 * decay(sweep(500, 900, 0.07), 0.025)), (0.2, 0.25 * decay(sweep(700, 1300, 0.05), 0.02))), 0.35)


def shooters():
    """Každý střelec zní maličko jinak."""
    twang = lambda f, d, s: decay(pluck(f, d, s), d / 3.2)
    air = lambda a, b, d, p=0.3: bell(band(noise(d), a, b), p, 0.2)
    tick = lambda a, b, tau: decay(band(noise(0.04), a, b), tau)
    save("sling", mix((0, 0.7 * air(300, 1400, 0.16, 0.6)), (0.09, air(700, 3600, 0.16, 0.4))), 0.5)
    save("atlatl", mix((0, tick(1500, 4000, 0.006)), (0.015, air(350, 2000, 0.26, 0.35))), 0.55)
    save("crossbow", mix((0, tick(2500, 8000, 0.005)), (0.008, twang(230, 0.16, 0.8)), (0.02, 0.25 * air(2000, 7000, 0.12))), 0.6)
    creak = low(saw(2 * np.pi * np.cumsum(np.linspace(90, 150, int(RATE * 0.09))) / RATE), 1500)
    save("gastra", mix((0, 0.4 * bell(creak, 0.5, 0.3)), (0.08, twang(118, 0.2, 0.6)), (0.09, 0.3 * air(1000, 5000, 0.13))), 0.6)
    save("oxy", mix((0, tick(900, 3000, 0.01)), (0.01, twang(92, 0.28, 0.6)), (0.03, 0.35 * air(800, 4000, 0.18))), 0.65)
    save("ballista", mix((0, decay(sweep(150, 60, 0.18), 0.05)), (0, twang(70, 0.34, 0.5)), (0.04, 0.4 * air(500, 2600, 0.22))), 0.7)


def surprises():
    """Ryba, opička a ťukání do kamene a do rudy."""
    out = mix((0, bell(band(noise(0.5), 500, 4000), 0.15, 0.3) * (1 - np.linspace(0, 1, int(RATE * 0.5)))),
              (0, 0.8 * decay(sweep(220, 620, 0.22), 0.09)), (0.28, 0.3 * decay(sweep(800, 1500, 0.05), 0.02)))
    save("leap", out, 0.6)
    fall = mix((0, decay(sweep(260, 60, 0.25), 0.08)), (0, decay(low(noise(0.6), 1800), 0.13)),
               (0.06, 0.6 * decay(band(noise(0.5), 1500, 6000), 0.12)), (0.34, 0.25 * decay(sweep(600, 1200, 0.05), 0.02)))
    save("plunge", fall, 0.7)
    chirp = lambda a, b: bell(sweep(a, b, 0.09), 0.4, 0.3)
    save("monkey", mix((0, chirp(700, 1150)), (0.13, chirp(750, 1300)), (0.27, chirp(1200, 850)), (0.38, chirp(800, 1400))), 0.3)
    save("knock_stone", mix((0, decay(band(noise(0.03), 1200, 4500), 0.006)), (0, 0.6 * decay(sweep(420, 320, 0.07), 0.016))), 0.35)
    ring = tone(1850, 0.3) + 0.6 * tone(2790, 0.3) + 0.3 * tone(4310, 0.3)
    save("knock_ore", mix((0, decay(band(noise(0.02), 2500, 7000), 0.004)), (0, 0.5 * decay(ring, 0.06))), 0.3)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    battle()
    village()
    controls()
    themed()
    trumpet()
    gags()
    shooters()
    surprises()
    names = sorted(f for f in os.listdir(OUT) if f.endswith(".wav"))
    print(len(names), "zvuků,", sum(os.path.getsize(os.path.join(OUT, f)) for f in names) // 1024, "KB")
