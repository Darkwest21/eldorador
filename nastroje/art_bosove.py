"""Bossové a zvířata z osady na bojišti (pohled shora, hlava doprava): chůze, ležící tělo, lebka."""
import math
import random

from art_zvirata import (O, IVORY, Svg, shade, shape, poly, line, ell, sym, flip, tube, fur, backward, move, write,
                         closed_eye)

SIDES = (lambda q: q, flip)
BONE = '#efe6cc'


def shadow(x=31, y=36, rx=26, ry=13):
    return ell(x, y, rx, ry, '#000', 0, 0.18)


def star(x, y, r, fill):
    return poly([(x, y - r * 1.6), (x + r * .5, y - r * .5), (x + r * 1.6, y), (x + r * .5, y + r * .5), (x, y + r * 1.6),
                 (x - r * .5, y + r * .5), (x - r * 1.6, y), (x - r * .5, y - r * .5)], fill, 0.5)


# ---------- ČTYŘNOŽCI ----------
def antler(s, color, side, big=1.0):
    def br(pts, w):
        return shape(side([(46 + (x - 46) * big, 30 + (y - 30) * big) for x, y in tube(pts, w)]), s.ball(color), 0.8)
    out = br([(46, 28.5), (43, 21), (36, 15.5), (29, 9), (30, 4)], [3.6, 3.2, 2.8, 2.2, 1.0])
    out += br([(43, 21), (48, 16), (52, 11)], [2.6, 2.0, 0.8])
    out += br([(36, 15.5), (38, 10), (41, 5.5)], [2.4, 1.8, 0.8])
    out += br([(29, 9), (23, 7.5), (18, 9)], [2.0, 1.6, 0.7])
    return out + br([(46, 27), (53, 23.5), (58, 24.5)], [2.2, 1.8, 0.7])


def palm(s, color, side):
    """Losí lopaty."""
    blade = [(45, 27), (41, 22), (34, 19), (27, 10), (31, 11), (32, 6), (36.5, 11), (40, 5), (42.5, 12), (48, 7), (47.5, 14), (53, 11), (50, 18), (48, 25)]
    return (shape(side(blade), s.ball(color), 0.9) + line('M' + ' L'.join(f'{x} {y}' for x, y in side([(45, 25), (40, 18), (35, 13)])), shade(color, -0.3), 0.8)
            + line('M' + ' L'.join(f'{x} {y}' for x, y in side([(46, 23), (45, 14)])), shade(color, -0.3), 0.8))


def bull_horn(s, color, side):
    return shape(side(tube([(46, 25), (47, 19), (51, 17), (54, 18.5)], [4.2, 3.0, 2.0, 0.5])), s.ball(color), 0.8)


def musk_horn(s, color, side):
    return shape(side(tube([(48, 31), (47, 23), (51, 19.5), (56, 21), (57.5, 17.5)], [5.6, 4.2, 3.0, 2.0, 0.6])), s.ball(color), 0.8)


def stripes(body_color, xs, half=10.0):
    out = ''
    for i, x in enumerate(xs):
        for k in (-1, 1):
            y = 32 + k * half
            out += shape(tube([(x + 1.6, y), (x - 0.4, 32 + k * half * 0.55), (x + 0.8, 32 + k * (1.6 + i % 2))], [2.8, 2.0, 0.5]), body_color, 0)
    return out


