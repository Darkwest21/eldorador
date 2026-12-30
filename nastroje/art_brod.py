"""Zvířata Brodu: chůze, ležící tělo, lebka; ptáci s máváním a hlavy potopeného hrocha a krokodýla.
Spouštět z kořene projektu: python3 nastroje/art_brod.py  (pak nastroje/listy.py)
Pohled shora, hlava doprava; ležící zvíře je z boku."""
import math
import pathlib

_read = lambda name: pathlib.Path('nastroje', name).read_text()
exec(_read('art_zvirata.py').split('# ---------- VLK ----------')[0])
_bos = _read('art_bosove.py')
exec(_bos[_bos.index('def shadow'):_bos.index('TURTLES = ')].replace('SIDES = ', '_SIDES = '))
SIDES = (lambda q: q, flip)
BONE = '#efe6cc'
_pt = _read('art_ptaci.py')
FLAP = 1.0
exec(_pt[_pt.index('def feather'):_pt.index('def shadow(rx')])
_bird_shadow = lambda rx, ry: ''
exec(_pt[_pt.index('def eye'):_pt.index('def pigeon')])
exec(_pt[_pt.index('def write_bird'):_pt.index('BIRDS = ')])
exec(_pt[_pt.index('def skull_bird'):_pt.index('def write_bird')])


def both(f):
    return ''.join(f(side) for side in SIDES)


def at(dx, part, dy=0.0):
    return f'<g transform="translate({dx:.2f} {dy:.2f})">{part}</g>'


def path_line(points, color=O, w=0.8, o=1.0):
    return line('M' + ' L'.join(f'{x:.2f} {y:.2f}' for x, y in points), color, w, o)


def Q(coat, dark, light, body, legs, spread, face, hoof=False, tail='short', ear=(6, 1.0), nose='#1a130d', eye_c='#140e0a'):
    return dict(coat=coat, dark=dark, light=light, body=body, legs=legs, spread=spread, hoof=hoof, tail=tail, face=face,
                ear=ear, nose=nose, eye=eye_c)


QUADS.update({
    'tapir': Q('#2e2a2c', '#17141a', '#e6e2da', [(10, 32), (12, 25), (20, 21), (30, 21.5), (39, 22), (45, 27)], (7.4, 4.5, 3.7), 1.02,
               [(43, 27), (48, 25), (54, 27), (58, 29), (60, 31)], hoof=True, ear=(7, 0.9), nose='#17141a'),
    'pakun': Q('#6c6e72', '#22201e', '#b9b9b4', [(12, 32), (14, 27), (21, 26), (29, 25.5), (36, 19.5), (43, 22), (47, 28)], (5.8, 3.0, 2.4), 1.0,
               [(44, 28), (49, 27), (54, 28), (59, 28.6), (62, 30.4)], hoof=True, tail='tuft', ear=(8, 0.8)),
    'buvol': Q('#454144', '#211e22', '#8d888a', [(9, 32), (11, 24), (19, 21), (28, 22), (36, 18), (44, 20), (49, 26)], (8.8, 5.4, 4.3), 1.12,
               [(45, 25), (50, 23.6), (56, 26), (61, 27.6), (63, 30.4)], hoof=True, tail='tuft', ear=(9.5, 0.9), nose='#6f676a'),
})


# ---------- doplňky čtyřnožců ----------
def quad_extra(s, name, p):
    """Vrací (na těle, na hlavě)."""
    body = head = ''
    if name == 'tapir':
        body += shape(sym([(17, 32), (18, 23.5), (26, 20.8), (34, 22.6), (33, 31.9)]), s.ball('#e6e2da'), 0.7)
        body += fur(sym([(19, 32), (20, 25), (27, 22.5), (32, 25)]), 30, ['#bdb7ab', '#f6f3ec'], 1.8, backward, 0.45, 5)
        head += line('M41 32 L49 32', '#e6e2da', 0.7, 0.5)
        # chobůtek čmuchá ze strany na stranu
        sn = move(p, 0.3, 2.2)
        head += shape(tube([(57, 32), (61.5, 32 + sn * .3), (64, 32.8 + sn), (64.6, 34.4 + sn * 1.6)], [6.4, 4.8, 3.6, 2.4]), s.ball('#3a3438'), 0.8)
        head += ell(64.8, 34.8 + sn * 1.6, 0.8, 0.7, '#0e0c10')
        head += both(lambda f: ell(*f([(44.6, 23.6)])[0], 1.0, 0.8, '#f2eee4'))
    if name == 'pakun':
        body += ''.join(line(f'M{x} 25.5 q-1.5 6.5 0 13', '#2e2c2c', 1.3, 0.8) for x in (19, 24, 29, 34))
        body += fur(sym([(32, 32), (34, 29), (46, 29.5), (48, 31.9)]), 45, ['#14110e', '#3a3430'], 4.0, backward, 0.8, 4)
        head += both(lambda f: shape(f(tube([(49, 28), (47, 21), (50, 16.5), (55, 17)], [4.2, 3.0, 2.0, 0.6])), s.ball('#d6c8a8'), 0.8))
        head += shape(sym([(54, 32), (56, 29), (61, 29.5), (62, 31.9)]), '#22201e', 0)
        head += both(lambda f: ell(*f([(61.4, 30.2)])[0], 0.7, 0.8, '#0e0c10'))
    if name == 'buvol':
        body += line('M14 32 L40 32', '#2a272a', 1.0, 0.6)
        head += both(lambda f: shape(f(tube([(50, 26), (47, 19), (41, 14), (34, 13.5), (30, 16)], [6.2, 5.0, 3.6, 2.3, 0.7])), s.ball('#b9ac8e'), 0.9))
        head += both(lambda f: ''.join(path_line(f([(x, y - 2), (x + 1.4, y + 2)]), '#7a6e56', 0.6) for x, y in ((46.5, 18.6), (42.5, 15.2), (38, 14))))
        head += shape(sym([(46.5, 32), (47, 27.5), (51, 27.8), (52, 31.9)]), s.ball('#8d846e'), 0.7)
        breath = max(0.0, move(p, 0.6, 1.0))
        head += ell(62, 32, 2.6, 4.6, s.ball('#6f676a'), 0.6) + both(lambda f: ell(*f([(62.6, 29.6)])[0], 0.7, 0.9, '#0e0c10'))
        if breath > 0.4:
            head += both(lambda f: ell(*f([(65.5, 27.5)])[0], 1.6 * breath, 1.2 * breath, '#e8e4dc', 0, 0.55))
    return body, head


def brod_top(name, p):
    s, made = quad_top(name, p)
    body, head = quad_extra(s, name, p)
    cut = made.rindex('<g transform="translate(')
    return s, made[:cut] + body + made[cut:] + at(move(p, 0.1, 1.0), head)


