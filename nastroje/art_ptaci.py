# Ptáci a obří vrány shora (hlava doprava). Stejné pomocníky jako zvířata.
import math, pathlib, random

exec(pathlib.Path('nastroje/art_zvirata.py').read_text().split('# ---------- VLK ----------')[0])
FLAP = 1.0

def feather(x0, y0, x1, y1, w, fill, sw=0.6):
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    n = math.hypot(x1 - x0, y1 - y0) or 1
    nx, ny = -(y1 - y0) / n * w / 2, (x1 - x0) / n * w / 2
    return shape([(x0, y0), (mx + nx, my + ny), (x1, y1), (mx - nx, my - ny)], fill, sw)


def flap(part):
    return f'<g transform="translate(0 32) scale(1 {FLAP}) translate(0 -32)">{part}</g>'


def wings(s, color, dark, span, chord, fingers, flight=None, sweep=6.0, root=36.0, ragged=0, seed=1):
    """Obě křídla shora. span = od osy ke špičce, chord = šířka u těla."""
    out = ''
    rng = random.Random(seed)
    for side in (-1, 1):
        y = lambda d: 32 + side * d
        tipx, tipd = root - sweep, span
        # letky na náběžné špičce (prsty)
        for i in range(fingers):
            k = i / max(fingers - 1, 1)
            x0, d0 = tipx + 2 - k * 7, tipd - 7 - k * 1.5
            x1, d1 = tipx + 4 - k * 15, tipd + 3.5 - k * 5.5
            out += feather(x0, y(d0), x1, y(d1), 4.0, dark)
        # zadní okraj z per
        n = 9
        for i in range(n):
            k = i / (n - 1)
            d = 4 + k * (span - 10)
            front = root + 3 - sweep * k * k * 0.6
            back = root - chord * (1 - 0.35 * k)
            jag = rng.uniform(-ragged, ragged)
            out += feather((front + back) / 2 + 2, y(d), back - 3.5 + jag, y(d + 3.5), 4.6, flight or dark)
        lead = [(root + 5, y(3)), (root + 6, y(span * 0.38)), (tipx + 7, y(span * 0.72)), (tipx + 3, y(span - 4)),
                (tipx - 5, y(span - 7)), (root - chord * 0.7, y(span * 0.6)), (root - chord + 1, y(span * 0.3)), (root - chord + 4, y(3))]
        out += shape(lead, s.ball(color), 0.95)
        out += line(f'M{root + 4} {y(5)} Q{root + 4.5} {y(span * .45)} {tipx + 3} {y(span - 6)}', shade(color, 0.28), 1.0, 0.7)
        for i in range(6):
            d = 7 + i * (span - 16) / 5
            out += line(f'M{root - 2 - i * sweep / 9} {y(d)} l{-chord * .45:.1f} {side * 1.6}', shade(color, -0.4), 0.55, 0.7)
    return flap(out)


def tail(s, color, length, width, start=22, feathers=5):
    out = ''
    for i in range(feathers):
        k = i / (feathers - 1) - 0.5
        out += feather(start + 3, 32 + k * 4, start - length + abs(k) * 4, 32 + k * width, 4.2, color)
    return out


def shadow(rx, ry, x=29, y=40):
    return ''


def eye(x, y, color, r=1.1):
    return ell(x, y, r, r, color, 0.45) + ell(x + 0.2, y, r * 0.45, r * 0.55, '#120c08') + ell(x + r * .4, y - r * .4, r * .22, r * .2, '#fff')