QUADS = {
    'jelen': {'coat': '#a0683c', 'dark': '#6b4022', 'light': '#ecd9ba', 'body': [(12, 32), (14, 27), (20, 25), (29, 26.5), (37, 24.5), (43, 26), (47, 29)],
              'legs': (6.0, 3.0, 2.4), 'spread': 1.0, 'hoof': True, 'tail': 'short', 'face': [(44, 29.6), (48, 27), (53, 28), (59, 29.4), (62, 30.8)],
              'ear': (6, 1.0), 'nose': '#1a130d', 'eye': '#140e0a'},
    'los': {'coat': '#53392a', 'dark': '#2f1f15', 'light': '#a5866a', 'body': [(9, 32), (11, 25.5), (19, 22), (28, 23.5), (37, 19.5), (44, 23), (48, 27)],
            'legs': (7.6, 4.2, 3.2), 'spread': 1.08, 'hoof': True, 'tail': 'short', 'face': [(44, 28), (49, 26.6), (54, 28), (60, 27), (63, 29.6)],
            'ear': (8, 1.1), 'nose': '#3a261a', 'eye': '#140e0a'},
    'zebra': {'coat': '#e9e5da', 'dark': '#22201e', 'light': '#ffffff', 'body': [(12, 32), (14, 25.6), (21, 22.8), (29, 24.5), (37, 23), (43, 25), (47, 29)],
              'legs': (6.8, 3.8, 3.0), 'spread': 1.0, 'hoof': True, 'tail': 'tuft', 'face': [(43.5, 29.4), (48, 26.6), (54, 28), (59, 28.6), (62, 30.2)],
              'ear': (7, 1.0), 'nose': '#2a2522', 'eye': '#140e0a'},
    'lev': {'coat': '#cf9d52', 'dark': '#8f6428', 'light': '#f0d9a8', 'body': [(13, 32), (15, 26.5), (21, 23.5), (29, 25.5), (36, 23), (42, 24), (46, 29)],
            'legs': (7.6, 4.8, 4.0), 'spread': 1.0, 'hoof': False, 'tail': 'tuft', 'face': [(44, 27), (49, 24.6), (55, 26), (59.5, 28.6), (62, 30.8)],
            'ear': (5, 0.9), 'nose': '#3a1f18', 'eye': '#f0b428'},
    'tygr': {'coat': '#dd8430', 'dark': '#22170f', 'light': '#f6e7cf', 'body': [(13, 32), (15, 26), (22, 23), (30, 25), (38, 22.6), (43, 24.6), (47, 29)],
             'legs': (7.6, 4.8, 4.0), 'spread': 1.04, 'hoof': False, 'tail': 'long', 'face': [(44, 27), (48.5, 24), (55, 25.4), (59.5, 28.4), (62, 30.8)],
             'ear': (5, 0.9), 'nose': '#3a1f18', 'eye': '#f0c02a'},
    'bizon': {'coat': '#4f3624', 'dark': '#2a1b10', 'light': '#8a6544', 'body': [(11, 32), (13, 26.5), (20, 25), (27, 24), (33, 17), (43, 17.5), (49, 24)],
              'legs': (7.8, 4.4, 3.4), 'spread': 1.1, 'hoof': True, 'tail': 'tuft', 'face': [(45, 25), (50, 23.6), (56, 27), (60, 28.4), (62, 30.4)],
              'ear': (8, 0.8), 'nose': '#1c130c', 'eye': '#140e0a'},
    'pizmon': {'coat': '#40291b', 'dark': '#20130a', 'light': '#b79d7e', 'body': [(10, 32), (12, 23.5), (20, 19.5), (30, 20), (39, 18.5), (45, 22), (48, 28)],
               'legs': (7.0, 4.2, 3.4), 'spread': 1.16, 'hoof': True, 'tail': 'short', 'face': [(44, 26.5), (50, 25), (56, 27.5), (60, 28.6), (62, 30.6)],
               'ear': (8, 0.6), 'nose': '#6b5442', 'eye': '#140e0a'},
    'sob': {'coat': '#54402f', 'dark': '#2b1f16', 'light': '#b9a48a', 'body': [(9, 32), (11, 26), (17, 22.5), (27, 24), (36, 21.5), (43, 24.5), (46, 28)],
            'legs': (7.0, 3.6, 2.8), 'spread': 1.04, 'hoof': True, 'tail': 'short', 'face': [(45, 29), (49, 26.5), (54, 28), (60, 29), (62.5, 30.8)],
            'ear': (6, 1.0), 'nose': '#b9a48a', 'eye': '#140e0a'},
}


def head_extra(s, name, q):
    out = ''
    if name == 'jelen':
        for side in SIDES:
            out += antler(s, '#d9c49a', side, 0.62)
    elif name == 'los':
        for side in SIDES:
            out += palm(s, '#cdb48a', side)
    elif name == 'bizon':
        for side in SIDES:
            out += bull_horn(s, '#d8cbb0', side)
    elif name == 'pizmon':
        out += shape(sym([(46, 32), (46.5, 27.5), (50, 27), (52, 32 - 0.1)]), s.ball('#c9b48e'), 0.8)
        for side in SIDES:
            out += musk_horn(s, '#d8c7a0', side)
    elif name == 'sob':
        for side in SIDES:
            out += antler(s, '#efe6cc', side)
    return out