def brod_dead(name):
    s, o = quad_dead(name)
    if name == 'tapir':
        o += shape([(20, 21.6), (33, 20.6), (35, 37.6), (22, 38.6)], s.ball('#e6e2da'), 0.7)
        o += shape(tube([(58, 45), (62, 49), (61, 53)], [5.6, 3.8, 2.4]), s.ball('#3a3438'), 0.8)
    if name == 'pakun':
        o += ''.join(line(f'M{x} 22 q-1.5 7 0 15', '#2e2c2c', 1.3, 0.8) for x in (20, 25, 30, 35))
        o += shape(tube([(50, 33), (58, 29), (59, 22), (55, 19)], [4.2, 2.8, 1.8, 0.6]), s.ball('#d6c8a8'), 0.8)
    if name == 'buvol':
        o += shape(tube([(50, 33), (58, 27), (59, 18), (53, 13), (47, 14)], [6.0, 4.6, 3.2, 2.0, 0.7]), s.ball('#b9ac8e'), 0.9)
    return s, o


def brod_skull(name):
    s, o = quad_skull(name)
    if name == 'pakun':
        o = ''.join(shape(side(tube([(27, 28), (24, 20), (27, 15.5), (33, 16)], [4.0, 3.0, 2.0, 0.6])), s.ball('#d6c8a8'), 0.8) for side in SIDES) + o
    if name == 'buvol':
        o = ''.join(shape(side(tube([(27, 28), (23, 19), (17, 13), (10, 12), (5, 16)], [6.4, 5.0, 3.6, 2.2, 0.7])), s.ball('#c4b79a'), 0.9) for side in SIDES) + o
    if name == 'tapir':
        o += shape(tube([(55, 32), (59, 32)], [4.0, 2.0]), s.ball(BONE), 0.8)
    return s, o


# ---------- OBŘÍ RAK ----------
CRAB, CRAB_DARK, CRAB_LIGHT = '#a8432a', '#6e2412', '#e0926a'


def claw(s, side, open_, reach):
    q = lambda pts: side([(x + reach, y) for x, y in pts])
    out = shape(side(tube([(40, 25), (47 + reach * .5, 18), (50 + reach, 15)], [6.6, 5.2, 4.8])), s.ball(CRAB), 0.9)
    out += shape(q([(47, 16), (48, 8), (55, 4.6), (64, 8 - open_ * .4), (58, 10.5), (54, 11)]), s.ball('#bf5230'), 0.9)
    out += shape(q([(50, 18), (47, 13), (54, 11), (59, 12 + open_ * .6), (64, 14 + open_), (57, 19.5)]), s.ball('#bf5230'), 0.9)
    out += path_line(q([(52, 9), (59, 8)]), CRAB_LIGHT, 0.8, 0.8)
    out += ''.join(poly(q([(x, 10.2), (x + .9, 12), (x + 1.8, 10.2)]), IVORY, 0.3) for x in (55, 58))
    return out


def crab_body(s, sway):
    out = ''
    for x, w in ((8, 13), (13, 15), (18, 16)):
        k = sway * (22 - x) / 14
        out += shape(sym([(x, 32), (x + 1, 32 - w / 2), (x + 7, 32 - w / 2 - 1), (x + 8, 31.9)]) if not k else
                     [(a, b + k) for a, b in sym([(x, 32), (x + 1, 32 - w / 2), (x + 7, 32 - w / 2 - 1), (x + 8, 31.9)])], s.ball('#96391f'), 0.8)
    for side in (-1, 1):
        out += shape([(9, 32 + side * 2 + sway), (1, 32 + side * 8 + sway), (3, 32 + side * 1 + sway)], s.ball('#96391f'), 0.7)
    body = sym([(23, 32), (25, 22.5), (35, 21), (45, 24), (50, 28), (52, 31.9)])
    out += shape(body, s.ball(CRAB), 1.1) + line('M27 27 q9 -3 18 1 M27 37 q9 3 18 -1 M33 23 v18', CRAB_DARK, 0.9)
    out += ''.join(ell(x, y, 1.2, 1.2, CRAB_LIGHT) for x, y in ((31, 28), (36.5, 33), (30, 36), (41, 30), (42, 36), (38, 25)))
    out += fur(body, 30, [CRAB_DARK, CRAB_LIGHT], 0.8, lambda x, y: 1.0, 0.8, 7)
    return out


def rak_top(p):
    s = Svg()
    o = ell(30, 37, 24, 16, '#000', 0, 0.18)
    for n, side in enumerate(SIDES):
        for i, (x, dx) in enumerate(((22, -9), (28, -4), (34, 1), (38, 6))):
            step = move(p, (i + n) % 2 * 0.5, 3.2)
            lift = max(0.0, move(p, (i + n) % 2 * 0.5 + 0.25, 1.6))
            o += shape(side(tube([(x, 26), (x + dx * .4 + step * .5, 15 + lift), (x + dx + step, 9 + lift * 1.6)], [4.6, 3.3, 1.0])), s.ball('#8a3220'), 0.7)
        o += claw(s, side, 1.6 + move(p, n * 0.5, 2.2), move(p, n * 0.5 + 0.2, 1.4))
    o += crab_body(s, move(p, 0.25, 1.0))
    for n, side in enumerate(SIDES):
        w = move(p, n * 0.37, 3.0)
        o += path_line(side([(50, 29), (58, 25 + w * .4), (64, 17 + w)]), '#8a3220', 0.9)
        o += path_line(side([(50, 30), (52.4, 28.4)]), CRAB_DARK, 1.6) + ell(*side([(52.6, 28.2)])[0], 1.7, 1.7, '#120c08', 0.4)
        o += ell(*side([(53, 27.6)])[0], 0.5, 0.5, '#fff')
    return s, o


def rak_dead():
    s = Svg()
    o = ell(31, 38, 27, 15, '#000', 0, 0.16)
    for n, side in enumerate(SIDES):
        for i, x in enumerate((22, 28, 34, 40)):
            o += shape(side(tube([(x, 25), (x - 2 + i, 17), (x + 2 + i * .6, 21)], [3.8, 2.8, 0.9])), s.ball('#8a3220'), 0.7)
        o += shape(side(tube([(42, 26), (49, 19), (52, 17)], [6.2, 5.0, 4.6])), s.ball(CRAB), 0.9)
        o += shape(side([(50, 18), (51, 11), (58, 9), (64, 14), (57, 15), (61, 19), (55, 22)]), s.ball('#bf5230'), 0.9)
    for x, w in ((8, 12), (13, 14), (18, 15)):
        o += shape(sym([(x, 32), (x + 1, 32 - w / 2), (x + 7, 32 - w / 2 - 1), (x + 8, 31.9)]), s.ball('#d9a07c'), 0.8)
    belly = sym([(23, 32), (25, 23), (35, 21.5), (45, 24.5), (50, 28), (52, 31.9)])
    o += shape(belly, s.ball('#e0ac84'), 1.1)
    o += line('M28 26 L36 32 L28 38 M36 32 L48 32 M40 26 v12', '#a4664a', 0.9)
    o += both(lambda f: ''.join(path_line(f([(x, y), (x + 2.4, y + 2.4)]), O, 1.0) + path_line(f([(x + 2.4, y), (x, y + 2.4)]), O, 1.0) for x, y in ((47, 26),)))
    return s, o