def pigeon():
    s = Svg(); c, d = '#8d97a8', '#545c6e'
    o = shadow(16, 9) + wings(s, c, d, 24, 13, 3, sweep=5, root=35)
    for side in (-1, 1):
        for x in (29.0, 25.5):
            o += flap(line(f'M{x} {32 + side * 5} q-2 {side * 7} -5 {side * 13}', '#2c3140', 1.6))
    o += tail(s, '#6a7285', 14, 13)
    o += line('M10 26.5 q3 5.5 0 11', '#2c3140', 2.0)
    o += shape(sym([(18, 32), (23, 26.5), (33, 25.5), (41, 28)]), s.ball(c), 0.9)
    o += shape(sym([(37, 28), (41, 27.5), (45, 29)]), s.ball('#4f8a6e'), 0.8) + ell(40.5, 32, 2.2, 3.6, '#7a5a92', 0, 0.8)
    o += ell(47, 32, 4.4, 4.0, s.ball('#77829a'), 0.9)
    o += poly([(50.6, 30.6), (55, 32), (50.6, 33.4)], '#3a3332', 0.6) + ell(50.6, 32, 1.1, 1.6, '#e8e2da', 0.3)
    o += eye(48.2, 29.6, '#e8802a', 0.95) + eye(48.2, 34.4, '#e8802a', 0.95)
    return s, o


def eagle():
    s = Svg(); c, d = '#6b4526', '#2f1d10'
    o = shadow(19, 12) + wings(s, c, d, 29, 17, 5, sweep=5, root=37)
    for side in (-1, 1):
        o += shape([(36, 32 + side * 5), (38, 32 + side * 13), (32, 32 + side * 16), (29, 32 + side * 7)], '#a06f36', 0, o=0.85)
    o += tail(s, '#4a2f1a', 16, 17)
    o += line('M8.5 27 q2.5 5 0 10', '#c9b07a', 1.6)
    o += shape(sym([(19, 32), (23, 25.5), (33, 24), (43, 27.5)]), s.ball(c), 0.95)
    o += fur(sym([(20, 32), (25, 27), (34, 26), (42, 29)]), 40, [d, '#a37a48'], 2.6, backward, 0.55, 3)
    for side in (lambda q: q, flip):
        o += poly(side([(24, 27), (18.5, 23.5), (21, 27.5)]), '#e0a521', 0.6)
    o += shape(sym([(39, 28), (44, 26.5), (50, 28), (52.5, 30)]), s.ball('#c99a4a'), 0.95)
    o += fur(sym([(39.5, 28.5), (44, 27.5), (49, 28.5)]), 22, ['#8a622c', '#e8c470'], 2.2, backward, 0.5, 5)
    o += shape([(51, 29.4), (55.5, 30), (59.5, 32.4), (58.6, 35), (57, 33.4), (51, 34.2)], '#e8b02a', 0.8)
    o += shape([(56.6, 31), (59.6, 32.5), (58.4, 35), (56.8, 33.2)], '#3a2c14', 0.3)
    o += eye(49.4, 29.0, '#f2c22c') + line('M47.6 27.2 l4.4 1.2', d, 1.1) + eye(49.4, 35.0, '#f2c22c') + line('M47.6 36.8 l4.4 -1.2', d, 1.1)
    return s, o


def vulture():
    s = Svg(); c, d = '#5c4a3c', '#271e17'
    o = shadow(19, 13) + wings(s, c, d, 31, 19, 6, flight='#3b2e23', sweep=2, root=37)
    o += tail(s, '#33271d', 13, 14)
    o += shape(sym([(18, 32), (22, 24.5), (32, 23), (40, 26)]), s.ball(c), 0.95)
    o += fur(sym([(19, 32), (23, 26), (32, 25), (38, 28)]), 36, [d, '#8a735c'], 2.6, backward, 0.55, 9)
    ruff = [(39 + 4.6 * math.cos(a) * (1.0 if i % 2 else 0.72), 32 + 7.6 * math.sin(a) * (1.0 if i % 2 else 0.72)) for i, a in enumerate(x * math.tau / 20 for x in range(20))]
    o += poly(ruff, '#e6ded0', 0.6)
    o += shape(tube([(40, 32), (45, 29.6), (49, 31.2), (52, 32)], [4.6, 3.4, 3.2, 4.4]), s.ball('#d39a90'), 0.85)
    o += ell(52.6, 32, 4.2, 3.6, s.ball('#dca89c'), 0.9)
    o += shape([(55, 29.6), (59.6, 31), (61.4, 34), (59.4, 35), (58, 33.6), (55, 34.6)], '#c9b48a', 0.7)
    o += shape([(58.4, 31), (61.6, 33.4), (59.6, 35.4), (58.6, 33.2)], '#2e261c', 0.3)
    o += eye(53, 29.8, '#8a3a22', 0.95) + eye(53, 34.2, '#8a3a22', 0.95)
    o += line('M45 30 l1.5 1.5 M47.5 33 l1.5 -1', '#9a6660', 0.6)
    return s, o


