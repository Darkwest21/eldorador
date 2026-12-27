"""Potvory z temného lesa (a lišaj, larva, sršeň do jiných map): pohled shora, hlava doprava.
Ke každé: stání, 10 snímků pohybu, poražená a to, co po ní zbude."""
import math
import pathlib
import random

from art_zvirata import O, IVORY, Svg, shade, shape, tube

BONE, BONE_D, FLESH = '#e9e1c6', '#a89e7f', '#6e1c1c'
TAU = math.tau


def ell(cx, cy, rx, ry, fill, extra=''):
    return f'<ellipse cx="{cx:.2f}" cy="{cy:.2f}" rx="{rx:.2f}" ry="{ry:.2f}" fill="{fill}" {extra}/>'


def ol(w=1.0, c=O):
    return f'stroke="{c}" stroke-width="{w}"'


def line(d, w=1.0, color=O):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def P(pts, fill, sw=0.9, stroke=O, extra=''):
    d = 'M' + ' L'.join(f'{x:.2f} {y:.2f}' for x, y in pts) + ' Z'
    st = f'stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"' if sw else 'stroke="none"'
    return f'<path d="{d}" fill="{fill}" {st} {extra}/>'


def glow(x, y, r, c):
    return (ell(x, y, r * 2.4, r * 2.4, c, 'opacity=".22"') + ell(x, y, r * 1.5, r * 1.5, c, 'opacity=".4"')
            + ell(x, y, r, r, c) + ell(x + r * .25, y - r * .25, r * .35, r * .35, '#ffffff'))


def both(fn):
    return fn(-1) + fn(1)


def swing(p, shift, k):
    return 0.0 if p is None else math.sin((p + shift) * TAU) * k


def save(name, s, body, box=64, k=0.9, px=256):
    half = box / 2
    pathlib.Path(f'kresby/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 {box} {box}">'
        f'<defs>{"".join(s.defs.values())}</defs><g transform="translate({half} {half}) scale({k}) translate({-half} {-half})">{body}</g></svg>')


def splat(color, seed, cx=32, cy=33, r=17):
    rng = random.Random(seed)
    out = ell(cx, cy, r, r * .62, color, 'opacity=".55"')
    for _ in range(16):
        a, d = rng.random() * TAU, rng.uniform(.7, 1.35) * r
        out += ell(cx + math.cos(a) * d, cy + math.sin(a) * d * .65, rng.uniform(.8, 2.6), rng.uniform(.6, 2.0), color, 'opacity=".6"')
    return out


def bone(a, b, w=1.6):
    d = f'M{a[0]:.2f} {a[1]:.2f} L{b[0]:.2f} {b[1]:.2f}'
    return (line(d, w + 1.2) + line(d, w, BONE)
            + ell(a[0], a[1], w * .7, w * .7, BONE, ol(.5)) + ell(b[0], b[1], w * .7, w * .7, BONE, ol(.5)))


def pile(seed, skull_x=36):
    """Hromádka kostí, co zbude."""
    s = Svg()
    rng = random.Random(seed)
    out = ''
    for _ in range(9):
        x, y, a = rng.uniform(18, 42), rng.uniform(24, 42), rng.random() * math.pi
        out += bone((x - math.cos(a) * 5, y - math.sin(a) * 5), (x + math.cos(a) * 5, y + math.sin(a) * 5), 1.4)
    out += ell(skull_x, 30, 6.4, 6, s.ball(BONE), ol(1)) + P([(skull_x + 4, 26.6), (skull_x + 12, 28.6), (skull_x + 12, 31.4), (skull_x + 4, 33.4)], BONE, .9)
    out += both(lambda k: ell(skull_x + 2.6, 30 + 2.4 * k, 1.8, 1.6, '#120807'))
    return s, out


# ---------- KOSTLIVÍ VLCI ----------
def wolf(p, flesh):
    s = Svg()
    eye = '#ff4a2a' if flesh else '#63d8ff'
    out = ''
    bob = swing(p, .1, .8)
    for hip, knee, paw, shift in (((40, 28), (44, 22), (48, 19), 0.0), ((40, 36), (44, 42), (48, 45), .5),
                                  ((19, 28), (21, 21), (16, 18), .5), ((19, 36), (21, 43), (16, 46), 0.0)):
        dx = swing(p, shift, 5.0)
        kn, pw = (knee[0] + dx * .5, knee[1]), (paw[0] + dx, paw[1])
        out += bone(hip, kn, 1.9) + bone(kn, pw, 1.7)
        for k in (-1.6, 0, 1.6):
            out += line(f'M{pw[0]:.2f} {pw[1]} l3.4 {k}', 1.8) + line(f'M{pw[0]:.2f} {pw[1]} l3.2 {k * .9}', .8, BONE)
    sway = swing(p, .3, 3.0)
    for i, (x, y) in enumerate(((14, 32), (11, 31.4), (8, 31), (5, 31.4), (2.6, 32.4))):
        out += ell(x, y + sway * i / 4, 1.6, 1.3, BONE, ol(.6))
    for x, w in ((24, 7.5), (28, 9), (32, 9.6), (36, 9)):
        for k in (-1, 1):
            d = f'M{x + 2} 32 Q{x + .5} {32 + k * w * .75} {x - 2.5} {32 + k * w}'
            out += line(d, 2.3) + line(d, 1.1, BONE)
    out += P([(17, 27.5), (22, 30), (22, 34), (17, 36.5), (19, 32)], s.ball(BONE), .8)
    for x in range(22, 45, 3):
        out += ell(x, 32, 1.8, 2.0, BONE, ol(.7))
    if flesh:
        rng = random.Random(5)
        for cx, cy, r in ((24, 27.4, 5), (33, 36.6, 5.8), (40, 27.4, 4.4), (15, 33.6, 3.6), (31, 27, 3.4)):
            pts = [(cx + math.cos(i / 9 * TAU) * r * rng.uniform(.6, 1.3), cy + math.sin(i / 9 * TAU) * r * rng.uniform(.55, 1.0)) for i in range(9)]
            out += P(pts, '#8f2a26', 1.0) + P([(cx + (x - cx) * .72, cy + (y - cy) * .72) for x, y in pts], s.ball('#4b4440'), 0)
            out += ''.join(line(f'M{cx + rng.uniform(-r, r) * .6:.1f} {cy + rng.uniform(-r, r) * .5:.1f} l-2.4 {rng.uniform(-.6, .6):.1f}', .5, '#8a8078') for _ in range(9))
    skull = [(43, 29), (46, 24.5), (50, 25), (54, 28.6), (62, 30), (63, 32), (62, 34), (54, 35.4), (50, 39), (46, 39.5), (43, 35)]
    head = P(skull, s.ball(BONE), 1.0)
    for k in (-1, 1):
        head += P([(46.4, 32 + 6.6 * k), (42, 32 + 11 * k), (49, 32 + 7.4 * k)], s.ball('#4b4440' if flesh else BONE), .8)
        head += ell(50, 32 + 3.4 * k, 2.3, 1.8, '#120807') + glow(50.4, 32 + 3.4 * k, .95, eye)
        head += line(f'M55 {32 + 3 * k} l1 {1.2 * k} l1.6 {-.6 * k} l1.4 {1 * k} l1.8 {-.8 * k}', .6)
    head += line('M52 32 L61 32', .5, BONE_D) + ell(61.6, 32, 1.0, 1.4, '#120807')
    return s, out + f'<g transform="translate({bob:.2f} 0)">{head}</g>'