def rak_skull():
    s = Svg()
    o = ell(33, 39, 23, 12, '#000', 0, 0.16)
    shell = [(16, 32), (19, 23), (28, 20), (33, 25), (38, 20.5), (47, 24), (51, 32), (44, 40), (36, 37), (30, 42), (20, 39)]
    o += shape(shell, s.ball('#e8ddc8'), 1.2) + line('M33 25 L31 31 L36 34 L33 39', '#8d8266', 0.8)
    o += both(lambda f: ell(*f([(46, 28.6)])[0], 1.8, 1.6, '#2b1d12'))
    o += shape([(40, 46), (44, 41), (52, 40), (60, 45), (53, 46), (58, 51), (48, 52)], s.ball('#e0d2b4'), 1.0)
    o += ''.join(shape(tube([(x, y), (x + 7, y + 3)], [3.2, 1.0]), s.ball('#e0d2b4'), 0.7) for x, y in ((8, 40), (12, 18), (48, 14)))
    return s, o


# ---------- VYDRA ----------
OT, OT_DARK, OT_LIGHT, OT_CREAM = '#6e4a2c', '#34200f', '#a57a4e', '#e3cfa8'


def otter_paw(s, x, y, ang, size=1.0):
    """Plovací tlapka: blána a čtyři prsty."""
    o = ''
    pts = [(x - 1.8 * size, y)]
    for k in (-48, -16, 16, 48):
        a = math.radians(ang + k)
        pts.append((x + math.cos(a) * 5.4 * size, y + math.sin(a) * 5.4 * size))
        a2 = math.radians(ang + k + 16)
        if k < 48:
            pts.append((x + math.cos(a2) * 3.6 * size, y + math.sin(a2) * 3.6 * size))
    o += poly(pts, s.ball('#3d2613'), 0.8)
    for k in (-48, -16, 16, 48):
        a = math.radians(ang + k)
        o += line(f'M{x:.2f} {y:.2f} L{x + math.cos(a) * 4.6 * size:.2f} {y + math.sin(a) * 4.6 * size:.2f}', '#1f1208', 0.6, 0.8)
        o += ell(x + math.cos(a) * 5.4 * size, y + math.sin(a) * 5.4 * size, 0.55, 0.55, '#efe6d0')
    return o


def vydra_top(p):
    """Vlní celým tělem, tlustý ocas kormidluje, hlava zůstává rovně."""
    s = Svg()
    wave = lambda x: 0.0 if p is None else math.sin(p * math.tau + x * 0.105) * max(0.0, 48 - x) * 0.11
    o = ''.join(ell(x, 33 + wave(x), rx, ry, '#000', 0, 0.16) for x, rx, ry in ((14, 14, 5), (33, 17, 12), (50, 11, 9)))
    for hip, foot, ang, shift in (((43, 25), (47, 15.5), -38, 0.0), ((43, 39), (47, 48.5), 38, 0.5),
                                  ((22, 25), (17, 15), -128, 0.5), ((22, 39), (17, 49), 128, 0.0)):
        step = move(p, shift, 4.6)
        yy = wave(hip[0])
        knee = ((hip[0] + foot[0]) / 2 + step * .5 + 1, (hip[1] + foot[1]) / 2 + yy)
        end = (foot[0] + step, foot[1] + yy * .6)
        o += shape(tube([(hip[0], hip[1] + yy + (4 if hip[1] < 32 else -4)), knee, end], [9.0, 6.0, 4.2]), s.ball(shade(OT, -0.18)), 0.9)
        o += otter_paw(s, end[0], end[1], ang, 1.05)
    tail = [(x, 32 + wave(x)) for x in (22, 15, 8, 1, -5)]
    o += shape(tube(tail, [14, 10, 6.8, 4.2, 1.6]), s.back(OT), 1.0)
    o += line('M' + ' L'.join(f'{x} {y:.2f}' for x, y in tail), OT_DARK, 1.0, 0.55)
    upper = [(17, 32), (20, 23.5), (27, 21.5), (33, 24.2), (40, 22.6), (46, 23), (50, 26)]
    body = [(x, y + wave(x)) for x, y in sym(upper)]
    o += shape(body, s.back(OT), 1.15)
    o += fur(body, 150, [OT_DARK, OT_LIGHT], 2.6, backward, 0.5, 21)
    # mokrý lesk na hřbetě
    o += line(f'M22 {27.5 + wave(22):.2f} Q30 {25.5 + wave(30):.2f} 34 {27.6 + wave(34):.2f} M37 {26.6 + wave(37):.2f} Q42 {25.6 + wave(42):.2f} 46 {27 + wave(46):.2f}', '#e9d3b0', 1.1, 0.65)
    bob = move(p, 0.15, 0.7)
    head = ''
    for side in (-1, 1):
        y = 32 + side * 8.6
        head += ell(47.5, y, 2.9, 2.9, s.ball(OT), 0.9) + ell(47.9, y, 1.4, 1.4, '#2a170a')
    skull_shape = sym([(44, 32), (45, 25), (50, 22.8), (55.5, 24.6), (60, 27), (63.5, 29.4)])
    head += shape(skull_shape, s.ball(OT), 1.1) + fur(skull_shape, 30, [OT_DARK, OT_LIGHT], 1.6, backward, 0.45, 4)
    head += shape(sym([(54, 32), (54.5, 26), (58, 26.6), (62, 28.6), (64, 30.4)]), s.ball(OT_CREAM), 0, o=0.95)
    for side in (-1, 1):
        y = 32 + side * 4.6
        head += ell(54.6, y, 1.9, 1.7, '#140c06', 0.5) + ell(55.2, y - 0.6, 0.6, 0.55, '#fff')
        head += line(f'M52.4 {y - side * .2 - 2.0:.2f} q2.4 -0.8 4.4 0.6' if side < 0 else f'M52.4 {y + 2.0:.2f} q2.4 0.8 4.4 -0.6', OT_DARK, 0.8)
    head += shape([(61, 29.4), (63.6, 29.2), (66, 32), (63.6, 34.8), (61, 34.6), (62, 32)], '#1c100a', 0.6) + ell(63.4, 30.6, 0.7, 0.45, '#8d7460')
    twitch = move(p, 0.0, 1.2)
    for side in (-1, 1):
        for i, (dx, dy) in enumerate(((7.0, 4.6), (5.4, 7.4), (3.0, 9.4))):
            x0, y0 = 60.5 - i * 1.0, 32 + side * (3.4 + i * .5)
            head += line(f'M{x0} {y0} q{dx * .6:.1f} {side * dy * .35:.1f} {dx:.1f} {side * (dy + twitch * .4):.2f}', '#f4ecd8', 0.55, 0.95)
            head += ell(x0, y0, 0.35, 0.35, OT_DARK)
    return s, o + at(0, head, bob + wave(50) * .3)