def condor():
    s = Svg(); c, d = '#23222a', '#0f0e13'
    o = shadow(20, 14) + wings(s, c, d, 32.5, 20, 7, sweep=1, root=38)
    for side in (-1, 1):
        y = lambda v: 32 + side * v
        o += flap(shape([(34, y(9)), (36, y(17)), (33.5, y(25)), (28, y(27)), (24.5, y(19)), (26, y(10))], '#e9e6de', 0.6)
                  + ''.join(line(f'M{32 - i * .4} {y(11 + i * 4)} l-7 {side * 1.5}', '#55525c', 0.6) for i in range(4)))
    o += tail(s, d, 13, 16)
    o += shape(sym([(18, 32), (22, 24), (33, 22.5), (41, 26)]), s.ball(c), 0.95)
    o += fur(sym([(19, 32), (23, 26), (33, 25), (39, 28)]), 34, [d, '#4a4856'], 2.6, backward, 0.55, 15)
    ruff = [(40 + 4.4 * math.cos(a) * (1.0 if i % 2 else 0.74), 32 + 7.2 * math.sin(a) * (1.0 if i % 2 else 0.74)) for i, a in enumerate(x * math.tau / 22 for x in range(22))]
    o += poly(ruff, '#f4f1ea', 0.6)
    o += shape(tube([(42, 32), (47, 32), (52, 32)], [4.4, 3.8, 4.6]), s.ball('#a9606a'), 0.85)
    o += ell(52.8, 32, 4.4, 3.8, s.ball('#8c5a66'), 0.9)
    o += shape([(49.5, 30.6), (52, 29), (56, 30.6), (53, 32)], s.ball('#c0413a'), 0.7)
    o += shape([(55.6, 29.8), (60, 31), (62, 34), (60, 35.4), (58.6, 33.8), (55.6, 34.6)], '#d8cdb0', 0.7)
    o += eye(54, 29.8, '#e8e0c8', 0.9) + eye(54, 34.2, '#e8e0c8', 0.9)
    return s, o


def crow_a():
    s = Svg(); c, d = '#211e33', '#0b0912'
    o = shadow(22, 15) + wings(s, c, d, 32, 21, 7, sweep=8, root=39, ragged=2.0, seed=4)
    for side in (-1, 1):
        o += flap(line(f'M38 {32 + side * 6} Q37 {32 + side * 18} 29 {32 + side * 27}', '#5b4a9a', 1.8, 0.8)
                  + line(f'M34 {32 + side * 7} Q32 {32 + side * 15} 25 {32 + side * 22}', '#2e6a8a', 1.2, 0.7))
    o += tail(s, d, 18, 20, feathers=7)
    body = sym([(18, 32), (22, 24), (31, 21.5), (41, 25), (45, 28)])
    o += shape(body, s.ball(c), 1.0) + fur(body, 70, [d, '#4a4178'], 3.2, backward, 0.65, 8)
    head = sym([(40, 27), (45, 24.5), (50, 25.5), (53, 29)])
    o += shape(head, s.ball('#242036'), 1.0) + fur(head, 24, [d, '#4a4178'], 2.6, backward, 0.55, 6)
    o += shape([(50, 27.6), (56, 28), (63.4, 33), (62.6, 35.4), (60, 33.8), (50, 35.8)], s.ball('#4b4a52'), 0.9)
    o += line('M51 32 Q57 32.2 62.6 34', '#131118', 0.8)
    for y in (27.8, 36.6):
        o += ell(48.4, y, 2.6, 2.4, '#ff3b1f', 0, 0.28) + eye(48.4, y, '#ff4a26', 1.35)
    return s, o