# ---------- PAVOUCI ----------
def spider(p, kind):
    s = Svg()
    c = {'vdova': '#1c1a20', 'sklipkan': '#6a4526', 'pavoucek': '#141216'}[kind]
    w = {'vdova': (2.8, 2.2, 1.3), 'sklipkan': (5.0, 4.0, 2.8), 'pavoucek': (3.6, 2.8, 1.6)}[kind]
    out = ''
    legs = [((38, 28), (48, 14), (60, 10)), ((35, 28), (38, 9), (47, 3)), ((31, 28), (22, 9), (14, 5)), ((28, 29), (13, 16), (3, 14))]
    rng = random.Random(2)
    for i, (hip, knee, foot) in enumerate(legs):
        for k in (False, True):
            step = swing(p, .5 * ((i + k) % 2), 3.6)
            pts = [hip, (knee[0] + step * .6, knee[1]), (foot[0] + step, foot[1])]
            if k:
                pts = [(x, 64 - y) for x, y in pts]
            out += shape(tube(pts, list(w)), s.ball(shade(c, .06)), 0.8)
            out += ell(pts[1][0], pts[1][1], w[1] * .5, w[1] * .5, shade(c, .28))
            if kind == 'sklipkan':
                for j in range(14):
                    t = rng.random()
                    a, b = (pts[0], pts[1]) if j % 2 else (pts[1], pts[2])
                    x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                    out += line(f'M{x:.1f} {y:.1f} l{rng.uniform(-2.6, 2.6):.1f} {rng.uniform(-2.6, 2.6):.1f}', .45, '#c89a63')
    out += ell(20, 32, 13 if kind == 'vdova' else 12, 11 if kind == 'vdova' else 10, s.ball(c), ol(1.1))
    out += ell(36, 32, 8.4, 7.4, s.ball(shade(c, -.06)), ol(1.0))
    if kind == 'vdova':
        out += P([(14, 27), (26, 27), (21, 32), (26, 37), (14, 37), (19, 32)], '#d2232a', .7)
        eye = '#ff3b2f'
    elif kind == 'sklipkan':
        for _ in range(90):
            a, r = rng.random() * TAU, rng.random() ** .5
            x, y = 20 + math.cos(a) * 11 * r, 32 + math.sin(a) * 9 * r
            out += line(f'M{x:.1f} {y:.1f} l-2 {rng.uniform(-.8, .8):.1f}', .5, rng.choice(['#3a2415', '#b98a52']))
        out += line('M13 32 H28 M17 27 l3 5 l-3 5 M23 27 l3 5 l-3 5', 1.2, '#2b1a0e')
        eye = '#ffd23a'
    else:
        out += ell(17, 29, 4, 2.4, '#ffffff', 'opacity=".25"')
        eye = '#ff3b2f'
    for k in (-1, 1):
        out += P([(43, 32 + 2 * k), (48, 32 + 3.4 * k), (49.4, 32 + .8 * k)], '#2a1b16', .8)
        out += P([(48.4, 32 + 2.8 * k), (51.6, 32 + 1 * k), (49.4, 32 + .8 * k)], BONE, .5)
        out += glow(41.6, 32 + 2 * k, 1.15, eye) + glow(39.4, 32 + 4.4 * k, .7, eye)
    return s, out


def spider_dead(kind):
    s = Svg()
    c = {'vdova': '#1c1a20', 'sklipkan': '#6a4526', 'pavoucek': '#141216'}[kind]
    out = splat('#5a7a2a', 4)
    for x in (22, 29, 36, 42):
        for k in (-1, 1):
            out += shape(tube([(x, 32 + 5 * k), (x + 4, 32 + 17 * k), (x - 2, 32 + 9 * k)], [3.0, 2.2, .8]), s.ball(c), .8)
    out += ell(22, 32, 12, 10, s.ball(shade(c, .2)), ol(1.0)) + ell(38, 32, 8, 7, s.ball(shade(c, .1)), ol(1.0))
    out += line('M16 28 l12 8 M28 28 l-12 8', .8, shade(c, -.4))
    return s, out


# ---------- ŠNEK ----------
def snail(p):
    s = Svg()
    flesh = '#8a5a78'
    pull = swing(p, 0, 2.0)
    out = shape(tube([(2, 33), (14, 31.4), (30, 33)], [3, 9, 13]), '#d59ad0', 0, o=.45)
    out += shape(tube([(8 - pull, 32), (22, 32), (44, 32), (52 + pull, 32)], [2.4, 10, 12, 9]), s.ball(flesh), 1.0)
    for k in (-1, 1):
        tip = (58 + pull + swing(p, .25 * k, 1.4), 32 + 11 * k)
        out += shape(tube([(51 + pull, 32 + 3 * k), (55.6 + pull, 32 + 7 * k), tip], [3.4, 2.2, 1.8]), s.ball(flesh), 0.8) + glow(tip[0], tip[1], 1.5, '#63ff8a')
    out += line(f'M{53 + pull} 29.6 q3 2.4 0 4.8', .9)
    shell = ell(27, 32, 18, 17, s.ball('#4a3a52'), ol(1.2))
    pts = []
    for i in range(80):
        a, r = i / 80 * TAU * 2.4, 16 * (1 - i / 88)
        pts.append(f'{27 + math.cos(a) * r:.1f} {32 + math.sin(a) * r * .95:.1f}')
    shell += line('M' + ' L'.join(pts), 1.2, '#1f1526')
    for x, y, rot in ((22, 22, -25), (20, 42, 25), (35, 32, 0)):
        sk = ell(0, 0, 5.4, 5.0, s.ball(BONE), ol(.8)) + P([(2, -3.2), (7, -2), (7, 2), (2, 3.2)], BONE, .7)
        for k in (-1, 1):
            sk += ell(2, 2.1 * k, 1.5, 1.4, '#140a08')
        shell += f'<g transform="translate({x} {y}) rotate({rot})">{sk}</g>'
    return s, out + f'<g transform="translate({pull * .3:.2f} 0)">{shell}</g>'