def vydra_dead():
    s = Svg()
    o = ell(29, 40, 32, 13, '#000', 0, 0.16)
    for hip, foot, ang in (((22, 37), (15, 51), 100), ((41, 37), (47, 50), 80)):
        o += shape(tube([hip, foot], [8.0, 4.2]), s.ball(shade(OT, -0.3)), 0.9) + otter_paw(s, foot[0], foot[1], ang)
    o += shape(tube([(20, 31), (10, 31), (2, 35), (-4, 42)], [14, 9, 5.4, 1.8]), s.ball(OT), 1.0)
    body = [(15, 27), (23, 21), (34, 23), (43, 21.5), (50, 28), (47, 39), (34, 41), (21, 39)]
    o += shape(body, s.ball(OT), 1.1) + shape([(20, 35), (31, 33), (45, 34), (43, 39.4), (31, 40), (22, 38.4)], s.ball(OT_CREAM), 0)
    o += fur(body, 90, [OT_DARK, OT_LIGHT], 2.4, lambda x, y: math.pi + 0.1, 0.5, 8)
    for x, y in ((24, 16), (43, 17)):
        o += shape(tube([(x + (3 if x < 30 else -3), 27), (x, y)], [7.0, 3.8]), s.ball(OT), 0.9) + otter_paw(s, x, y, -90, .9)
    o += ell(47, 27, 2.8, 2.8, s.ball(OT), 0.9)
    head = [(45, 30), (51, 27.5), (58, 31), (64, 38), (62.5, 43.5), (55, 43), (47, 39)]
    o += shape(head, s.ball(OT), 1.1) + shape([(53, 41), (57, 37), (63, 39.4), (62, 43), (56, 43)], s.ball(OT_CREAM), 0)
    o += closed_eye(53, 34, 1.2) + ell(63.4, 39.4, 1.8, 2.0, '#1c100a', 0.5) + line('M58 42.4 q2 3 5 2.6', '#d8607a', 1.3)
    o += ''.join(line(f'M60 41 l{dx} {dy}', '#f4ecd8', 0.5) for dx, dy in ((6, -1), (6, 3), (4, 6)))
    return s, o


def vydra_skull():
    s = Svg()
    o = ell(33, 39, 25, 11, '#000', 0, 0.16)
    head = sym([(14, 32), (15, 22), (25, 19), (36, 22), (45, 26), (54, 27), (58, 31.9)])
    o += shape(head, s.ball(BONE), 1.3)
    for side in (-1, 1):
        o += ell(39, 32 + side * 5.6, 4.4, 3.6, '#2b1d12', 0.6) + ell(54.6, 32 + side * 1.6, 1.2, 0.9, '#2b1d12')
        o += poly([(48, 32 + side * 5), (50, 32 + side * 9.4), (52, 32 + side * 4.4)], IVORY, 0.5)
        o += poly([(43, 32 + side * 7), (44.4, 32 + side * 9.6), (46, 32 + side * 6.4)], IVORY, 0.4)
    o += line('M17 32 L28 32 L31 34 L50 32', '#8d8266', 0.8)
    return s, o


# ---------- VARAN ----------
VARAN, VARAN_DARK, VARAN_LIGHT = '#4f5433', '#20230f', '#e2c552'


def varan_claws(x, y, ang):
    o = ''
    for k in (-46, -15, 15, 46):
        a = math.radians(ang + k)
        mx, my = x + math.cos(a) * 4.4, y + math.sin(a) * 4.4
        tx, ty = mx + math.cos(a + math.radians(24 if k > 0 else -24)) * 2.8, my + math.sin(a + math.radians(24 if k > 0 else -24)) * 2.8
        o += line(f'M{x:.2f} {y:.2f} L{mx:.2f} {my:.2f}', O, 2.4) + line(f'M{x:.2f} {y:.2f} L{mx:.2f} {my:.2f}', '#5d6238', 1.2)
        o += line(f'M{mx:.2f} {my:.2f} L{tx:.2f} {ty:.2f}', '#e8ddc0', 1.0)
    return o


def ocellus(x, y, r):
    return ell(x, y, r, r * .9, VARAN_DARK) + ell(x, y, r * .66, r * .6, VARAN_LIGHT) + ell(x + r * .1, y, r * .24, r * .22, VARAN_DARK)


def varan_top(p):
    """Mohutný ještěr: tělo do S, silné nohy s drápy, dlouhý pruhovaný ocas a rozeklaný jazyk."""
    s = Svg()
    wave = lambda x: 0.0 if p is None else math.sin(p * math.tau + x * 0.12) * (max(0.0, 44 - x) * 0.13)
    o = ''.join(ell(x, 34 + wave(x), rx, ry, '#000', 0, 0.16) for x, rx, ry in ((6, 14, 4), (30, 18, 13), (50, 13, 9)))
    for hip, foot, ang, shift in (((40, 25), (47, 13), -40, 0.0), ((40, 39), (47, 51), 40, 0.5),
                                  ((22, 25), (18, 12), -118, 0.5), ((22, 39), (18, 52), 118, 0.0)):
        step, yy = move(p, shift, 5.0), wave(hip[0])
        side = -1 if hip[1] < 32 else 1
        knee = (hip[0] + (foot[0] - hip[0]) * .2 + step * .4 + (3 if foot[0] > hip[0] else -1), 32 + side * 15 + yy * .7)
        end = (foot[0] + step, foot[1] + yy * .4)
        o += shape(tube([(hip[0], 32 + side * 4 + yy), knee, end], [10.5, 7.0, 4.4]), s.ball(shade(VARAN, -0.08)), 1.0)
        o += ell(knee[0], knee[1], 1.6, 1.4, VARAN_LIGHT, 0, 0.55) + varan_claws(end[0], end[1], ang)
    tail = [(x, 32 + wave(x)) for x in (22, 15, 8, 1, -6, -12)]
    o += shape(tube(tail, [13, 9, 6.4, 4.4, 2.6, 0.7]), s.back(VARAN), 1.0)
    for x, w in ((14, 7.6), (6.5, 5.4), (0, 3.8), (-6, 2.2)):
        o += line(f'M{x} {32 + wave(x) - w / 2:.2f} q2 {w / 2:.1f} 0 {w:.1f}', VARAN_LIGHT, 1.5, 0.9)
    o += line('M' + ' L'.join(f'{x} {y:.2f}' for x, y in tail), VARAN_DARK, 1.1, 0.8)
    upper = [(17, 32), (21, 23), (29, 20.4), (37, 22.4), (43, 25.8), (47, 27.2)]
    body = [(x, y + wave(x)) for x, y in sym(upper)]
    o += shape(body, s.back(VARAN), 1.2)
    o += fur(body, 160, [VARAN_DARK, '#8b9158'], 0.6, lambda x, y: 1.6, 1.0, 6)
    for x in (23, 29.5, 36):
        for k in (-6.4, 0.0, 6.4):
            o += ocellus(x + (2.2 if k == 0 else 0), 32 + k + wave(x), 1.7 if k else 2.0)
    for x in (26.4, 33):
        o += line(f'M{x} {22.4 + wave(x):.2f} q2.6 9.6 0 19.2', VARAN_DARK, 1.6, 0.75)
    bob = move(p, 0.15, 1.3)
    neck = shape(tube([(43, 32 + wave(43)), (50, 32 + bob * .5)], [11.5, 8.4]), s.back(VARAN), 1.0)
    neck += line(f'M45.6 {27.4 + bob * .4:.2f} q1.6 4.6 0 9.2 M48.4 {28.2 + bob * .5:.2f} q1.4 3.8 0 7.6', VARAN_DARK, 0.8, 0.85)
    flick = 1.0 if p is None else max(0.0, math.sin(p * math.tau * 2))
    head = ''
    if flick > 0.2:
        t = 64.5 + 5.5 * flick
        head += line(f'M63 32 L{t:.1f} 32 l3 -2.6 M{t:.1f} 32 l3 2.6', '#1c2250', 1.9) + line(f'M63 32 L{t:.1f} 32 l3 -2.6 M{t:.1f} 32 l3 2.6', '#5a63b8', 0.8)
    skull_shape = sym([(47, 32), (48.5, 26.6), (53, 25), (58, 27.4), (62.6, 29), (65.4, 30.8)])
    head += shape(skull_shape, s.ball(VARAN), 1.15)
    head += shape(sym([(53, 32), (57, 30), (62, 30.6), (64.6, 31.9)]), s.ball('#6c7244'), 0, o=0.8)
    for side in (-1, 1):
        head += line(f'M50 {32 + side * 5.4} Q56 {32 + side * 4.6} 63 {32 + side * 2.4}', VARAN_LIGHT, 0.9, 0.9)
        head += ell(53.4, 32 + side * 5.0, 2.3, 1.9, '#e8a21c', 0.7) + ell(53.8, 32 + side * 5.0, 0.8, 1.2, '#120c04') + ell(54.2, 32 + side * 4.6, 0.4, 0.35, '#fff')
        head += line(f'M50.6 {32 + side * 6.2} q3 {side * 1.0} 6 {-side * 1.2}', VARAN_DARK, 1.1)
        head += ell(61.6, 32 + side * 1.9, 0.75, 0.55, '#0e0c04')
    return s, o + neck + at(0, head, bob)