def body_extra(s, name, q, body):
    if name == 'zebra':
        return stripes('#22201e', (17, 22, 27, 32, 37, 42), 10.5) + shape(sym([(13, 32), (28, 30.8), (46, 31)]), '#22201e', 0)
    if name == 'tygr':
        return stripes('#22170f', (18, 24, 30, 36, 41), 10.5) + line('M15 32 L44 32', '#22170f', 1.0, 0.7)
    if name == 'bizon':
        hump = sym([(30, 32), (33, 20), (42, 19), (47, 27)])
        return shape(hump, s.ball('#3a2414'), 0) + fur(hump, 70, ['#22140a', '#6b4a2e'], 3.0, backward, 0.7, 31)
    if name == 'pizmon':
        saddle = sym([(20, 32), (22, 27.5), (30, 26.5), (33, 32 - 0.1)])
        return (shape(saddle, s.ball('#a88c6b'), 0) + fur(body, 120, ['#20130a', '#6b4a32'], 4.4, backward, 0.7, 41))
    if name == 'sob':
        cloth = sym([(19, 32), (20, 24), (32, 23), (34, 32 - 0.1)])
        out = shape(cloth, s.ball('#a2372c'), 1.0) + line('M23 24.6 v14.8 M30 24.2 v15.6', '#e8b73a', 1.4)
        for y in (27.5, 32, 36.5):
            out += ell(26.5, y, 1.3, 1.3, '#e8b73a', 0.5)
        return out
    if name == 'jelen':
        return ''.join(ell(x, y, 0.8, 0.6, q['light'], 0, 0.8) for x, y in ((20, 28), (25, 36), (30, 28.5), (34, 35.5), (23, 32.5), (38, 29)))
    return ''


def quad_top(name, p):
    q = QUADS[name]
    s = Svg()
    out = shadow()
    wide, mid, low = q['legs']
    spread = q['spread']
    for hip, paw_x, y, shift in (((39, 26), 45, 19, 0.0), ((39, 38), 45, 45, 0.5), ((19, 26), 16, 19.5, 0.5), ((19, 38), 16, 44.5, 0.0)):
        px = paw_x + move(p, shift, 5.5)
        py = 32 + (y - 32) * spread
        out += shape(tube([hip, ((hip[0] + px) / 2 + 1, (hip[1] + py) / 2), (px, py)], [wide, mid, low]), s.ball(shade(q['coat'], -0.18)), 0.8)
        if q['hoof']:
            out += ell(px + 1, py, 2.6, 2.3, '#24190f', 0.6)
        else:
            out += ell(px + 1, py, 3.4, 2.7, s.ball(shade(q['coat'], -0.05)), 0.7) + line(f'M{px + 2.6} {py - 1} h1.8 M{px + 2.8} {py + .8} h1.8', O, 0.45)
    sway = move(p, 0.25, 3.0)
    start = q['body'][0][0] + 1
    if q['tail'] == 'short':
        out += shape(tube([(start, 32), (start - 5.5, 32 + sway * 0.4)], [4.6, 1.6]), q['light'], 0.7)
    else:
        tail = [(start + 1, 32), (start - 5, 32 + sway * 0.5), (start - 10, 32 + sway)]
        wide_tail = [4.4, 3.4, 2.6] if q['tail'] == 'long' else [3.0, 1.8, 1.4]
        out += shape(tube(tail, wide_tail), s.ball(q['coat']), 0.8)
        if q['tail'] == 'tuft':
            out += shape(tube([(start - 8, 32 + sway * 0.85), (start - 11.5, 32 + sway * 1.15)], [4.2, 1.8]), q['dark'], 0.5)
        else:
            out += line(f'M{start - 3} {30 + sway * .3:.1f} v4 M{start - 7} {30 + sway * .7:.1f} v4', q['dark'], 1.2)
    body = sym(q['body'])
    out += shape(body, s.back(q['coat']), 1.05)
    out += fur(body, 80, [q['dark'], shade(q['coat'], 0.18)], 2.3, backward, 0.5, 2 + len(name))
    out += body_extra(s, name, q, body)
    if name in ('jelen', 'los', 'sob'):
        x = q['body'][0][0] + 0.6
        out += shape(sym([(x, 32), (x + 2, 28), (x + 6, 27.6), (x + 7.5, 32 - 0.1)]), q['light'], 0)
    bob = move(p, 0.1, 1.0)
    head = ''
    if name == 'lev':
        ring = [(46.5 + math.cos(i / 18 * math.tau) * (12.5 if i % 2 else 10.4), 32 + math.sin(i / 18 * math.tau) * (14 if i % 2 else 11.6)) for i in range(18)]
        head += shape(ring, s.ball('#8a5a28'), 0.9) + fur(ring, 90, ['#5c3916', '#b47d38'], 3.2, lambda x, y: math.atan2(y - 32, x - 48), 0.6, 51)
    if name == 'sob':
        ruff = sym([(34, 32), (36, 25.5), (43, 23), (48, 27), (50, 30)])
        head += shape(ruff, s.ball('#8d775e'), 0.9) + fur(ruff, 34, ['#6b5946'], 2.2, lambda x, y: math.pi, 0.6, 5)
    ear_at, ear_k = q['ear']
    for side in SIDES:
        head += poly(side([(45, 32 - ear_at), (45 - 3.6 * ear_k, 32 - ear_at - 5 * ear_k), (50.4, 32 - ear_at + 1)]), s.ball(q['coat']), 0.8)
    face = sym(q['face'])
    head += shape(face, s.ball(q['coat']), 0.95)
    head += fur(face, 24, [q['dark'], shade(q['coat'], 0.15)], 1.5, backward, 0.45, 9)
    tip = q['face'][-1][0]
    if name in ('lev', 'tygr', 'jelen', 'zebra'):
        head += shape(sym([(tip - 8, 32), (tip - 5, 29.6), (tip - 0.6, 30.6)]), q['dark'] if name == 'zebra' else q['light'], 0)
    if name == 'tygr':
        head += line('M46 29 l5 1.6 M46 35 l5 -1.6 M50 26.6 l3 3 M50 37.4 l3 -3', q['dark'], 1.1)
    if name == 'zebra':
        head += line('M45 29 l8 1 M45 35 l8 -1 M47 27 l5 2 M47 37 l5 -2', q['dark'], 1.2)
    head += ell(tip - 0.4, 32, 1.7 if name != 'los' else 2.6, 2.2 if name != 'los' else 3.4, q['nose'], 0.5)
    for y in (29.2, 34.8):
        head += ell(tip - 9, y, 1.2, 1.0, q['eye'], 0.4)
        if q['eye'] != '#140e0a':
            head += ell(tip - 8.7, y, 0.45, 0.7, O)
        else:
            head += ell(tip - 8.6, y - 0.3, 0.3, 0.25, '#ffffff')
    head += head_extra(s, name, q)
    return s, out + f'<g transform="translate({bob:.2f} 0)">{head}</g>'