def snail_dead():
    s = Svg()
    out = splat('#b06aa8', 7, 30, 34, 20)
    for pts in ([(10, 30), (22, 22), (27, 32), (16, 40)], [(28, 20), (42, 22), (38, 32), (30, 30)], [(32, 36), (46, 33), (44, 45), (32, 46)]):
        out += P(pts, s.ball('#4a3a52'), 1.1)
    for x, y in ((20, 31), (37, 27), (38, 40)):
        out += ell(x, y, 4.6, 4.2, s.ball(BONE), ol(.8)) + both(lambda k: ell(x + 1.6, y + 1.7 * k, 1.3, 1.2, '#140a08'))
    out += shape(tube([(36, 34), (48, 36), (56, 34)], [8, 6, 4]), s.ball('#8a5a78'), 1.0)
    return s, out


# ---------- ČERVI ----------
def worm(p, kind):
    s = Svg()
    out = ''
    n = 13
    pts = [(5 + i * 4.1, 32 + math.sin(i * .75 - (p or 0) * TAU) * 4.2 * (1 - i / 16)) for i in range(n)]
    c = '#d8d0ae' if kind == 'larva' else '#8d5560'
    for i, (x, y) in enumerate(pts):
        r = 3.0 + 5.4 * math.sin(math.pi * (i + 1.4) / (n + 2.6))
        out += ell(x, y, r * .8, r, s.ball(shade(c, -.04 if i % 2 else .06)), ol(0.9))
        out += line(f'M{x:.2f} {y - r * .8:.1f} q1.6 {r * .8:.1f} 0 {r * 1.6:.1f}', .5, shade(c, -.35))
        if kind == 'larva' and i in (3, 6, 8):
            out += ell(x, y - r * .3, 1.6, 1.3, '#9db04a', ol(.5))
    x, y = pts[-1]
    if kind == 'larva':
        out += ell(x + 4, y, 4.6, 4.8, s.ball('#5a3a24'), ol(.9))
        out += both(lambda k: ell(x + 5.4, y + 1.9 * k, .9, .8, '#110806') + P([(x + 7.4, y + 1.6 * k), (x + 11.4, y + 3.2 * k), (x + 9.4, y + .2 * k)], '#2a150c', .6))
    else:
        gape = 1.0 + .18 * math.sin((p or 0) * TAU * 2)
        out += ell(x + 4, y, 5.6, 7.0, s.ball('#a05a5e'), ol(1.0)) + ell(x + 5.6, y, 3.8, 5.2 * gape, '#2a0708', ol(.7))
        for i in range(12):
            a = i / 12 * TAU
            bx, by = x + 5.6 + math.cos(a) * 3.8, y + math.sin(a) * 5.2 * gape
            out += P([(bx - math.sin(a) * .9, by + math.cos(a) * .9), (x + 5.6 + math.cos(a) * 1.4, y + math.sin(a) * 2.0), (bx + math.sin(a) * .9, by - math.cos(a) * .9)], BONE, .35)
    return s, out


def worm_dead(kind):
    s = Svg()
    c = '#d8d0ae' if kind == 'larva' else '#8d5560'
    out = splat('#8fa83a' if kind == 'larva' else '#8f2a2a', 9)
    for part in ([(10, 26), (18, 33), (27, 34)], [(33, 33), (43, 30), (52, 37)]):
        out += shape(tube(part, [6, 11, 8]), s.ball(shade(c, -.15)), 1.0)
        for x, y in part:
            out += line(f'M{x} {y - 5} q2 5 0 10', .6, shade(c, -.45))
    return s, out


# ---------- ŠVÁB S LEBKOU ----------
def roach(p):
    s = Svg()
    c = '#1d1a17'
    out = ''
    for i, (hip, knee, foot) in enumerate((((38, 27), (46, 16), (55, 13)), ((31, 26), (30, 13), (35, 6)), ((25, 27), (14, 17), (4, 13)))):
        for k in (False, True):
            step = swing(p, .5 * ((i + k) % 2), 3.4)
            pts = [hip, (knee[0] + step * .6, knee[1]), (foot[0] + step, foot[1])]
            if k:
                pts = [(x, 64 - y) for x, y in pts]
            out += shape(tube(pts, [3.0, 2.0, 1.0]), shade(c, .18), .7)
    wave = swing(p, 0, 2.0)
    out += both(lambda k: line(f'M47 {32 + 3 * k} C54 {32 + 12 * k} 50 {32 + 24 * k + wave} 30 {32 + 28 * k + wave}', 1.0, shade(c, .3)))
    body = [(8, 32), (12, 24), (24, 21), (36, 22), (42, 26), (43, 32), (42, 38), (36, 42), (24, 43), (12, 40)]
    out += shape(body, s.ball(c), 1.1)
    out += line('M9 32 L38 32', .9, '#000000') + both(lambda k: line(f'M38 {32 + 2 * k} Q24 {32 + 7 * k} 12 {32 + 4 * k}', .7, shade(c, .3)))
    out += ell(22, 26.5, 9, 2.0, '#ffffff', 'opacity=".22"')
    out += shape([(36, 25), (44, 23), (48, 28), (49, 32), (48, 36), (44, 41), (36, 39), (38, 32)], s.ball(shade(c, .1)), 1.0)
    out += ell(49.5, 32, 3.6, 4.4, s.ball(shade(c, -.1)), ol(.8))
    out += both(lambda k: glow(50.6, 32 + 2.6 * k, .8, '#ff3b2f'))
    out += both(lambda k: P([(52.4, 32 + 1.2 * k), (56, 32 + 2.6 * k), (54, 32 + .2 * k)], '#2a150c', .5))
    out += ell(24, 32, 6.4, 6.0, s.ball(BONE), ol(.7)) + P([(28, 29), (33, 30), (33, 34), (28, 35)], BONE, .6)
    out += both(lambda k: ell(26, 32 + 2.6 * k, 1.8, 1.6, '#120807'))
    return s, out


def roach_dead():
    s = Svg()
    out = splat('#7a8a2a', 11)
    for x in (22, 30, 38):
        for k in (-1, 1):
            out += shape(tube([(x, 32 + 6 * k), (x + 5, 32 + 17 * k), (x + 1, 32 + 11 * k)], [2.6, 1.8, .8]), '#3a3530', .7)
    out += ell(27, 32, 17, 11, s.ball('#6a5a48'), ol(1.1))
    for x in range(16, 40, 5):
        out += line(f'M{x} 23 q3 9 0 18', .8, '#3a3025')
    out += ell(47, 32, 5, 5, s.ball('#2a2420'), ol(.9))
    return s, out