def varan_dead():
    s = Svg()
    o = ell(29, 41, 34, 12, '#000', 0, 0.16)
    for hip, foot, ang in (((23, 37), (15, 51), 100), ((40, 37), (47, 50), 80)):
        o += shape(tube([hip, foot], [8.8, 4.2]), s.ball(shade(VARAN, -0.28)), 0.9) + varan_claws(foot[0], foot[1], ang)
    tail = [(20, 31), (10, 30), (2, 34), (-4, 40), (-7, 47)]
    o += shape(tube(tail, [13, 8.6, 5.4, 3.0, 0.8]), s.ball(VARAN), 1.0)
    o += ''.join(line(f'M{x} {y} l1 7', VARAN_LIGHT, 1.4, 0.9) for x, y in ((9, 26.4), (2.6, 31), (-3, 37)))
    body = [(17, 26), (27, 20.5), (39, 22), (47, 27), (45, 39), (32, 41), (20, 37)]
    o += shape(body, s.ball(VARAN), 1.15) + shape([(20, 34), (32, 33), (44, 34), (41, 39.4), (29, 40.4), (22, 37.6)], s.ball('#d8cd92'), 0)
    o += ''.join(ocellus(x, y, 1.6) for x, y in ((24, 26), (31, 24.4), (38, 26), (28, 30), (35, 30), (42, 30)))
    for x, y in ((21, 16), (43, 17)):
        o += shape(tube([(x + (4 if x < 30 else -4), 27), (x, y)], [8.0, 3.8]), s.ball(VARAN), 0.9) + varan_claws(x, y, -90)
    o += shape([(43, 28), (50, 28), (56, 34), (65, 39), (63, 43.6), (54, 42.4), (45, 38)], s.ball(VARAN), 1.1)
    o += closed_eye(51, 33.6, 1.2) + line('M49 37 L62 41', VARAN_LIGHT, 1.0) + line('M61 43 q3 5 8 4 l1.6 2 m-1.6 -2 l2.4 -0.4', '#4a539e', 1.2)
    return s, o


def varan_skull():
    s = Svg()
    o = ell(33, 39, 28, 11, '#000', 0, 0.16)
    o += shape(sym([(8, 32), (10, 22), (19, 19.5), (28, 24), (42, 26), (54, 27.6), (62, 31)]), s.ball(BONE), 1.3)
    for side in (-1, 1):
        o += ell(23, 32 + side * 6.2, 4.4, 3.4, '#2b1d12', 0.6) + ell(56, 32 + side * 1.7, 1.4, 0.8, '#2b1d12')
        o += ''.join(poly([(x, 32 + side * d), (x + 0.6, 32 + side * (d + 3.0)), (x + 2.0, 32 + side * d)], IVORY, 0.45) for x, d in ((33, 6.0), (39, 5.8), (45, 5.4), (51, 4.6)))
    o += line('M11 32 L30 32 L33 34 L54 32', '#8d8266', 0.8)
    return s, o


# ---------- OBŘÍ ROPUCHA ----------
TOAD, TOAD_DARK, TOAD_WART = '#6d7336', '#2e3014', '#8d8a3e'


def toad_top(p):
    """Skok: přikrčí se, odrazí se zadníma nohama, letí a dopadne."""
    s = Svg()
    stretch = 0.0 if p is None else max(0.0, math.sin(p * math.tau))
    air = 1.0 + stretch * 0.1
    o = ell(31 - stretch * 3, 36 + stretch * 5, 24 - stretch * 4, 17 - stretch * 3, '#000', 0, 0.18)
    legs = ''
    for side in SIDES:
        mix = lambda a, b: (a[0] + (b[0] - a[0]) * stretch, a[1] + (b[1] - a[1]) * stretch)
        hind = [(24, 21), mix((33, 10), (14, 17)), mix((18, 11), (6, 10)), mix((12, 6), (-2, 14))]
        legs += shape(side(tube(hind, [11, 8, 4.6, 3.0])), s.ball(shade(TOAD, -0.12)), 0.9)
        tip = hind[-1]
        legs += ''.join(path_line(side([tip, (tip[0] - 5, tip[1] + k - 1)]), O, 1.3) for k in (-2.6, 0, 2.6))
        front = [(38, 22), mix((45, 14), (49, 15)), mix((52, 15), (57, 20))]
        legs += shape(side(tube(front, [7.4, 4.6, 3.2])), s.ball(shade(TOAD, -0.12)), 0.9)
        tip = front[-1]
        legs += ''.join(path_line(side([tip, (tip[0] + 4.4, tip[1] + k)]), O, 1.2) for k in (-2.4, 0, 2.4))
    body = sym([(13, 32), (17, 21), (28, 17), (40, 18.5), (50, 22), (57, 27), (58.5, 31.9)])
    b = shape(body, s.ball(TOAD), 1.1) + fur(body, 60, [TOAD_DARK, '#a8a456'], 0.7, lambda x, y: 1.2, 0.9, 12)
    for x, y, r in ((20, 26, 2.4), (27, 21, 2.0), (30, 29, 2.8), (22, 37, 2.6), (34, 41, 2.2), (38, 25, 2.0), (40, 36, 2.6), (29, 37, 1.6), (17, 32, 1.8)):
        b += ell(x, y, r, r, s.ball(TOAD_WART), 0.6) + ell(x - r * .3, y - r * .3, r * .3, r * .3, '#c4bd70')
    puff = 1.0 if p is None else 1.0 + 0.3 * max(0.0, -math.sin(p * math.tau))
    b += both(lambda f: ell(*f([(52, 25)])[0], 3.0 * puff, 2.4 * puff, s.ball('#b9b060'), 0.5, 0.9))
    for y in (24, 40):
        b += ell(48, y, 5.0, 4.6, s.ball(TOAD), 0.9) + ell(49, y, 3.0, 2.8, '#e8b32a', 0.5) + ell(49.4, y, 2.2, 0.8, O) + ell(50, y - 1, 0.6, 0.6, '#fff')
    b += line('M54 25.5 q5.5 6.5 0 13', TOAD_DARK, 1.0) + both(lambda f: ell(*f([(56, 29.4)])[0], 0.6, 0.6, '#14110a'))
    scale = lambda part: f'<g transform="translate(32 32) scale({air:.3f}) translate(-32 -32)">{part}</g>'
    return s, o + scale(legs + b)