def crow_b():
    """Prokletá vrána: potrhaná křídla, kostěná maska, rudá záře."""
    s = Svg(); c, d = '#1a1620', '#060509'
    o = ell(32, 32, 30, 30, '#7a1020', 0, 0.16) + shadow(22, 15) + wings(s, c, d, 32, 17, 8, sweep=11, root=40, ragged=5.0, seed=11)
    rng = random.Random(3)
    for side in (-1, 1):
        for _ in range(3):
            x, y = rng.uniform(26, 34), 32 + side * rng.uniform(11, 23)
            o += flap(shape([(x, y), (x - 4, y + side * 1), (x - 6, y + side * 4), (x - 2, y + side * 3)], '#3a2630', 0.4, o=0.9))
    o += tail(s, d, 19, 24, feathers=6)
    body = sym([(17, 32), (21, 23), (31, 20.5), (42, 24), (46, 28)])
    o += shape(body, s.ball(c), 1.0) + fur(body, 80, [d, '#3c2c46'], 3.6, backward, 0.7, 18)
    for x in (24, 29, 34):
        o += line(f'M{x} 27.5 Q{x + 3} 32 {x} 36.5', '#cfc6ac', 1.1, 0.75)
    o += line('M22 32 L40 32', '#cfc6ac', 1.3, 0.8)
    o += shape(sym([(40, 26.5), (46, 23.5), (51, 25.5), (54, 29)]), s.ball('#d6ccb0'), 1.0)
    o += shape([(51, 28), (57, 28.4), (63.6, 33.4), (62.4, 36), (60, 34), (51, 35.6)], s.ball('#c3b793'), 0.9)
    o += line('M52 32 Q58 32.4 62.8 34.4', '#57492f', 0.8) + line('M44 25 l3 4 l-2 3', '#57492f', 0.6)
    for y in (27.8, 36.4):
        o += ell(48.6, y, 2.4, 2.0, '#140a0c', 0.4) + ell(49, y, 1.1, 1.0, '#ff3b1f') + ell(49, y, 2.8, 2.6, '#ff3b1f', 0, 0.22)
    for side in (lambda q: q, flip):
        o += poly(side([(42, 26), (33, 18), (41, 22.5)]), d, 0.6) + poly(side([(45, 24.6), (40, 15), (48, 22.6)]), d, 0.6)
    return s, o




def skull_bird():
    s = Svg()
    o = ''
    for a, x, y in ((20, 17, 24), (-35, 46, 44), (70, 22, 45), (-10, 45, 20)):
        o += f'<g transform="rotate({a} {x} {y})">{feather(x - 6, y, x + 6, y, 4.4, "#4a4450")}</g>'
    o += shape([(20, 32), (25, 24), (34, 23.5), (39, 28), (39, 36), (34, 40.5), (25, 40)], s.ball('#e8e0c8'), 1.1)
    o += shape([(38, 29), (48, 29.6), (56, 32), (48, 34.4), (38, 35)], s.ball('#cfc4a4'), 1.0) + line('M39 32 L54 32', '#57492f', 0.8)
    for y in (28, 36):
        o += ell(31, y, 3.4, 3.0, '#2a2018')
    return s, o


def write_bird(name, made, px):
    s, body = made
    text = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="-5 -5 74 74">'
            f'<defs>{"".join(s.defs.values())}</defs>{body}</svg>')
    pathlib.Path(f'kresby/{name}.svg').write_text(text)


BIRDS = {'holub': (pigeon, 128), 'orel': (eagle, 192), 'sup': (vulture, 224), 'kondor': (condor, 256),
         'vrana_kralovna': (crow_a, 320), 'vrana_prokleta': (crow_b, 320), 'vranka': (crow_a, 128)}
for name, (make, px) in BIRDS.items():
    for i, k in enumerate((1.0, 0.86, 0.66, 0.86)):
        FLAP = k
        write_bird(f'{name}_{i}', make(), px)
    FLAP = 1.0
    write_bird(name, make(), px)
    # Sražený leží s roztaženými křídly, ztmavlý.
    s, o = make()
    write_bird(name + '_dead', (s, f'<g opacity="0.85">{o}</g>' + ''.join(line(f'M{x} {y} l3 3 m0 -3 l-3 3', '#120c08', 1.0) for x, y in ((49, 27), (49, 34)))), px)
    write_bird(name + '_skull', skull_bird(), 128)