# ---------- NETOPÝŘI ----------
def bat(p, vampire, flat=False):
    s = Svg()
    c, wing, eye = ('#1c171f', '#4a1c28', '#ff3b2f') if vampire else ('#4a3526', '#6d4a38', '#ffd23a')
    flap = 1.0 if p is None else 0.62 + 0.38 * math.cos(p * TAU)
    wings = ''
    for k in (-1, 1):
        Y = lambda y: 32 + k * y
        w = [(38, Y(5)), (46, Y(17)), (44, Y(30)), (36, Y(29)), (34, Y(24)), (27, Y(26)), (24, Y(18)), (17, Y(18)), (20, Y(11)), (24, Y(4))]
        wings += shape(w, s.ball(wing), 1.0)
        rib = BONE if vampire else shade(c, .3)
        for x, y in ((44, 30), (34, 24), (24, 18)):
            wings += line(f'M38 {Y(6)} Q42 {Y(16)} 44 {Y(17)}', 1.8, rib) + line(f'M44 {Y(17)} Q{(44 + x) / 2 + 2} {Y((17 + y) / 2)} {x} {Y(y)}', 1.0, rib)
        wings += P([(44.4, Y(16)), (50, Y(18)), (45.6, Y(20))], BONE, .5)
    out = f'<g transform="translate(0 32) scale(1 {flap:.2f}) translate(0 -32)">{wings}</g>'
    out += both(lambda k: shape(tube([(22, 32 + 3 * k), (14, 32 + 6 * k)], [2.6, 1.2]), c, .6))
    out += ell(31, 32, 10, 7.4, s.ball(c), ol(1.0))
    rng = random.Random(7)
    for _ in range(36):
        x, y = rng.uniform(23, 39), rng.uniform(27, 37)
        out += line(f'M{x:.1f} {y:.1f} l-2 {rng.uniform(-.6, .6):.1f}', .5, rng.choice([shade(c, .3), shade(c, -.3)]))
    out += both(lambda k: P([(42, 32 + 3 * k), (43, 32 + 12 * k), (49, 32 + 5.4 * k)], s.ball(c), .9) + P([(43.6, 32 + 4.6 * k), (44, 32 + 9 * k), (46.8, 32 + 5.6 * k)], '#b0606a', 0))
    out += ell(45, 32, 6.6, 6.0, s.ball(c), ol(1.0))
    if flat:
        out += both(lambda k: line(f'M46 {32 + 1.4 * k} l3 {2.4 * k} M49 {32 + 1.4 * k} l-3 {2.4 * k}', .9, IVORY))
    else:
        out += both(lambda k: glow(47.6, 32 + 2.4 * k, 1.0, eye))
    out += ell(51, 32, 1.8, 2.4, '#1a0d0a') + both(lambda k: P([(49, 32 + 3 * k), (54.4, 32 + 2.2 * k), (50, 32 + 1.4 * k)], BONE, .45))
    return s, (splat('#8f2a2a', 13) + out) if flat else out


# ---------- KOMÁR A SRŠEŇ ----------
def clear_wing(k, x, y, rx, ry, turn):
    return (f'<g transform="translate({x} {32 + k * y}) rotate({turn * k:.1f})">' + ell(0, 0, rx, ry, '#dff0ff', 'opacity=".55" ' + ol(.7, '#5a6a78'))
            + line(f'M{-rx * .8} 0 H{rx * .8} M{-rx * .4} 0 l{rx * .5} {-ry * .6} M{-rx * .1} 0 l{rx * .5} {ry * .6}', .4, '#5a6a78') + '</g>')


def mosquito(p, flat=False):
    s = Svg()
    out = ''
    for hip, knee, foot in (((38, 29), (48, 17), (60, 19)), ((34, 29), (34, 12), (26, 3)), ((31, 29), (16, 18), (3, 20))):
        for k in (False, True):
            pts = [hip, knee, foot] if not k else [(x, 64 - y) for x, y in (hip, knee, foot)]
            d = 'M' + ' L'.join(f'{x} {y}' for x, y in pts)
            out += line(d, 1.8) + line(d, .8, '#6a5a4a')
    out += shape(tube([(30, 32), (18, 32), (6, 32)], [7, 8.4, 2]), s.ball('#a8232a'), 1.0, o=.95)
    for x in (12, 17, 22, 27):
        out += line(f'M{x} 28.4 q-1.6 3.6 0 7.2', 1.2, '#3a1012')
    beat = swing(p, 0, 16.0)
    out += both(lambda k: clear_wing(k, 23, 13, 15, 5.4, -52 + beat))
    out += ell(37, 32, 8, 6, s.ball('#4a4038'), ol(1.0))
    out += ell(46, 32, 4.6, 5.0, s.ball('#3a322c'), ol(.9))
    out += both(lambda k: ell(47.4, 32 + 3 * k, 2.2, 2.0, '#8a1a1a', ol(.6)) + glow(48, 32 + 3 * k, .6, '#ff5a2a'))
    out += line('M50 32 H63', 1.8) + line('M50 32 H62', .8, '#c8b898') + both(lambda k: line(f'M49 {32 + 2 * k} q8 {3 * k} 10 {8 * k}', .9))
    return s, (splat('#a8232a', 15) + out) if flat else out


def hornet(p, flat=False):
    s = Svg()
    out = ''
    for hip, knee, foot in (((39, 28), (48, 21), (54, 23)), ((35, 27), (34, 16), (38, 10)), ((31, 28), (22, 17), (13, 16))):
        for k in (False, True):
            pts = [hip, knee, foot] if not k else [(x, 64 - y) for x, y in (hip, knee, foot)]
            out += shape(tube(pts, [2.6, 1.8, 1.0]), '#8a4a10', .7)
    ab = [(29, 27), (20, 21.6), (11, 23.6), (5, 32), (11, 40.4), (20, 42.4), (29, 37)]
    out += shape(ab, s.ball('#f0a81c'), 1.1)
    for x, r in ((24, 9.6), (17, 9.8), (11, 7.6)):
        out += line(f'M{x} {32 - r} q-3 {r} 0 {r * 2}', 3.0, '#22150c')
    out += P([(6, 30), (0, 32), (6, 34)], BONE, .8)
    beat = swing(p, 0, 16.0)
    out += both(lambda k: clear_wing(k, 25, 13, 15, 5.0, -38 + beat))
    out += ell(36, 32, 7.4, 7.0, s.ball('#2c1c10'), ol(1.0))
    out += ell(47, 32, 6.4, 7.0, s.ball('#d9841a'), ol(1.0))
    out += both(lambda k: shape([(46, 32 + 2.6 * k), (50, 32 + 2.6 * k), (51, 32 + 5.6 * k), (46, 32 + 7 * k)], '#120807', .7) + glow(48.6, 32 + 4.4 * k, .6, '#ff3b2f'))
    out += both(lambda k: shape(tube([(52, 32 + 3 * k), (58, 32 + 4.4 * k), (60, 32 + 1 * k)], [3.0, 2.2, .3]), '#3a200e', .7))
    out += both(lambda k: line(f'M51 {32 + 1.4 * k} q7 {4 * k} 10 {13 * k}', 1.2))
    return s, (splat('#c9a020', 17) + out) if flat else out