def quad_dead(name):
    q = QUADS[name]
    s = Svg()
    coat, dark = q['coat'], q['dark']
    out = ell(31, 37, 28, 14, '#000', 0, 0.16)
    wide, mid, low = q['legs']
    paw = (lambda x, y: ell(x, y, 2.5, 2.2, '#24190f', 0.6)) if q['hoof'] else (lambda x, y: ell(x, y, 3.0, 2.5, s.ball(coat), 0.7))
    for pts in ([(22, 34), (16, 42), (15, 50)], [(37, 35), (43, 43), (51, 46)]):
        out += shape(tube(pts, [wide, mid, low]), shade(coat, -0.35), 0.8) + paw(*pts[-1])
    out += shape(tube([(15, 28), (8, 28), (4, 31)], [4, 3, 2]), s.ball(coat), 0.8)
    body = [(12, 29), (17, 21.5), (28, 20.5), (39, 20), (46, 26), (46, 34), (40, 39), (29, 38), (17, 38.5), (12.5, 34.5)]
    out += shape(body, s.ball(coat), 1.0) + fur(body, 70, [dark, shade(coat, 0.18)], 2.4, lambda x, y: math.pi + 0.15, 0.5, 7)
    if name in ('zebra', 'tygr'):
        for i, x in enumerate((18, 24, 30, 36, 42)):
            out += shape(tube([(x + 2, 22.5 + i % 2), (x, 28), (x + 1, 33)], [2.8, 2.0, 0.4]), dark, 0)
    if name == 'sob':
        out += shape([(21, 21.4), (34, 21), (35, 36), (22, 37)], s.ball('#a2372c'), 0.9) + line('M24 22 v14 M32 21.5 v14', '#e8b73a', 1.4)
    for pts in ([(18, 34), (10, 38), (5, 44)], [(41, 33), (50, 38), (58, 39)]):
        out += shape(tube(pts, [wide + 0.6, mid, low]), s.ball(coat), 0.8) + paw(*pts[-1])
    head = [(41, 27), (47, 28.5), (51, 33), (57, 39), (61, 45), (59, 48), (52, 47.5), (45, 44), (40, 37)]
    if name == 'lev':
        ring = [(44 + math.cos(i / 16 * math.tau) * (12 if i % 2 else 10), 34 + math.sin(i / 16 * math.tau) * (13 if i % 2 else 10.6)) for i in range(16)]
        out += shape(ring, s.ball('#8a5a28'), 0.9) + fur(ring, 70, ['#5c3916', '#b47d38'], 3.0, lambda x, y: math.atan2(y - 34, x - 44), 0.6, 52)
    if name in ('jelen', 'sob'):
        for pts in ([(46, 30), (50, 22), (47, 14), (52, 9)], [(48, 31), (56, 27), (59, 19)]):
            out += shape(tube(pts, [2.8, 2.2, 1.6, 0.6][:len(pts)]), s.ball('#e0d2ac'), 0.7)
        out += shape(tube([(50, 22), (55, 18)], [1.8, 0.5]), s.ball('#e0d2ac'), 0.6) + shape(tube([(47, 14), (43, 9)], [1.8, 0.5]), s.ball('#e0d2ac'), 0.6)
    if name == 'los':
        out += shape([(46, 31), (44, 22), (47, 12), (50, 16), (53, 9), (55, 15), (60, 13), (57, 21), (59, 26), (51, 29)], s.ball('#cdb48a'), 0.9)
    out += shape(head, s.ball(coat), 0.95)
    out += poly([(45, 31), (51, 26), (50.5, 35)], s.ball(coat), 0.8)
    if name in ('bizon', 'pizmon'):
        out += shape(tube([(50, 33), (57, 30), (59, 24)], [4.2, 2.8, 0.6]), s.ball('#d8cbb0'), 0.8)
    out += closed_eye(50.5, 38.5) + ell(60, 46, 1.7, 1.8, q['nose'], 0.5) + line('M51 44.4 q4 1 7.5 2.4', O, 0.6)
    return s, out