def toad_dead():
    """Na zádech, světlým břichem vzhůru."""
    s = Svg()
    o = ell(31, 37, 25, 17, '#000', 0, 0.16)
    for side in SIDES:
        o += shape(side(tube([(22, 22), (14, 12), (6, 16), (2, 10)], [10, 7, 4.2, 2.8])), s.ball(shade(TOAD, -0.1)), 0.9)
        o += shape(side(tube([(40, 22), (46, 12), (54, 10)], [7, 4.4, 3.0])), s.ball(shade(TOAD, -0.1)), 0.9)
    o += shape(sym([(13, 32), (17, 20.5), (28, 17), (40, 18.5), (50, 22), (57, 27), (58.5, 31.9)]), s.ball(TOAD), 1.1)
    o += shape(sym([(17, 32), (20, 23), (30, 20), (42, 22), (52, 28), (54, 31.9)]), s.ball('#d8cf9a'), 0.6)
    o += ''.join(ell(x, y, 1.2, 1.0, '#a89f66', 0, 0.8) for x, y in ((24, 27), (30, 38), (35, 26), (40, 35), (27, 33)))
    o += both(lambda f: ''.join(path_line(f([(x, y), (x + 3, y + 3)]), O, 1.1) + path_line(f([(x + 3, y), (x, y + 3)]), O, 1.1) for x, y in ((45, 24),)))
    o += shape(tube([(55, 33), (60, 37), (59, 43)], [3.0, 3.2, 3.6]), s.ball('#d8607a'), 0.6)
    return s, o


def toad_skull():
    s = Svg()
    o = ell(33, 39, 24, 13, '#000', 0, 0.16)
    o += shape(sym([(16, 32), (15, 20), (24, 22), (32, 18.5), (46, 21), (55, 26), (58, 31.9)]), s.ball(BONE), 1.2)
    for side in (-1, 1):
        o += ell(37, 32 + side * 7, 6.2, 4.6, '#2b1d12', 0.6) + ell(52, 32 + side * 2, 1.1, 0.8, '#2b1d12')
    o += line('M18 32 L28 32 L31 34 L48 32', '#8d8266', 0.7)
    return s, o


# ---------- ALIGÁTOR (finální boss Brodu) ----------
GATOR, GATOR_DARK, GATOR_LIGHT, GATOR_BELLY = '#3c4a30', '#1c2416', '#6e7c4a', '#c2b878'


def gator_top(p):
    """Široká tlama, která při chůzi cvaká, hřbet ve třech řadách štítů a mlátící ocas."""
    s = Svg()
    o = ell(30, 37, 32, 14, '#000', 0, 0.2)
    for hip, knee, foot, shift in (((39, 26), (44, 17), (48, 14), 0.0), ((39, 38), (44, 47), (48, 50), 0.5),
                                   ((22, 26), (17, 17), (21, 13), 0.5), ((22, 38), (17, 47), (21, 51), 0.0)):
        step = move(p, shift, 4.5)
        pts = [hip, (knee[0] + step * .5, knee[1]), (foot[0] + step, foot[1])]
        o += shape(tube(pts, [9.0, 6.4, 4.8]), s.ball(shade(GATOR, -0.12)), 0.9)
        for k in (-2.8, -0.4, 2.0):
            x, y = pts[2]
            o += line(f'M{x + 1:.2f} {y} l4.6 {k}', O, 1.9) + line(f'M{x + 1:.2f} {y} l4 {k * .9:.2f}', GATOR_LIGHT, 0.8)
    a, b = move(p, 0.0, 4.0), move(p, 0.25, 6.2)
    tail = [(20, 32), (11, 32 + a * 0.6), (3, 32 + a), (-6, 32 + b)]
    o += shape(tube(tail, [15, 9.4, 5.2, 1.0]), s.back(GATOR), 1.0)
    body = sym([(17, 32), (19, 23.5), (27, 20), (37, 21.5), (44, 24.5), (48, 28)])
    o += shape(body, s.back(GATOR), 1.15)
    o += fur(body, 80, [GATOR_DARK, GATOR_LIGHT], 1.4, lambda x, y: 1.6, 0.8, 71)
    plate = lambda x, y, r: poly([(x - 2.2 * r, y), (x + 0.4 * r, y - 1.9 * r), (x + 2.2 * r, y), (x + 0.4 * r, y + 1.9 * r)], GATOR_DARK, 0.5) + \
        line(f'M{x - 1.4 * r:.2f} {y} L{x + 1.4 * r:.2f} {y}', GATOR_LIGHT, 0.55, 0.9)
    for x in range(21, 45, 5):
        for k in (-5.2, 0.0, 5.2):
            o += plate(x + (2 if k == 0 else 0), 32 + k, 1.15 if k == 0 else 0.95)
    for x, y, r in ((14, 32 + a * 0.6, 1.2), (8, 32 + a * 0.85, 0.95), (2.6, 32 + a, 0.7)):
        o += plate(x, y, r)
    # stará jizva a mech na hřbetě
    o += line('M25 24.5 l7 4.5 M27.5 23.8 l-1.4 3.6 M30.5 25.8 l-1.4 3.6', '#b9a880', 0.8, 0.85)
    o += ''.join(ell(x, y, 2.4, 1.6, '#5f7a2e', 0, 0.55) for x, y in ((34, 39), (23, 36.5), (38, 25)))
    bite = 0.0 if p is None else max(0.0, math.sin(p * math.tau * 2))
    gape = bite * 4.2
    head = ''
    if gape > 0.6:
        head += shape([(48, 26.5), (62, 27.5 - gape), (65, 32), (62, 36.5 + gape), (48, 37.5)], '#7a2a2a', 0.6)
        head += shape([(52, 30.5), (60, 30.8), (60, 33.2), (52, 33.5)], '#b8545a', 0)
    for side in (-1, 1):
        y = lambda d: 32 + side * d
        jaw = [(46, y(0.4)), (45, y(7.6)), (50, y(8.2 + gape * .3)), (55, y(5.6 + gape * .6)), (61, y(5.8 + gape)), (65.5, y(3.4 + gape)), (66, y(0.3 + gape))]
        head += shape(jaw, s.ball(GATOR), 1.1)
        head += ''.join(poly([(x, y(edge + gape * k)), (x + 0.9, y(edge - 2.6 + gape * k)), (x + 1.8, y(edge + gape * k))], IVORY, 0.4)
                        for x, edge, k in ((52.4, 6.4, 0.45), (56, 5.6, 0.75), (59.6, 5.9, 0.95), (63, 4.8, 1.0))) if gape > 0.6 else \
            ''.join(poly([(x, y(edge)), (x + 0.9, y(edge + 2.0)), (x + 1.8, y(edge))], IVORY, 0.35) for x, edge in ((52.4, 6.4), (56, 5.4), (59.6, 5.6), (63, 4.6)))
        head += ell(48.4, y(5.0), 3.4, 2.9, s.ball(shade(GATOR, -0.1)), 0.9) + ell(49.2, y(5.0), 1.9, 1.65, '#ffb21e') + ell(49.6, y(5.0), 0.5, 1.45, '#180a02')
        head += ell(49.9, y(4.3), 0.45, 0.45, '#fff') + line(f'M45.6 {y(7.6)} q3.4 {side * 1.4} 7 {-side * 1.0}', GATOR_DARK, 1.2)
        head += ell(63.2, y(1.9 + gape), 1.7, 1.4, s.ball(GATOR), 0.6) + ell(63.6, y(1.9 + gape), 0.75, 0.65, '#0d120a')
        head += ''.join(ell(x, y(d + gape * .5), 0.7, 0.6, GATOR_DARK) for x, d in ((53, 2.6), (56.5, 3.2), (59, 2.0)))
    if gape <= 0.6:
        head += line('M47 32 L65.6 32', GATOR_DARK, 1.0)
    return s, o + at(move(p, 0.1, 1.2), head)