# ---------- DUCH (smrťák) ----------
def ghost(p, flat=False):
    s = Svg()
    c, eye = '#2a2336', '#63ff8a'
    w = lambda i: swing(p, i * .17, 2.6)
    out = ell(32, 32, 27, 20, '#3a2a55', 'opacity=".25"')
    body = [(2, 22 + w(0)), (16, 27), (6, 32 + w(1)), (18, 36), (3, 45 + w(2)), (22, 43), (34, 49), (50, 45), (59, 32), (50, 19), (34, 15), (20, 21)]
    out += shape(body, s.ball(c), 1.0, o=.95)
    for k in (-1, 1):
        hand = (60, 32 + 14 * k + w(3 + k))
        out += shape(tube([(40, 32 + 11 * k), (52, 32 + 18 * k), hand], [6, 3.6, 2.0]), c, .8, o=.85)
        for d in (-2.4, 0, 2.4):
            out += line(f'M{hand[0]} {hand[1]:.2f} l3 {d}', .9, BONE)
    out += ell(45, 32, 10, 9.4, '#0c0812') + ell(46.5, 32, 6, 6.4, s.ball(BONE), ol(.7))
    for k in (-1, 1):
        out += ell(48, 32 + 2.6 * k, 1.9, 1.7, '#0c0812') + glow(48.4, 32 + 2.6 * k, .8, eye)
    out += line('M35 22 q-10 6 -24 3 M36 42 q-12 -4 -26 4', 1.0, '#4d3f68')
    if flat:
        out = splat('#4a3a6a', 19, 32, 34, 20) + f'<g opacity=".6">{out}</g>'
    return s, out


def wisp():
    s = Svg()
    out = ''
    for i, (x, y, r) in enumerate(((24, 36, 10), (34, 30, 8), (42, 37, 6), (30, 24, 5))):
        out += ell(x, y, r * 1.3, r, '#5a4a80', 'opacity=".45"')
    out += glow(32, 32, 2.4, '#63ff8a')
    return s, out


# ---------- LIŠAJ SMRTIHLAV ----------
def moth(p, demon, flat=False):
    s = Svg()
    fore, hind, band, mark = ('#2a1c34', '#6e1c22', '#120a14', '#e9e1c6') if demon else ('#4a382c', '#e0a328', '#241a14', '#ecd9a0')
    eye = '#ff3b2f' if demon else '#ffd23a'
    flap = 1.0 if p is None else 0.66 + 0.34 * math.cos(p * TAU)
    rng = random.Random(66 if demon else 65)
    wings, legs = '', ''
    for k in (-1, 1):
        Y = lambda y: 48 + k * y
        hw = [(36, Y(6)), (30, Y(24)), (18, Y(34)), (8, Y(30)), (10, Y(16)), (22, Y(5))]
        if demon:
            hw = [(36, Y(6)), (30, Y(24)), (20, Y(35)), (17, Y(27)), (8, Y(31)), (11, Y(20)), (4, Y(16)), (14, Y(11)), (22, Y(5))]
        wings += shape(hw, s.ball(hind), 1.2)
        for off in (0, 7):
            wings += line(f'M{31 - off} {Y(10 + off * .5)} Q{23 - off} {Y(24)} {11 - off * .4} {Y(25 - off)}', 3.0, band)
        fw = [(44, Y(5)), (50, Y(18)), (53, Y(34)), (50, Y(45)), (38, Y(40)), (30, Y(26)), (32, Y(8))]
        if demon:
            fw = [(44, Y(5)), (50, Y(18)), (56, Y(33)), (53, Y(46)), (47, Y(40)), (42, Y(44)), (39, Y(35)), (32, Y(36)), (32, Y(22)), (32, Y(8))]
        wings += shape(fw, s.ball(fore), 1.3)
        for x1, y1 in ((50, 30), (49, 40), (41, 37), (34, 27)):
            wings += line(f'M42 {Y(8)} Q{(42 + x1) / 2 + 2} {Y(y1 * .55)} {x1} {Y(y1)}', .7, shade(fore, .28))
        for _ in range(60):
            x, y = rng.uniform(33, 49), rng.uniform(10, 36)
            wings += ell(x, Y(y), rng.uniform(.3, .9), rng.uniform(.3, .7), rng.choice([shade(fore, .35), band, shade(fore, -.25), '#6e1c22' if demon else '#a8743a']))
        wings += line(f'M33 {Y(14)} l5 {3 * k} l1 {4 * k} l6 {3 * k} l1 {5 * k} l5 {2 * k}', 1.1, mark)
        wings += ell(44, Y(22), 2.2, 2.0, mark, ol(.6))
        legs += line(f'M55 {Y(3)} Q64 {Y(9)} 66 {Y(18)}', 2.0, band) + line(f'M55 {Y(3)} Q64 {Y(9)} 66 {Y(18)}', .7, shade(fore, .4))
        legs += shape(tube([(46, Y(6)), (53, Y(12)), (60, Y(12))], [2.4, 1.6, .8]), band, .6)
    out = f'<g transform="translate(0 48) scale(1 {flap:.2f}) translate(0 -48)">{wings}</g>' + legs
    out += shape([(40, 40.5), (30, 41), (18, 43.6), (8, 48), (18, 52.4), (30, 55), (40, 55.5)], s.ball(hind), 1.2)
    for x, r in ((34, 7.2), (27, 6.6), (20, 5.2), (14, 3.4)):
        out += line(f'M{x} {48 - r} q-2.6 {r} 0 {r * 2}', 2.6, band)
    out += line('M38 48 L10 48', 1.8, band if demon else '#4a5a7a')
    out += ell(45, 48, 11, 9.6, s.ball(band), ol(1.2))
    for i in range(48):
        a = i / 48 * TAU
        x, y = 45 + math.cos(a) * 10.6, 48 + math.sin(a) * 9.2
        out += line(f'M{x:.1f} {y:.1f} l{math.cos(a) * 2 - .8:.1f} {math.sin(a) * 2:.1f}', .6, shade(fore, .1))
    g = ell(1.6, 0, 6.0, 6.2, s.ball(mark), ol(.8)) + P([(-2, -4), (-7.4, -2.8), (-7.4, 2.8), (-2, 4)], mark, .8)
    g += both(lambda k: ell(.4, 2.7 * k, 2.3, 2.0, '#140a08')) + P([(-3.4, 0), (-1.8, -1.1), (-1.8, 1.1)], '#140a08', 0)
    g += line('M-6.8 -1.4 h2.2 M-6.8 0 h2.2 M-6.8 1.4 h2.2', .5, '#140a08')
    if demon:
        g += both(lambda k: glow(.8, 2.7 * k, .8, eye))
    out += f'<g transform="translate(45 48) scale({1.08 if demon else .9})">{g}</g>'
    out += ell(56.4, 48, 5.0, 6.0, s.ball(band), ol(1.0))
    out += both(lambda k: ell(58.4, 48 + 4.2 * k, 2.6, 2.4, '#140a08', ol(.6)) + glow(59, 48 + 4.2 * k, .7, eye))
    if flat:
        out = splat(shade(hind, -.2), 21, 40, 50, 30) + out
    # posunuto na střed čtverce
    return s, f'<g transform="translate(12 0)">{out}</g>'