def quad_skull(name):
    s = Svg()
    out = ell(33, 38, 22, 13, '#000', 0, 0.16)
    cat = name in ('lev', 'tygr')
    head = [(14, 32), (15, 24), (22, 20.5), (31, 22), (38, 26), (48, 27.5), (54, 30)] if cat else [(14, 32), (16, 23.5), (25, 22.5), (33, 26), (45, 28), (55, 29), (58, 31)]
    for side in SIDES:
        if name in ('jelen', 'sob', 'los'):
            out += antler(s, '#e0d2ac', side, 0.62 if name == 'jelen' else 1.0) if name != 'los' else palm(s, '#cdb48a', side)
        if name == 'bizon':
            out += shape(side(tube([(24, 24), (26, 17), (32, 15), (37, 17)], [4.6, 3.2, 2.0, 0.5])), s.ball('#d8cbb0'), 0.8)
        if name == 'pizmon':
            out += shape(side(tube([(27, 31), (24, 22), (28, 17.5), (35, 19), (38, 14.5)], [5.6, 4.2, 3.0, 2.0, 0.6])), s.ball('#d8c7a0'), 0.8)
    out += shape(sym(head), s.ball(BONE), 1.2)
    for side in (-1, 1):
        out += ell(30, 32 + side * 5.4, 3.0, 2.6, '#2b1d12', 0.6) + ell(sym(head)[len(head) - 1][0] - 3.4, 32 + side * 1.4, 1.3, 0.9, '#2b1d12')
    out += line('M17 32 L27 32 L30 33 L36 32', '#8d8266', 0.7)
    if cat:
        for side in (-1, 1):
            out += poly([(46, 32 + side * 4), (54, 32 + side * 7), (49, 32 + side * 2.6)], IVORY, 0.7)
    return s, out


# ---------- KROKODÝL ----------
CROC, CROC_DARK = '#5f7038', '#36421c'