def gator_dead():
    s = Svg()
    o = ell(32, 39, 33, 15, '#000', 0, 0.18)
    for hip, foot in (((22, 37), (13, 52)), ((40, 37), (50, 52))):
        o += shape(tube([hip, foot], [9.0, 4.4]), shade(GATOR, -0.3), 0.9)
    o += shape(tube([(22, 30), (10, 29), (3, 35), (-2, 44)], [15, 9, 4.8, 1.0]), s.ball(GATOR), 1.0)
    body = [(15, 24), (25, 19), (39, 20), (48, 26), (46, 39), (32, 43), (19, 39)]
    o += shape(body, s.ball(GATOR_BELLY), 1.1)
    for x in range(21, 46, 5):
        o += line(f'M{x} 22 q2.4 9 0 19', '#8a8648', 0.9)
    for x, y in ((20, 14), (45, 14)):
        o += shape(tube([(x + (4 if x < 30 else -4), 25), (x, y)], [8.4, 4.4]), s.ball(GATOR), 0.9)
    o += shape([(44, 26), (52, 27), (58, 34), (66, 37), (65, 44), (55, 43), (46, 39)], s.ball(GATOR), 1.1)
    o += closed_eye(50, 32.6, 1.3) + ''.join(poly([(x, 41), (x + 0.9, 44), (x + 1.8, 41.4)], IVORY, 0.35) for x in (52, 55.6, 59.2))
    o += shape([(57, 42), (61, 46), (59, 50), (55.6, 46)], '#b8545a', 0.6)
    return s, o


def gator_skull():
    s = Svg()
    o = ell(33, 39, 31, 13, '#000', 0, 0.16)
    head = sym([(8, 32), (8.5, 19), (19, 17.5), (28, 23), (40, 25.5), (50, 23), (60, 24), (65, 28), (66, 31.9)])
    o += shape(head, s.ball(BONE), 1.3)
    for side in (-1, 1):
        o += ell(19, 32 + side * 7, 4.2, 3.4, '#2b1d12', 0.6) + ell(60.5, 32 + side * 2.0, 1.5, 1.0, '#2b1d12')
        o += ''.join(poly([(x, 32 + side * d), (x + 1.0, 32 + side * (d + 3.4)), (x + 2.0, 32 + side * d)], IVORY, 0.45) for x, d in ((31, 7.2), (36, 6.6), (41, 6.2), (47, 7.4), (53, 8.0), (59, 7.4)))
    o += line('M10 32 L30 32 L34 34 L56 32', '#8d8266', 0.8)
    return s, o


# ---------- PTÁCI ----------
def bird_neck(s, c, to):
    return shape(tube([(38, 32), (46, 32), (to, 32)], [7, 4.2, 4.4]), s.ball(c), 0.8)


def cap():
    s = Svg()
    c, d = '#eceae4', '#1d1b1f'
    o = ''.join(line(f'M22 {32 + k * 2} L4 {32 + k * 4} l-3 {k * 1.6} M4 {32 + k * 4} l-3 0', '#d8462a', 1.6) for k in (-1, 1))
    o += wings(s, c, d, 30, 14, 5, d, sweep=4, root=37)
    o += shape(sym([(19, 32), (23, 27), (32, 25.5), (41, 29)]), s.ball(c), 0.9)
    o += tail(s, '#f4f2ec', 10, 11, 21) + bird_neck(s, c, 53)
    o += ell(52.5, 32, 3.6, 3.2, s.ball(c), 0.8)
    o += poly([(55, 30.4), (64, 32), (55, 33.6)], '#e0502a', 0.6) + line('M55 32 L62 32', '#8a2e14', 0.5)
    o += eye(53.4, 30, '#3a2a20', 0.8) + eye(53.4, 34, '#3a2a20', 0.8)
    return s, o


def plamenak():
    s = Svg()
    c, d = '#ef8f9c', '#2a1a20'
    o = ''.join(line(f'M22 {32 + k * 1.6} L2 {32 + k * 3} l-2 {k * 2}', '#d65f78', 1.5) for k in (-1, 1))
    o += wings(s, c, d, 29, 13, 5, '#c94a66', sweep=6, root=36)
    o += shape(sym([(19, 32), (23, 27), (32, 25.5), (40, 29)]), s.ball('#f4a0aa'), 0.9)
    bend = (FLAP - 0.83) * 10
    o += shape(tube([(37, 32), (43, 29.6 + bend * .4), (48, 34.4 - bend * .4), (53, 32)], [6, 3.6, 3.4, 3.8]), s.ball('#f4a0aa'), 0.8)
    o += ell(53.6, 32, 3.4, 3.0, s.ball('#f4a0aa'), 0.8)
    o += shape([(55.6, 30), (60, 30.4), (63, 33.4), (62, 36.6), (58.6, 33.6), (55.6, 34)], '#f6e2d8', 0.6) + poly([(61, 32), (63, 33.6), (62, 36.6), (60.2, 34.6)], '#161014', 0.3)
    o += eye(54.4, 30.4, '#f2d02c', 0.8) + eye(54.4, 33.8, '#f2d02c', 0.8)
    return s, o