# ---------- OBŘÍ HAD ----------
def snake(p):
    s = Svg()
    skin, meat, meat_hi, fat = '#2c2630', '#b8262a', '#e8625a', '#f2c9b4'
    N = 120
    phase = (p or 0.0) * TAU

    def at(t):
        return 8 + t * 108, 73 + math.sin(t * TAU * 1.45 + 0.4 - phase) * 18 * (1 - .8 * t)

    def normal(t):
        a, b = at(max(t - .004, 0)), at(min(t + .004, 1))
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dy)
        return (-dy / n, dx / n), (dx / n, dy / n)

    def width(t):
        return 1.0 + 10.4 * min(t / 0.55, 1) ** .7 - (2.4 if t > .9 else 0)

    def off(t, k):
        (nx, ny), _ = normal(t)
        x, y = at(t)
        return (x + nx * width(t) * k, y + ny * width(t) * k)

    rng = random.Random(7)
    ts = [i / N for i in range(N + 1)]
    wounds = [(.13, .27, 0), (.34, .52, 1), (.60, .73, -1), (.77, .87, 0)]

    def edge(t, side):
        for a, b, bite in wounds:
            if bite == side and a < t < b:
                return .96 - .55 * math.sin((t - a) / (b - a) * math.pi) + (0.16 if int(t * N) % 3 == 0 else -0.06)
        return 1.0

    out = P([off(t, edge(t, 1)) for t in ts] + [off(t, -edge(t, -1)) for t in reversed(ts)], s.ball(skin), 1.2)
    for i in range(3, N, 4):
        t = i / N
        if any(a - .01 < t < b + .01 for a, b, _ in wounds):
            continue
        for k in (-.62, -.2, .22, .64):
            x, y = off(t, k + rng.uniform(-.08, .08))
            (nx, ny), (tx, ty) = normal(t)
            r = width(t) * .17
            out += line(f'M{x + nx * r:.2f} {y + ny * r:.2f} Q{x + tx * r * 1.3:.2f} {y + ty * r * 1.3:.2f} {x - nx * r:.2f} {y - ny * r:.2f}', 0.6, '#6a5c74')
    for a, b, bite in wounds:
        steps = 14
        e = [a + (b - a) * i / steps for i in range(steps + 1)]
        jit = [rng.uniform(.6, .95) if i % 2 else rng.uniform(.86, 1.02) for i in range(steps + 1)]
        reach = [min(1.0, .2 + min(i, steps - i) * .3) for i in range(steps + 1)]

        def lim(i, side):
            v = jit[i if side > 0 else steps - i] * reach[i]
            return min(v, edge(e[i], side) - .04) if bite == side else v

        out += P([off(t, lim(i, 1)) for i, t in enumerate(e)] + [off(e[i], -lim(i, -1)) for i in range(steps, -1, -1)], fat, .9)
        out += P([off(t, .8 * lim(i, 1)) for i, t in enumerate(e)] + [off(e[i], -.8 * lim(i, -1)) for i in range(steps, -1, -1)], meat, 0)
        for k in (-.5, -.22, .08, .36, .58):
            d = 'M' + ' L'.join(f'{x:.2f} {y:.2f}' for x, y in [off(e[i], k * reach[i]) for i in range(1, steps)])
            out += line(d, 1.3, meat_hi if k in (-.22, .36) else '#7a1216')
        x, y = at((a + b) / 2)
        out += ell(x, y, 3.4, 2.6, '#3a070a')
        for i in range(3):
            t = a + (b - a) * (i + 1) / 4
            for k in (-1, 1):
                if bite == k:
                    continue
                c, m, end = off(t, 0), off(t - .006, .5 * k), off(t - .016, .76 * k)
                d = f'M{c[0]:.2f} {c[1]:.2f} Q{m[0]:.2f} {m[1]:.2f} {end[0]:.2f} {end[1]:.2f}'
                out += line(d, 2.0) + line(d, 1.1, BONE)
            x, y = at(t)
            out += ell(x, y, 1.6, 1.6, BONE, ol(.6))
        for side in (-1, 1):
            if bite == side:
                continue
            u = .38 if side > 0 else .52
            t0, t1 = a + (b - a) * (u - .25), a + (b - a) * (u + .25)
            tips = [off(t1 - .004, 1.22 * side), off((t0 + t1) / 2 + .012, 1.12 * side), off((t0 + t1) / 2 - .004, 1.42 * side),
                    off(t0 + .006, 1.22 * side), off(t0 - .022, 1.38 * side)]
            out += P([off(t0, .96 * side), off(t1, .96 * side)] + tips, s.ball(meat), 1.0)
            out += line('M' + ' L'.join(f'{x:.2f} {y:.2f}' for x, y in (tips[0], tips[2], tips[4])), 1.6, skin)
    x, y = at(1.0)
    _, (tx, ty) = normal(.99)
    ang = math.degrees(math.atan2(ty, tx))
    h = ''
    for k in (-1, 1):
        for dx, dy, size in ((2, 10.6, 3.2), (6.5, 10.4, 3.8), (11, 9.2, 3.2), (15, 7.4, 2.8), (18.6, 5.8, 2.2)):
            h += P([(dx - 1.3, (dy - 1.4) * k), (dx - size * .7, (dy + size) * k), (dx + 1.5, (dy - 1.6) * k)], BONE, .7)
    h += shape([(-7, -7), (-1, -11.5), (7, -11), (15, -7.6), (21, -5.4), (24, 0), (21, 5.4), (15, 7.6), (7, 11), (-1, 11.5), (-7, 7)], s.ball(skin), 1.2)
    h += shape([(-6, 2), (0, 5), (6, 10), (-1, 10.6), (-6, 6.4)], meat, .8) + line('M-4.6 4.6 l8 4.6 M-5 7 l5 2.6', .8, meat_hi)
    h += P([(-2, -9.6), (6, -10.4), (15, -7), (21, -4.8), (23, 0), (21, 4.8), (15, 7), (8, 8.6), (3, 5), (-2, 1), (3, -4)], s.ball(BONE), 1.0)
    h += line('M13 -2.5 l4 -2 l2 1.8 M12 3.6 l6 .6 l2 -1.4', .55, BONE_D)
    for k in (-1, 1):
        h += shape([(5, 3.2 * k), (9, 2.4 * k), (13, 5 * k), (10, 8.4 * k), (5.6, 7.4 * k)], '#120807', .8) + glow(9, 5.2 * k, 1.35, '#ff3b2f')
        h += line(f'M3.6 {2 * k} Q10 {1.4 * k} 15 {5.4 * k}', 1.6)
        h += ell(20, 2.0 * k, .9, .65, '#120807')
        h += shape(tube([(20.6, 4.6 * k), (25, 6.6 * k), (27.4, 4.6 * k), (27.6, 2.4 * k)], [3.0, 2.2, 1.2, .2]), BONE, .7)
    if p is None or int(p * 10) % 5 < 3:
        h += line('M23.6 0 q4 .8 6.4 0 l4 -2.8 M30 0 l4 2.8', 1.2, '#e0344a')
    out += f'<g transform="translate({x - 3:.2f} {y:.2f}) rotate({ang * .55:.1f})">{h}</g>'
    return s, f'<g transform="translate(-4 0)">{out}</g>'