def croc_top(p):
    s = Svg()
    out = shadow(31, 36, 29, 10)
    for hip, fx, y, shift in (((40, 28), 45, 18, 0.0), ((40, 36), 45, 46, 0.5), ((25, 28), 22, 17.5, 0.5), ((25, 36), 22, 46.5, 0.0)):
        px = fx + move(p, shift, 4.0)
        out += shape(tube([hip, ((hip[0] + px) / 2 - 1, (hip[1] + y) / 2), (px, y)], [6.4, 4.4, 3.4]), s.ball(shade(CROC, -0.15)), 0.8)
        for k in (-1.7, 0, 1.7):
            out += line(f'M{px + 1} {y} l3.4 {k}', O, 1.4) + line(f'M{px + 1} {y} l3 {k * .9}', CROC, 0.7)
    a, b = move(p, 0.0, 3.0), move(p, 0.25, 4.6)
    tail = [(24, 32), (15, 32 + a * 0.6), (8, 32 + a), (2, 32 + b)]
    out += shape(tube(tail, [11, 6.6, 3.6, 0.8]), s.back(CROC), 0.9)
    body = sym([(20, 32), (22, 26), (28, 24), (37, 25), (43, 27), (47, 29.5)])
    out += shape(body, s.back(CROC), 1.05)
    for x, y in [(x, 32 + k * (3.2 - 0.0)) for x in range(22, 43, 4) for k in (-1, 1)] + [(16, 32 + a * 0.6), (11, 32 + a * 0.9), (6.5, 32 + a)]:
        out += poly([(x - 1.8, y), (x + 0.6, y - 1.5), (x + 1.8, y), (x + 0.6, y + 1.5)], CROC_DARK, 0.4)
    out += fur(body, 40, [CROC_DARK, shade(CROC, 0.2)], 1.2, lambda x, y: 1.6, 0.6, 61)
    head = sym([(43, 30), (45, 26.4), (50, 27), (54, 29.4), (61, 29.6), (63, 30.8)])
    bob = move(p, 0.1, 0.8)
    h = shape(head, s.ball(CROC), 1.0)
    for k in (-1, 1):
        h += ''.join(poly([(x, 32 + k * 2.6), (x + 0.8, 32 + k * 4.4), (x + 1.6, 32 + k * 2.6)], IVORY, 0.3) for x in (53, 55.6, 58.2, 60.6))
        h += ell(48, 32 + k * 3.6, 1.8, 1.6, s.ball(CROC), 0.6) + ell(48.4, 32 + k * 3.6, 1.0, 0.9, '#e8c32a') + ell(48.6, 32 + k * 3.6, 0.3, 0.8, O)
        h += ell(61.4, 32 + k * 1.3, 0.6, 0.45, '#1a130d')
    h += line('M50 32 L60 32', CROC_DARK, 0.8)
    return s, out + f'<g transform="translate({bob:.2f} 0)">{h}</g>'


def croc_dead():
    s = Svg()
    out = ell(32, 38, 30, 12, '#000', 0, 0.16)
    for hip, foot in (((22, 36), (15, 48)), ((40, 36), (48, 48))):
        out += shape(tube([hip, foot], [6, 3.4]), shade(CROC, -0.3), 0.8)
    out += shape(tube([(24, 31), (14, 30), (8, 34), (3, 40)], [11, 6, 3.4, 0.8]), s.ball(CROC), 0.9)
    body = [(18, 27), (26, 23), (38, 23.5), (46, 28), (44, 38), (32, 40), (21, 37)]
    out += shape(body, s.ball('#b9b56e'), 1.0)
    for x in range(23, 43, 5):
        out += line(f'M{x} 25.5 q2 7 0 13', '#8a8648', 0.8)
    for x, y in ((21, 20), (44, 21)):
        out += shape(tube([(x + (3 if x < 30 else -3), 27), (x, y)], [5.6, 3]), s.ball(CROC), 0.8)
    out += shape([(43, 28), (49, 29), (55, 34), (62, 37), (61, 41), (52, 40), (45, 38)], s.ball(CROC), 1.0)
    out += closed_eye(48.5, 33) + ''.join(poly([(x, 38.6), (x + 0.8, 40.6), (x + 1.6, 38.8)], IVORY, 0.3) for x in (52, 55, 58))
    return s, out


def croc_skull():
    s = Svg()
    out = ell(33, 38, 27, 10, '#000', 0, 0.16)
    head = sym([(8, 32), (10, 23.5), (20, 22.5), (28, 27), (44, 29), (56, 28.6), (61, 30.6)])
    out += shape(head, s.ball(BONE), 1.2)
    for side in (-1, 1):
        out += ell(18, 32 + side * 4.6, 3.0, 2.4, '#2b1d12', 0.6) + ell(56, 32 + side * 1.2, 1.0, 0.7, '#2b1d12')
        out += ''.join(poly([(x, 32 + side * 3.2), (x + 0.9, 32 + side * 5.6), (x + 1.8, 32 + side * 3.2)], IVORY, 0.4) for x in (31, 36, 41, 46, 51))
    out += line('M11 32 L52 32', '#8d8266', 0.7)
    return s, out


# ---------- ŽELVA ----------
TURTLES = {'a': ('#7d8f4e', '#5f6b35', '#a8945a'), 'b': ('#6e6a4c', '#4a3a2c', '#8a6a44'), 'c': ('#77806c', '#7f8288', '#5c6066')}