def obri_orel():
    s = Svg()
    c, d, w = '#4a3428', '#1c120c', '#e9e2d2'
    o = wings(s, c, d, 31, 20, 6, d, sweep=4, root=39)
    for k in (-1, 1):
        o += flap(shape([(37, 32 + k * 4), (39, 32 + k * 17), (35, 32 + k * 22), (30, 32 + k * 12), (31, 32 + k * 5)], w, 0, o=0.95))
    o += tail(s, '#2f2016', 17, 22, 21, 7) + line('M7 25 q3 7 0 14', w, 2.2)
    body = sym([(18, 32), (22, 24.5), (33, 22.5), (44, 26.5)])
    o += shape(body, s.ball(c), 0.95) + fur(body, 45, [d, '#8a6a4e'], 2.6, backward, 0.55, 13)
    for side in SIDES:
        o += poly(side([(23, 26), (16, 21), (19.6, 26.6)]), '#e0a521', 0.7)
    o += shape(sym([(39, 28), (45, 25), (52, 27.4), (54.5, 31.9)]), s.ball(w), 0.95)
    o += both(lambda f: poly(f([(43, 27), (33, 23.4), (42, 29.4)]), w, 0.6))
    o += shape([(53, 29), (58, 29.4), (63, 32.6), (61.6, 36), (60, 33.6), (53, 34.8)], '#e8a81c', 0.8)
    o += eye(50.6, 28.6, '#d8241c', 1.1) + eye(50.6, 35.4, '#d8241c', 1.1) + line('M48 26.4 l5.4 1.6 M48 37.6 l5.4 -1.6', d, 1.2)
    return s, o


# ---------- POTOPENÍ: nad vodou jen hlava ----------
def ripples(k, rx, ry, cx=34):
    o = ''
    for i in range(2):
        t = (k + i * 0.5) % 1.0
        o += f'<ellipse cx="{cx - t * 7:.2f}" cy="32" rx="{rx + t * 9:.2f}" ry="{ry + t * 7:.2f}" fill="none" stroke="#e8f6ff" stroke-width="{1.7 - t:.2f}" opacity="{0.9 * (1 - t) + 0.05:.2f}"/>'
    # brázda za ním
    for side in (-1, 1):
        o += line(f'M{cx - 8} {32 + side * (ry - 1)} q-9 {side * 3} -{16 + k * 4:.1f} {side * (7 + k * 2):.1f}', '#dff0fb', 1.1, 0.55)
    return o


def hroch_ponor(k):
    s = Svg()
    skin, dark = '#8c7880', '#574850'
    o = ell(27, 32, 23, 14, '#1d3f5a', 0, 0.45) + ell(20, 32, 13, 10, '#1d3f5a', 0, 0.3)
    o += ripples(k, 22, 14)
    bob = math.sin(k * math.tau) * 0.8
    head = ''
    head += shape([(14, 29.6), (19, 26.6), (24, 30), (24, 34), (19, 37.4), (14, 34.4)], s.ball(skin), 0.8, o=0.9)
    wag = math.sin(k * math.tau * 2) * 1.2
    for side in (-1, 1):
        head += ell(33, 32 + side * (10.4 + wag * .3), 2.8, 3.2, s.ball(skin), 0.8, turn=side * 30) + ell(33.3, 32 + side * (10.4 + wag * .3), 1.3, 1.6, '#c98a90')
    face = sym([(31, 32), (33, 23.5), (40, 22.5), (45, 27), (51, 24.5), (59, 25), (62, 29), (62.5, 31.9)])
    head += shape(face, s.ball(skin), 1.1)
    for side in (-1, 1):
        head += ell(41, 32 + side * 6.8, 3.0, 2.8, s.ball(skin), 0.8) + ell(41.6, 32 + side * 6.8, 1.5, 1.4, '#140e0a') + ell(42.1, 32 + side * 6.4, .45, .45, '#fff')
        head += ell(57.6, 32 + side * 3.8, 2.2, 1.9, s.ball(skin), 0.7) + ell(58, 32 + side * 3.8, 1.0, 0.8, '#2a1c22')
    head += line('M46 30 q4 2 8 0 M46 34 q4 -2 8 0', dark, 0.7, 0.7)
    o += at(0, head, bob)
    o += f'<ellipse cx="46" cy="32" rx="19" ry="12.5" fill="none" stroke="#cfe8f8" stroke-width="0.8" opacity="0.55"/>'
    return s, o


def krokodyl_ponor(k):
    s = Svg()
    o = ell(26, 32, 27, 8, '#14301c', 0, 0.42)
    sway = math.sin(k * math.tau) * 3.0
    o += shape(tube([(24, 32), (14, 32 + sway * .5), (6, 32 + sway), (0, 32 + sway * 1.5)], [8, 5.4, 3.0, 0.8]), '#27431f', 0, o=0.45)
    o += ripples(k, 17, 8, 40)
    for x, y in ((14, 32 + sway * .5), (20, 32 + sway * .25), (27, 32), (33, 32)):
        o += poly([(x - 2.4, y), (x + 0.6, y - 2.2), (x + 2.4, y), (x + 0.6, y + 2.2)], '#4c5c2a', 0.6)
    head = sym([(41, 30), (44, 25.6), (50, 27), (54, 29.4), (61, 29.6), (63.5, 30.8)])
    h = shape(head, s.ball('#5f7038'), 1.0)
    for side in (-1, 1):
        h += ell(47.6, 32 + side * 4.2, 2.6, 2.3, s.ball('#5f7038'), 0.8) + ell(48.2, 32 + side * 4.2, 1.4, 1.25, '#e8c32a') + ell(48.5, 32 + side * 4.2, 0.4, 1.1, O)
        h += ell(61.6, 32 + side * 1.4, 1.2, 1.0, s.ball('#5f7038'), 0.5) + ell(62, 32 + side * 1.4, 0.55, 0.45, '#1a130d')
    h += line('M50 32 L60 32', '#36421c', 0.8)
    o += at(0, h, math.sin(k * math.tau) * 0.6)
    return s, o


# ---------- zápis ----------
def walk(name, top, dead, skull, px):
    write(name, *top(None), px=px)
    for i in range(10):
        write(f'{name}_{i}', *top(i / 10), px=px)
    write(name + '_dead', *dead(), px=px)
    write(name + '_skull', *skull(), px=192)


for _name, _px in (('tapir', 320), ('pakun', 320), ('buvol', 384)):
    walk(_name, lambda p, n=_name: brod_top(n, p), lambda n=_name: brod_dead(n), lambda n=_name: brod_skull(n), _px)
walk('rak', rak_top, rak_dead, rak_skull, 384)
walk('vydra', vydra_top, vydra_dead, vydra_skull, 320)
walk('varan', varan_top, varan_dead, varan_skull, 384)
walk('ropucha', toad_top, toad_dead, toad_skull, 384)
walk('aligator', gator_top, gator_dead, gator_skull, 512)
for _name, (_make, _px) in {'cap': (cap, 224), 'plamenak': (plamenak, 160), 'obri_orel': (obri_orel, 320)}.items():
    for _i, _k in enumerate((1.0, 0.86, 0.66, 0.86)):
        FLAP = _k
        write_bird(f'{_name}_{_i}', _make(), _px)
    FLAP = 1.0
    write_bird(_name, _make(), _px)
    _s, _o = _make()
    write_bird(_name + '_dead', (_s, f'<g opacity="0.85">{_o}</g>' + ''.join(line(f'M{x} {y} l3 3 m0 -3 l-3 3', '#120c08', 1.0) for x, y in ((49, 27), (49, 34)))), _px)
    write_bird(_name + '_skull', skull_bird(), 128)
for _i in range(6):
    write(f'hippo_ponor{_i}', *hroch_ponor(_i / 6), px=256)
    write(f'krokodyl_ponor{_i}', *krokodyl_ponor(_i / 6), px=320)