def snake_dead():
    s, body = snake(None)
    return s, splat('#8f2226', 23, 73, 80, 52) + body


def snake_skull():
    s = Svg()
    out = ''
    for i in range(9):
        x = 14 + i * 11
        y = 73 + math.sin(i * .9) * 12
        for k in (-1, 1):
            d = f'M{x} {y:.1f} q-1 {9 * k} -6 {11 * k}'
            out += line(d, 3.0) + line(d, 1.7, BONE)
        out += ell(x, y, 3.2, 3.2, s.ball(BONE), ol(1.0))
    out += P([(104, 60), (116, 58), (130, 66), (138, 72), (130, 80), (116, 86), (104, 84)], s.ball(BONE), 1.4)
    out += both(lambda k: ell(116, 73 + 6 * k, 4.6, 3.8, '#140a08') + shape(tube([(132, 73 + 4 * k), (139, 73 + 7 * k), (140, 73 + 1 * k)], [3, 2, .2]), BONE, .7))
    return s, out


# ---------- ZOMBIE ----------
def zombie(p, flat=False):
    s = Svg()
    skin, shirt, pants = '#8fa86a', '#5a4a62', '#3a3430'
    out = ''
    for k, shift in ((-1, 0.0), (1, 0.5)):
        dx = swing(p, shift, 7.0)
        out += shape(tube([(27, 32 + 5 * k), (21 + dx * .6, 32 + 7 * k), (15 + dx, 32 + 7 * k)], [6.4, 5.4, 4.4]), s.ball(pants), .9)
        out += ell(14 + dx, 32 + 7 * k, 4.0, 3.2, s.ball('#2a2018'), ol(.8))
    for k in (-1, 1):
        reach = swing(p, .25 * k, 3.4) + (0 if k > 0 else 4)
        hand = (50 + reach, 32 + 9 * k)
        out += shape(tube([(31, 32 + 11 * k), (41, 32 + 13 * k), hand], [6.6, 4.6, 3.2]), s.ball(skin), .9)
        for d in (-2.6, 0, 2.6):
            out += line(f'M{hand[0]:.2f} {hand[1]} l4.2 {d}', 2.2) + line(f'M{hand[0]:.2f} {hand[1]} l4 {d * .95}', 1.1, skin)
    body = [(22, 22), (31, 18), (37, 23), (38, 32), (37, 42), (30, 46), (23, 42), (26, 37), (21, 33), (26, 28)]
    out += shape(body, s.ball(shirt), 1.1)
    out += P([(26, 40), (33, 37), (31, 43)], '#8f2a26', .7) + line('M27 41 l4 -1 M28 43 l3 -1', .8, BONE)
    out += line('M24 25 l6 3 M31 21 l1 6', .8, '#2c2233')
    nod = swing(p, .1, 1.2)
    out += ell(35, 32 + nod, 9.4, 9.0, s.ball(skin), ol(1.1))
    out += shape([(28, 25 + nod), (34, 24 + nod), (33, 29 + nod), (29, 33 + nod), (31, 38 + nod), (28, 37 + nod)], '#3a2c1c', .6)
    out += ell(33, 36 + nod, 3.0, 2.4, '#7a1c1c', ol(.6)) + line(f'M32 {36 + nod} l2.4 -.6', .7, BONE)
    for k in (-1, 1):
        out += ell(41.4, 32 + nod + 3.2 * k, 2.0, 1.8, '#14100a') + glow(41.8, 32 + nod + 3.2 * k, .75, '#e8ff6a')
    if flat:
        out = splat('#5a7a2a', 61, 32, 34, 18) + out
    return s, out


# ---------- VÝZDOBA LESA ----------
def web(seed, spiderling=False):
    s = Svg()
    rng = random.Random(seed)
    spokes = 9
    angles = [i / spokes * TAU + rng.uniform(-.15, .15) for i in range(spokes)]
    radius = [rng.uniform(25, 31) for _ in angles]
    out = ''
    def pt(i, k):
        return (32 + math.cos(angles[i]) * radius[i] * k, 32 + math.sin(angles[i]) * radius[i] * k)
    for i in range(spokes):
        x, y = pt(i, 1.0)
        out += line(f'M32 32 L{x:.1f} {y:.1f}', .65, '#cfd6dc')
    for k in (.22, .38, .55, .72, .9):
        d = ''
        for i in range(spokes):
            a, b = pt(i, k), pt((i + 1) % spokes, k)
            mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            d += f'M{a[0]:.1f} {a[1]:.1f} Q{32 + (mx - 32) * .82:.1f} {32 + (my - 32) * .82:.1f} {b[0]:.1f} {b[1]:.1f} '
        out += line(d, .55, '#cfd6dc')
    if spiderling:
        x, y = pt(2, .55)
        for k in (-1, 1):
            for dx in (-2.4, 0, 2.4):
                out += line(f'M{x} {y} l{k * 3.6} {dx - 1} l{k * 1.4} 2', .7, '#0c0a0e')
        out += ell(x, y, 2.4, 2.8, '#0c0a0e') + ell(x, y + 3, 1.5, 1.5, '#0c0a0e') + ell(x, y - .6, .7, .9, '#d2232a')
    return s, f'<g opacity=".8">{out}</g>'