def turtle_legs(s, skin, p, bare):
    out = ''
    k = 7.0 if bare else 3.0
    for hip, foot, shift in (((40, 24), (50, 13), 0.0), ((40, 40), (50, 51), 0.5), ((22, 24), (12, 14), 0.5), ((22, 40), (12, 50), 0.0)):
        fx, fy = foot[0] + move(p, shift, k), foot[1]
        if bare:
            out += shape(tube([hip, ((hip[0] + fx) / 2 + 2, (hip[1] + fy) / 2), (fx, fy)], [7, 4.4, 4.4]), s.ball(skin), 0.9)
        else:
            out += shape(tube([hip, (fx, fy)], [8, 6.4]), s.ball(skin), 0.9)
        d = 1 if foot[0] > 32 else -0.4
        out += ell(fx + d, fy, 3.6, 3.0, s.ball(shade(skin, -0.2)), 0.8)
        for c in (-1.6, 0, 1.6):
            out += line(f'M{fx + d + 2.6} {fy + c} l2.2 {c * 0.3}', '#e6dcc0', 0.8)
    return out


def turtle_head(s, skin, x, bare, beak):
    face = sym([(43 + x, 29), (48 + x, 28.4), (52 + x, 26), (58 + x, 27), (61.6 + x, 30.5)])
    out = shape(face, s.ball(skin), 1.0) + fur(face, 16, [shade(skin, -0.35)], 1.1, lambda a, b: 1.6, 0.5, 3)
    for y in (29, 35):
        out += ell(55 + x, y, 1.6, 1.3, '#ffd23a' if bare else '#1a130d', 0.5)
        if bare:
            out += ell(55.4 + x, y, 0.6, 0.9, '#1a130d') + line(f'M{52.6 + x} {y + (-2.4 if y < 32 else 2.4)} l4.6 {1.6 if y < 32 else -1.6}', O, 1.2)
        else:
            out += ell(55.5 + x, y - 0.4, 0.45, 0.4, '#ffffff')
    if beak:
        return out + poly([(59.5 + x, 29.6), (63 + x, 32), (59.5 + x, 34.4)], '#c9a35a', 0.7)
    return out + line(f'M{60 + x} 29.8 q1.6 2.2 0 4.4', O, 0.8)


def oval(cx, cy, rx, ry, n=12):
    return [(cx + math.cos(i / n * math.tau) * rx, cy + math.sin(i / n * math.tau) * ry) for i in range(n)]


def hexa(cx, cy, r, fill, edge):
    pts = [(cx + math.cos(i / 6 * math.tau) * r, cy + math.sin(i / 6 * math.tau) * r) for i in range(6)]
    return poly(pts, fill, 1.0, edge) + poly([(cx + (x - cx) * .5, cy + (y - cy) * .5) for x, y in pts], 'none', 0.6, edge)


def turtle_shell(s, kind):
    skin, shell, rim = TURTLES[kind]
    out = ''
    if kind == 'b':
        for i in range(14):
            a = i / 14 * math.tau + 0.22
            if abs(math.cos(a)) > 0.93 and math.cos(a) > 0:
                continue
            x, y = 30 + math.cos(a) * 19.5, 32 + math.sin(a) * 16
            t = (-math.sin(a) * 3, math.cos(a) * 3)
            out += poly([(x + t[0], y + t[1]), (30 + math.cos(a) * 27, 32 + math.sin(a) * 22.5), (x - t[0], y - t[1])], '#e6dcc0', 0.8)
    out += shape(oval(30, 32, 21, 17.5), s.ball(rim), 1.2) + shape(oval(30, 32, 17.5, 14), s.ball(shell), 1.0)
    for i in range(10):
        a = i / 10 * math.tau
        out += line(f'M{30 + math.cos(a) * 17.5:.1f} {32 + math.sin(a) * 14:.1f} L{30 + math.cos(a) * 20.6:.1f} {32 + math.sin(a) * 17.2:.1f}', shade(rim, -0.45), 0.8)
    cells = [(30, 32), (39.5, 32), (20.5, 32), (34.8, 24), (25.2, 24), (34.8, 40), (25.2, 40)]
    if kind == 'a':
        for c in cells:
            out += hexa(*c, 5.2, s.ball(shade(shell, 0.08)), shade(shell, -0.45))
        rng = random.Random(4)
        for cx, cy, n in ((22, 24, 40), (38, 38, 30), (40, 26, 16)):
            for _ in range(n):
                out += ell(cx + rng.gauss(0, 2.4), cy + rng.gauss(0, 1.8), round(rng.uniform(.6, 1.3), 2), round(rng.uniform(.5, 1.1), 2), rng.choice(['#8fb04a', '#a9c65c', '#6f9138']))
    elif kind == 'b':
        for c in cells:
            out += hexa(*c, 5.2, s.ball(shell), '#24170f')
        for cx, cy in ((21, 32), (30, 32), (39, 32)):
            out += poly([(cx - 4, cy - 3), (cx + 4.5, cy), (cx - 4, cy + 3)], '#cbbd98', 0.9)
    else:
        for cx, cy, r, c in ((22, 27, 6.4, '#9a9da3'), (31, 38, 6.8, '#8b8e94'), (40, 30, 6, '#a7aab0'), (31, 25, 5, '#777a80'), (21, 38, 5, '#a2a5ab'), (38, 39, 4.4, '#8e9198')):
            pts = [(cx + math.cos(i / 6 * math.tau + cx) * r * (1 if i % 2 else .8), cy + math.sin(i / 6 * math.tau + cx) * r * (1 if i % 2 else .8)) for i in range(6)]
            out += poly(pts, s.ball(c), 0.9)
        for cx, cy in ((31, 31), (27, 33.5), (34.5, 34)):
            out += poly([(cx, cy - 4.4), (cx + 2.2, cy), (cx, cy + 2.6), (cx - 2.2, cy)], '#69d6e8', 0.7) + line(f'M{cx - .6} {cy - 2.6} v2.6', '#e8fbff', 0.6)
    return out