def spooky(seed):
    """Zkroucený mrtvý strom s očima v dutině."""
    s = Svg()
    rng = random.Random(seed)
    bark = '#2e2622'
    out = ell(32, 56, 18, 5, '#000', 'opacity=".35"')
    out += shape([(21, 57), (26, 53), (28, 40), (27, 28), (31, 22), (36, 29), (35, 41), (38, 53), (44, 58), (36, 56), (32, 59), (28, 56)], s.ball(bark), 1.2)
    for base, mid, tip in (((29, 30), (17, 24), (7, 27)), ((28, 27), (20, 14), (21, 4)), ((34, 28), (46, 20), (58, 21)), ((32, 24), (39, 12), (48, 5)), ((31, 23), (31, 12), (27, 7))):
        j = lambda q: (q[0] + rng.uniform(-2, 2), q[1] + rng.uniform(-2, 2))
        m, t = j(mid), j(tip)
        out += shape(tube([base, m, t], [4.6, 2.6, .5]), s.ball(bark), .9)
        for _ in range(2):
            u = rng.uniform(.35, .8)
            a = (m[0] + (t[0] - m[0]) * u, m[1] + (t[1] - m[1]) * u)
            out += line(f'M{a[0]:.1f} {a[1]:.1f} l{rng.uniform(-6, 6):.1f} {rng.uniform(-8, -2):.1f}', 1.1, '#2e2622')
    out += ell(31.6, 39, 4.6, 6, '#08060a', ol(.8))
    out += both(lambda k: glow(31.6 + 1.9 * k, 37.6, .9, '#ff3b2f' if seed % 2 else '#8dff5a'))
    out += line('M29 46 q2 3 5 0', .8, '#08060a') + line('M27 33 l3 2 M36 46 l-2 4', .7, '#6a5a50')
    return s, out


def grave(seed):
    s = Svg()
    rng = random.Random(seed)
    out = ell(32, 52, 22, 8, '#000', 'opacity=".35"') + ell(32, 50, 17, 8, s.ball('#3a2e26'), ol(1.0))
    tilt = rng.uniform(-9, 9)
    stone = P([(20, 48), (20, 24), (23, 17), (32, 13), (41, 17), (44, 24), (44, 48)], s.ball('#80858a'), 1.3)
    stone += line('M32 20 V36 M26 26 H38', 2.6, '#2c2a2a') + line('M22 42 l5 -3 l1 -5 M40 18 l-2 6', .8, '#4a4d52')
    stone += ell(24, 46, 4, 2.4, '#4f6a34')
    out += f'<g transform="rotate({tilt:.1f} 32 48)">{stone}</g>'
    out += bone((40, 56), (49, 52), 1.3) + bone((13, 53), (19, 56), 1.2)
    return s, out


def mushrooms():
    s = Svg()
    out = ''
    for x, y, r, c in ((26, 36, 9, '#4fd08a'), (40, 42, 6.4, '#4fd08a'), (36, 27, 5, '#7ab8ff')):
        out += ell(x, y, r * 2.2, r * 1.7, c, 'opacity=".16"')
        out += P([(x - 2, y), (x + 2, y), (x + 2.6, y + r), (x - 2.6, y + r)], '#d8d2bc', .8)
        out += ell(x, y, r, r * .7, s.ball(c), ol(1.0))
        for dx, dy in ((-.35, -.15), (.3, .1), (0, -.35)):
            out += ell(x + dx * r, y + dy * r, r * .13, r * .1, '#eafff2')
    return s, out


def skulls():
    s = Svg()
    out = ell(32, 44, 20, 8, '#000', 'opacity=".3"')
    for x, y, r in ((24, 40, 7), (40, 41, 6.4), (32, 31, 7.4)):
        out += ell(x, y, r, r * .9, s.ball(BONE), ol(1.0)) + P([(x - r * .5, y + r * .6), (x + r * .5, y + r * .6), (x + r * .35, y + r * 1.15), (x - r * .35, y + r * 1.15)], BONE, .8)
        out += both(lambda k: ell(x + k * r * .4, y + .5, r * .24, r * .28, '#120807'))
    return s, out


def scenery():
    for i in (1, 2, 3):
        save(f'pavucina_{i}', *web(i, i == 2), k=1.0, px=256)
        save(f'strasidlo_{i}', *spooky(i), k=0.84, px=256)
    for i in (1, 2):
        save(f'hrob_{i}', *grave(i), k=1.0, px=256)
    save('houby', *mushrooms(), k=1.0, px=192)
    save('lebky', *skulls(), k=1.0, px=192)


# ---------- ZÁPIS ----------
def every(name, frame, dead, skull, box=64, k=0.9, px=256):
    save(name, *frame(None), box, k, px)
    for i in range(10):
        save(f'{name}_{i}', *frame(i / 10), box, k, px)
    save(name + '_dead', *dead(), box, k, px)
    save(name + '_skull', *skull, px=192)


def goo(color, seed):
    s = Svg()
    rng = random.Random(seed)
    out = splat(color, seed + 1, 32, 33, 13)
    for _ in range(5):
        x, y, a = rng.uniform(22, 42), rng.uniform(27, 39), rng.random() * TAU
        out += line(f'M{x:.1f} {y:.1f} l{math.cos(a) * 7:.1f} {math.sin(a) * 7:.1f}', 1.8, '#2a2018')
    return s, out


def main():
    scenery()
    every('kostlivec', lambda p: wolf(p, False), lambda: (lambda s, b: (s, b))(*pile(31, 40)), pile(32), px=256)
    every('zombivlk', lambda p: wolf(p, True), lambda: pile(33, 40), pile(34))
    for i, kind in enumerate(('vdova', 'sklipkan', 'pavoucek')):
        every(kind, lambda p, kind=kind: spider(p, kind), lambda kind=kind: spider_dead(kind), goo('#5a7a2a', 40 + i))
    every('snek', snail, snail_dead, goo('#b06aa8', 44), px=320)
    every('cerv', lambda p: worm(p, 'tlama'), lambda: worm_dead('tlama'), goo('#8f2a2a', 45))
    every('larva', lambda p: worm(p, 'larva'), lambda: worm_dead('larva'), goo('#8fa83a', 46), px=192)
    every('svab', roach, roach_dead, goo('#7a8a2a', 47), px=192)
    every('netopyr', lambda p: bat(p, False), lambda: bat(None, False, True), goo('#8f2a2a', 48))
    every('upir', lambda p: bat(p, True), lambda: bat(None, True, True), goo('#6a1420', 49))
    every('komar', mosquito, lambda: mosquito(None, True), goo('#a8232a', 50))
    every('srsen', hornet, lambda: hornet(None, True), goo('#c9a020', 51), px=320)
    every('smrtak', ghost, lambda: ghost(None, True), wisp(), px=320)
    every('lisaj', lambda p: moth(p, False), lambda: moth(None, False, True), goo('#c99020', 52), box=96, px=320)
    every('smrtihlav', lambda p: moth(p, True), lambda: moth(None, True, True), goo('#6e1c22', 53), box=96, px=384)
    every('zombie', zombie, lambda: zombie(None, True), pile(62), px=256)
    save('had', *snake(None), 146, 0.95, 512)
    for i in range(10):
        save(f'had_{i}', *snake(i / 10), 146, 0.95, 512)
    save('had_dead', *snake_dead(), 146, 0.95, 512)
    s, out = snake_skull()
    save('had_skull', s, out, 146, 0.95, 384)


main()