def turtle_top(kind, bare, p):
    skin = TURTLES[kind][0]
    s = Svg()
    out = shadow(31, 36, 19 if bare else 25, 13 if bare else 18)
    out += shape(tube([(18, 32), (7, 32 + move(p, 0.25, 2.0))], [6, 1.4]), s.ball(skin), 0.8)
    out += turtle_legs(s, skin, p, bare)
    bob = move(p, 0.1, 1.0)
    if bare:
        body = sym([(15, 32), (18, 25.5), (27, 22.5), (37, 23.5), (44, 27.5), (47, 30)])
        out += shape(body, s.ball(shade(skin, 0.12)), 1.0)
        for x in (22, 28, 34, 39):
            out += line(f'M{x} 25.5 q3 6.5 0 13', shade(skin, -0.3), 0.8)
        out += fur(body, 30, [shade(skin, -0.3)], 1.0, lambda a, b: 0.3, 0.6, 8)
        return s, out + f'<g transform="translate({bob:.2f} 0)">{turtle_head(s, shade(skin, 0.05), 1, True, kind == "b")}</g>'
    return s, out + f'<g transform="translate({bob:.2f} 0)">{turtle_head(s, skin, 1, False, kind == "b")}</g>' + turtle_shell(s, kind)


def turtle_dead(kind):
    s = Svg()
    skin = TURTLES[kind][0]
    out = ell(32, 37, 26, 15, '#000', 0, 0.16)
    for pts in ([(24, 28), (15, 17)], [(40, 28), (48, 16)], [(24, 36), (16, 49)], [(40, 36), (49, 47)]):
        out += shape(tube(pts, [7, 4]), s.ball(skin), 0.9)
    body = sym([(15, 32), (19, 25), (29, 22), (39, 24), (45, 29)])
    out += shape(body, s.ball('#c9bd86'), 1.0) + line('M24 25 v14 M31 23.5 v17 M38 25 v14 M17 32 H44', '#8f8350', 0.8)
    out += shape([(43, 29), (50, 31), (58, 36), (59, 40), (52, 40), (44, 35)], s.ball(skin), 1.0) + closed_eye(52, 34.6, 0.9)
    return s, out


def turtle_skull():
    s = Svg()
    out = ell(33, 38, 20, 12, '#000', 0, 0.16)
    out += shape(sym([(18, 32), (20, 23), (31, 21), (42, 25), (48, 29.5), (50, 31)]), s.ball(BONE), 1.2)
    for side in (-1, 1):
        out += ell(37, 32 + side * 5, 3.6, 3.0, '#2b1d12', 0.6)
    out += line('M22 32 L34 32 M46 30 L46 34', '#8d8266', 0.8)
    return s, out


def every(name, top, dead, skull, px):
    write(name, *top(None), px=px)
    for i in range(10):
        write(f'{name}_{i}', *top(i / 10), px=px)
    write(name + '_dead', *dead(), px=px)
    write(name + '_skull', *skull(), px=192)


BIG = {'sob': 384, 'los': 384, 'bizon': 384, 'pizmon': 320, 'zebra': 320, 'lev': 320, 'tygr': 320, 'jelen': 256}
for kind, px in BIG.items():
    every(kind, lambda p, n=kind: quad_top(n, p), lambda n=kind: quad_dead(n), lambda n=kind: quad_skull(n), px)
every('krokodyl', croc_top, croc_dead, croc_skull, 384)
for k in TURTLES:
    for bare in (False, True):
        every(f'turtle_{k}' + ('_bare' if bare else ''), lambda p, k=k, bare=bare: turtle_top(k, bare, p),
              lambda k=k: turtle_dead(k), turtle_skull, 384)
