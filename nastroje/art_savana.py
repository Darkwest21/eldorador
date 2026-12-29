"""Zvířata Soutěsky a tygr (pohled shora, hlava doprava): chůze, ležící tělo, lebka.
Realističtější styl: vrásky, srst, měkké stíny. Spouštět z kořene projektu."""
import math
import pathlib
import random

from art_zvirata import (O, IVORY, Svg, shade, spline, d_of, shape, poly, line, ell, sym, flip, tube, fur, backward,
                         move, write, inside, bristles, closed_eye, wolf_top, wolf_skull, boar_skull, mammoth_skull, hippo_skull)
import art_zvirata

SIDES = (lambda q: q, flip)


def soft(s, x, y, rx, ry, color, o=0.7, turn=0):
    """Měkký stín nebo světlo: sval, hrb, prohlubeň."""
    key = 's' + color[1:] + str(int(o * 100))
    s.defs[key] = (f'<radialGradient id="{key}" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="{color}" stop-opacity="{o}"/>'
                   f'<stop offset="0.6" stop-color="{color}" stop-opacity="{o * 0.55}"/><stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>')
    return ell(x, y, rx, ry, f'url(#{key})', turn=turn)


def clip(s, key, pts, body):
    s.defs[key] = f'<clipPath id="{key}"><path d="{d_of(pts)}"/></clipPath>'
    return f'<g clip-path="url(#{key})">{body}</g>'


def wrinkles(pts, n, color, length, angle, w=0.35, seed=1, o=0.6):
    """Vrásky: krátké prohnuté tahy uvnitř obrysu."""
    rng = random.Random(seed)
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    out, done, tries = [], 0, 0
    while done < n and tries < n * 40:
        tries += 1
        x, y = rng.uniform(min(xs), max(xs)), rng.uniform(min(ys), max(ys))
        if not inside(pts, x, y):
            continue
        a = angle(x, y) + rng.uniform(-0.3, 0.3)
        length_now = length * rng.uniform(0.6, 1.4)
        ex, ey = x + math.cos(a) * length_now, y + math.sin(a) * length_now
        if not inside(pts, ex, ey):
            continue
        b = rng.uniform(-0.8, 0.8)
        out.append(f'M{x:.1f} {y:.1f} Q{(x+ex)/2 - math.sin(a)*b:.1f} {(y+ey)/2 + math.cos(a)*b:.1f} {ex:.1f} {ey:.1f}')
        done += 1
    return line(' '.join(out), color, w, o)


def speckle(pts, n, colors, r0, r1, seed=1, o=0.35):
    rng = random.Random(seed)
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    out, done = '', 0
    while done < n:
        x, y = rng.uniform(min(xs), max(xs)), rng.uniform(min(ys), max(ys))
        if inside(pts, x, y):
            r = rng.uniform(r0, r1)
            out += ell(x, y, r, r * 0.75, rng.choice(colors), o=o, turn=rng.randrange(180))
            done += 1
    return out


def stripe(x0, y0, x1, y1, w, color, bend=1.6):
    """Tygří pruh: od boku se zužuje ke hřbetu."""
    mx, my = (x0 + x1) / 2 + bend, (y0 + y1) / 2
    nx, ny = -(y1 - y0), x1 - x0
    n = math.hypot(nx, ny) or 1
    nx, ny = nx / n * w / 2, ny / n * w / 2
    return shape([(x0 + nx, y0 + ny), (mx + nx * 0.55, my + ny * 0.55), (x1, y1), (mx - nx * 0.55, my - ny * 0.55), (x0 - nx, y0 - ny)], color, 0, o=0.95)


# ---------- DINGO ----------
def dingo_top(p):
    old = art_zvirata.WOLF, art_zvirata.WOLF_DARK, art_zvirata.WOLF_LIGHT
    art_zvirata.WOLF, art_zvirata.WOLF_DARK, art_zvirata.WOLF_LIGHT = '#cf8f45', '#96602a', '#f4e2bd'
    s, o = wolf_top(p)
    art_zvirata.WOLF, art_zvirata.WOLF_DARK, art_zvirata.WOLF_LIGHT = old
    sway = move(p, 0.25, 4.0)
    return s, o + shape(tube([(7.5, 32 + sway * 0.7), (2.6, 32 + sway)], [5.4, 2.4]), '#fbf3e0', 0.5)


# ---------- HYENA ----------
def hyena_top(p):
    s = Svg(); c, d, l = '#b39a70', '#4a3826', '#d8c59c'
    o = ''
    for hip, (px, y), sh in (((40, 25), (44, 16.5), 0.0), ((40, 39), (44, 47.5), 0.5), ((18, 27), (16, 22), 0.5), ((18, 37), (16, 42), 0.0)):
        big = hip[0] > 30
        px = px + move(p, sh, 5.5)
        o += shape(tube([hip, ((hip[0] + px) / 2 + 0.8, (hip[1] + y) / 2), (px, y)], [8 if big else 6, 5.4 if big else 4, 4.2 if big else 3.2]), s.ball(shade(c, -0.15)), 0.8)
        o += ell(px + 1, y, 3.6 if big else 2.8, 2.7 if big else 2.1, s.ball(d), 0.7)
    sway = move(p, 0.25, 2.2)
    o += shape(tube([(14, 32), (9, 32 + sway * 0.5), (5, 33 + sway)], [3.6, 4.6, 2.0]), d, 0.7)
    body = sym([(13, 32), (15, 27.5), (21, 25), (28, 24), (35, 19), (42, 20), (46, 25), (48, 29)])
    o += shape(body, s.back(c), 1.0) + fur(body, 90, [d, l], 2.2, backward, 0.5, 51)
    rng = random.Random(5)
    for x, y in ((18, 28), (22, 36), (25, 27), (29, 34), (31, 27), (35, 37), (37, 25), (20, 32), (27, 31), (40, 34), (17, 35), (33, 32)):
        o += ell(x + rng.uniform(-1, 1), y + rng.uniform(-1, 1), rng.uniform(1.3, 2.1), rng.uniform(1.1, 1.7), d, 0, 0.9)
    o += bristles([(30, 31.6), (38, 31.4), (46, 31.6)], -1, 3.0, d, -0.9) + bristles([(30, 32.4), (38, 32.6), (46, 32.4)], 1, 3.0, d, -0.9)
    head = ''
    for y, ey in ((23.6, 24.0), (40.4, 40.0)):
        head += ell(45.6, y, 3.6, 4.2, s.ball(c), 0.9) + ell(46, ey, 1.9, 2.4, d)
    face = sym([(43.5, 30), (46, 25.5), (51, 24.6), (55, 27), (58, 28.6)])
    head += shape(face, s.ball(c), 0.95)
    head += shape(sym([(52, 29), (57, 28.4), (61.5, 29.6), (62.8, 32)]), s.ball(d), 0.85)
    for y in (27.8, 36.2):
        head += ell(52, y, 1.3, 1.1, '#e0b040', 0.4) + ell(52.4, y, 0.5, 0.7, O)
    head += ell(61.8, 32, 1.7, 2.2, '#140e0a', 0.5)
    head += poly([(57, 34.6), (58.2, 36.8), (59.4, 34.6)], '#fbf6e8', 0.35) + poly([(57, 29.4), (58.2, 27.2), (59.4, 29.4)], '#fbf6e8', 0.35)
    return s, o + f'<g transform="translate({move(p, 0.1, 1.0):.2f} 0)">{head}</g>'


# ---------- ŽIRAFA ----------
def patches(seed, box, r=3.1, color='#8a5328'):
    """Síť nepravidelných skvrn, mezi nimi zůstávají světlé proužky."""
    rng = random.Random(seed)
    x0, y0, x1, y1 = box
    seeds = []
    nx, ny = int((x1 - x0) / r) + 1, int((y1 - y0) / (r * 1.03)) + 1
    for gx in range(nx):
        for gy in range(ny):
            seeds.append((x0 + gx * r + (gy % 2) * r / 2 + rng.uniform(-0.8, 0.8), y0 + gy * r * 1.03 + rng.uniform(-0.8, 0.8)))
    cells = ''
    for i, (ax, ay) in enumerate(seeds):
        cell = [(ax - 5, ay - 5), (ax + 5, ay - 5), (ax + 5, ay + 5), (ax - 5, ay + 5)]
        for j, (bx, by) in enumerate(seeds):
            if i == j or (ax - bx) ** 2 + (ay - by) ** 2 > 80:
                continue
            mx, my, dx, dy = (ax + bx) / 2, (ay + by) / 2, bx - ax, by - ay
            out = []
            for k in range(len(cell)):
                P, Q = cell[k], cell[(k + 1) % len(cell)]
                sp, sq = (P[0] - mx) * dx + (P[1] - my) * dy, (Q[0] - mx) * dx + (Q[1] - my) * dy
                if sp <= 0:
                    out.append(P)
                if sp * sq < 0:
                    t = sp / (sp - sq)
                    out.append((P[0] + (Q[0] - P[0]) * t, P[1] + (Q[1] - P[1]) * t))
            cell = out
        if len(cell) > 2:
            cx, cy = sum(q[0] for q in cell) / len(cell), sum(q[1] for q in cell) / len(cell)
            cells += poly([(cx + (x - cx) * 0.78, cy + (y - cy) * 0.78) for x, y in cell], color, 0, o=0.92)
    return cells


def giraffe_top(p):
    s = Svg(); c, d = '#e3bd7c', '#4f3016'
    o = ''
    for (hx, hy), (px, y), sh in (((27, 27), (32, 20), 0.0), ((27, 37), (30, 44.5), 0.5), ((11, 28), (10, 21.5), 0.5), ((11, 36), (8, 42.5), 0.0)):
        x = px + move(p, sh, 5)
        leg = tube([(hx, hy), ((hx + x) / 2 + 0.6, (hy + y) / 2), (x, y)], [6.2, 3.4, 2.4])
        o += shape(leg, s.ball('#c89c62'), 0.55) + poly([(x + 0.4, y - 1.4), (x + 2.6, y - 0.9), (x + 2.6, y + 0.9), (x + 0.4, y + 1.4)], '#3a2512', 0.35)
    sway = move(p, 0.25, 2.4)
    o += line(f'M7 32 q-4 0.5 -6 {2.5 + sway:.1f}', O, 1.7) + line(f'M7 32 q-4 0.5 -6 {2.5 + sway:.1f}', c, 0.8)
    o += shape(tube([(2, 34 + sway), (-1.5, 37 + sway)], [2.4, 0.8]), '#2c1c0e', 0.3)
    body = sym([(6, 32), (7.5, 27.5), (11.5, 25), (17, 24.6), (23, 23.2), (28.5, 25), (32.5, 28.6)])
    neck = [(25, 28.2), (33, 28.4), (42, 29.6), (51, 30), (54, 30.3), (54, 33.7), (51, 34), (42, 34.4), (33, 35.6), (25, 35.8)]
    o += shape(neck, s.back(c), 0.7) + shape(body, s.back(c), 0.75)
    cells = patches(11, (4, 23.5, 56, 41))
    o += clip(s, 'zb', body, cells) + clip(s, 'zn', neck, cells)
    o += clip(s, 'zb2', body, soft(s, 19, 23, 17, 5, '#3b230e', 0.65) + soft(s, 19, 41, 17, 5, '#3b230e', 0.7)
              + soft(s, 26, 28.5, 5, 3.5, '#fff2d0', 0.5) + soft(s, 12, 29, 5, 4, '#fff2d0', 0.4) + soft(s, 18, 32, 12, 1.6, '#4a2c10', 0.4))
    o += clip(s, 'zn2', neck, soft(s, 39, 28.6, 16, 2.2, '#3b230e', 0.55) + soft(s, 39, 35.6, 16, 2.4, '#3b230e', 0.65))
    o += bristles([(27, 32), (52, 32)], -1, 1.6, d, -0.9) + line('M27 32.2 L52 32.2', d, 0.8, 0.8)
    head = ''
    for side in SIDES:
        head += shape(side([(54.5, 29.6), (52.4, 26.6), (50.5, 23.8), (54, 24.8), (56.4, 29)]), s.ball('#cfa463'), 0.55)
        head += line('M%.1f %.1f L%.1f %.1f' % (*side([(55, 29.8)])[0], *side([(52.6, 28)])[0]), '#6b4420', 1.3)
        head += ell(*side([(52.3, 27.8)])[0], 1.0, 1.0, '#24160a', 0.3)
    face = sym([(53, 29.8), (55.5, 28.4), (59, 29.4), (63, 30), (66, 30.6), (67.4, 32)])
    head += shape(face, s.ball('#d7ad6a'), 0.7)
    head += soft(s, 57, 32, 4, 2.4, '#8a5328', 0.8) + soft(s, 65, 32, 3.4, 2.4, '#6e5038', 0.8)
    for y in (29.3, 34.7):
        head += ell(58, y, 1.0, 0.75, '#140c06', 0.3)
    for y in (31, 33):
        head += ell(65.8, y, 0.6, 0.45, '#2a1a0e')
    return s, o + f'<g transform="translate({move(p, 0.1, 1.2):.2f} 0)">{head}</g>'


# ---------- SLON ----------
def elephant_top(p):
    s = Svg(); c, d = '#85807b', '#45403c'
    o = soft(s, 29, 34, 33, 25, '#000000', 0.28)
    for (x, y), sh in (((33, 17.5), 0.0), ((31, 46.5), 0.5), ((11, 18.5), 0.5), ((12, 45.5), 0.0)):
        px = x + move(p, sh, 4.0)
        o += shape(tube([(px - 5, 25 if y < 32 else 39), (px, y)], [11, 9.6]), s.ball('#6f6a66'), 0.7)
        o += ''.join(line(f'M{px + 3.8 - abs(i)} {y + i * 2.6 - 1} q1.2 1 0 2', '#2a2420', 0.7) for i in (-1, 0, 1))
    sway = move(p, 0.0, 2.4)
    o += line(f'M5 32 q-3.5 1 -4.5 {6 + sway:.1f}', O, 1.9) + line(f'M5 32 q-3.5 1 -4.5 {6 + sway:.1f}', c, 1.0)
    o += shape(tube([(0.6, 37.5 + sway), (0.2, 41 + sway)], [1.6, 0.5]), '#2a2420', 0.3)
    body = sym([(4.5, 32), (6, 24), (10, 19), (17, 16.8), (24, 18.5), (31, 17.6), (37, 20.5), (41, 27)])
    o += shape(body, s.back(c), 0.8)
    o += clip(s, 'sb', body, soft(s, 12, 27, 9, 7, '#e0d9d0', 0.35) + soft(s, 30, 27, 8, 6, '#e0d9d0', 0.3) + soft(s, 21, 32, 18, 2.2, '#2c2724', 0.45)
              + soft(s, 22, 16, 22, 7, '#1c1815', 0.6) + soft(s, 22, 48, 22, 7, '#1c1815', 0.65)
              + speckle(body, 60, ['#57514c', '#a49d94', '#8b7a64'], 0.6, 1.8, 3, 0.35)
              + wrinkles(body, 150, d, 3.0, lambda x, y: math.pi / 2 + (y - 32) * 0.03, 0.32, 4, 0.6)
              + line('M14 19 Q9.5 32 14 45', d, 0.7, 0.55) + line('M31 19 Q35.5 32 31 45', d, 0.7, 0.55))
    flapping = 1.0 + 0.06 * (0.0 if p is None else math.sin(p * math.tau))
    ear = [(x, 32 + (y - 32) * flapping) for x, y in
           [(46.5, 25), (44.5, 17), (39, 10.5), (32, 8), (28.5, 11.5), (30, 16.5), (29, 20), (33, 25), (38, 27.5), (44, 29)]]
    head = ''
    for i, side in enumerate(SIDES):
        e = side(ear)
        head += soft(s, *side([(32, 17)])[0], 9, 10, '#000000', 0.45)
        head += shape(e, s.ball('#827d78'), 0.75)
        inner = wrinkles(e, 40, d, 2.6, lambda x, y: math.atan2(y - (26 if i == 0 else 38), x - 45), 0.3, 8 + i, 0.65)
        veins = ''.join(line('M%.1f %.1f Q%.1f %.1f %.1f %.1f' % (*side([(44, 25)])[0], *side([(q[0] + 4, q[1] + 4)])[0], *side([q])[0]), '#5a524c', 0.5, 0.6)
                        for q in ((32, 11), (31.5, 17), (33, 23), (38.5, 13)))
        head += clip(s, f'se{i}', e, soft(s, *side([(37, 18)])[0], 7, 7, '#2a2522', 0.5) + veins + inner + speckle(e, 14, ['#6a6460', '#a89a90'], 0.5, 1.2, 9 + i, 0.4))
        head += line('M%.1f %.1f Q%.1f %.1f %.1f %.1f' % (*side([(29, 11.5)])[0], *side([(31, 8.6)])[0], *side([(35, 9)])[0]), '#b9b1a8', 0.7, 0.8)
    swing = move(p, 0.35, 2.6)
    face = sym([(38, 29), (41, 24.5), (46, 22.8), (51, 24.6), (54, 28.5), (55, 30.5)])
    trunk = [(52, 32), (57, 32 + swing * .3), (61.5, 32.8 + swing * .65), (65.5, 34.6 + swing), (68, 37.4 + swing)]
    for side in SIDES:
        head += shape(tube(side([(51, 27.6), (57, 24.4), (62.5, 23.8), (67, 25.4)]), [2.7, 2.1, 1.4, 0.5]), s.ball('#e8dcc0'), 0.5)
        head += line('M%.1f %.1f Q%.1f %.1f %.1f %.1f' % (*side([(52, 27.2)])[0], *side([(58, 23.9)])[0], *side([(65, 24.6)])[0]), '#fffaea', 0.4, 0.8)
    head += shape(tube(trunk, [8.0, 5.6, 4.2, 3.2, 2.4]), s.back('#7f7a75'), 0.7)
    head += line(' '.join(f'M{x} {32 - h + max(x - 57, 0) * swing * .1 + max(x - 62, 0) * .45:.1f} q1.1 {h} 0 {h * 2}' for x, h in
                          ((53.6, 3.6), (55.4, 3.0), (57.2, 2.6), (59, 2.4), (60.8, 2.1), (62.6, 1.9), (64.4, 1.6))), d, 0.45, 0.8)
    head += shape(face, s.ball('#8b8681'), 0.75)
    head += clip(s, 'sf', face, soft(s, 45, 28, 4, 3, '#e5ded5', 0.45) + soft(s, 45, 36, 4, 3, '#e5ded5', 0.3) + soft(s, 46, 32, 7, 1.3, '#2c2724', 0.55)
                 + wrinkles(face, 45, d, 2.2, lambda x, y: math.pi / 2, 0.3, 12, 0.65))
    for y in (25.6, 38.4):
        head += soft(s, 49.5, y, 2.6, 2.0, '#1a1512', 0.8) + ell(49.7, y, 0.85, 0.65, '#1b120a')
    return s, o + f'<g transform="translate({move(p, 0.1, 0.6):.2f} 0)">{head}</g>'


# ---------- NOSOROŽEC (boss) ----------
def rhino_top(p, rage=0.0):
    s = Svg(); d, l = '#2a2624', '#b9b2a8'
    mix = lambda a, b: '#%02x%02x%02x' % tuple(round(int(a[i:i + 2], 16) * (1 - rage * 0.5) + int(b[i:i + 2], 16) * rage * 0.5) for i in (1, 3, 5))
    c = mix('#605a55', '#7a3428')
    o = soft(s, 32, 34, 36, 27, '#000000', 0.35)
    for (x, y), sh, front in (((43, 14), 0.0, True), ((41, 50), 0.5, True), ((13, 15), 0.5, False), ((13, 49), 0.0, False)):
        px = x + move(p, sh, 5.0)
        root = (px - 4, 25 if y < 32 else 39)
        o += shape(tube([root, (px - 1, (root[1] + y) / 2), (px, y)], [13, 9.4, 8.4]), s.ball(mix('#514c48', '#642c22')), 0.75)
        o += soft(s, px - 2.5, (root[1] + y) / 2, 4, 3, l, 0.35)
        o += line(f'M{px - 2} {y - 3.4} q2 3.4 0 6.8 M{px - 4.6} {y - 3} q1.6 3 0 6', d, 0.5, 0.75)
        o += ''.join(line(f'M{px + 3.6 - abs(i) * 0.9} {y + i * 2.4 - 0.9} q1.1 0.9 0 1.8', '#171311', 0.8) for i in (-1, 0, 1))
    sway = move(p, 0.2, 2.0)
    o += line(f'M5 32 Q0 30.5 -1.5 {26.5 + sway:.1f}', O, 2.4) + line(f'M5 32 Q0 30.5 -1.5 {26.5 + sway:.1f}', c, 1.3)
    o += shape(tube([(-1.4, 26.8 + sway), (-3, 22.5 + sway)], [3.0, 0.8]), '#1d1816', 0.3)
    body = sym([(4, 32), (5.5, 23.5), (10, 18.5), (16, 17), (22, 20), (26.5, 18.5), (31, 13), (38, 12.5), (44, 17), (47.5, 24), (49.5, 28)])
    o += shape(body, s.back(c), 1.0)
    muscles = (soft(s, 36, 21, 9, 7.5, '#efe6da', 0.42) + soft(s, 36, 43, 9, 7.5, '#efe6da', 0.3) + soft(s, 12, 23, 7, 5.5, '#efe6da', 0.38) + soft(s, 12, 41, 7, 5.5, '#efe6da', 0.26)
               + soft(s, 27.5, 24, 3.5, 9, '#000000', 0.6) + soft(s, 27.5, 40, 3.5, 9, '#000000', 0.65) + soft(s, 43.5, 23, 3, 7, '#000000', 0.5) + soft(s, 43.5, 41, 3, 7, '#000000', 0.55)
               + soft(s, 24, 32, 24, 1.8, '#000000', 0.55) + soft(s, 24, 12, 24, 7, '#000000', 0.6) + soft(s, 24, 52, 24, 7, '#000000', 0.65)
               + speckle(body, 90, ['#3a3431', '#8f857a', '#6e5540'], 0.5, 1.7, 31, 0.45)
               + wrinkles(body, 130, d, 2.4, lambda x, y: math.pi / 2 + (y - 32) * 0.04, 0.32, 32, 0.65))
    o += clip(s, 'nb', body, muscles)
    for path in ('M23.5 20 Q18.5 32 23.5 44', 'M31.5 13.5 Q27 22 30 32 Q27 42 31.5 50.5', 'M44.5 18.5 Q50.5 32 44.5 45.5', 'M11 19 Q15 24 13.5 30 M11 45 Q15 40 13.5 34'):
        o += line(path, '#171311', 1.3, 0.85) + f'<g transform="translate(1.1 0)">{line(path, l, 0.55, 0.6)}</g>'
    for path in ('M33 17 l8 7 M36 16.5 l7 6', 'M13 36 l7 7', 'M34 44 l3 -4 l4 2'):
        o += line(path, '#d9a89a', 0.75, 0.95) + f'<g transform="translate(0 0.7)">{line(path, "#3c1f19", 0.4, 0.8)}</g>'
    if rage > 0.3:
        for path in ('M46 25 l-4 2 l1 3 l-4 1', 'M46 39 l-4 -2 l1 -3 l-4 -1', 'M36 26 l-3 3 l2 2 l-3 2'):
            o += line(path, '#ff3a18', 0.7, rage)
    head = ''
    for side in SIDES:
        head += shape(side([(48, 24.5), (44.5, 21.5), (42.5, 16), (47, 17.5), (51, 22.5)]), s.ball(mix('#57514d', '#6c2e24')), 0.7)
        head += shape(side([(47.6, 23), (45, 20), (44.2, 18), (47, 19.5), (49, 22.5)]), '#2d2421', 0)
        head += line('M%.1f %.1f l-2.4 %.1f' % (*side([(42.8, 16.2)])[0], -2 if side([(0, 0)])[0][1] == 0 else 2), '#1d1816', 0.7)
    face = sym([(46, 27.5), (49, 23), (53.5, 23.5), (57, 26.4), (61.5, 25.2), (66, 27), (68, 32)])
    head += shape(face, s.ball(mix('#645d57', '#81372a')), 0.9)
    head += clip(s, 'nf', face, soft(s, 56, 27.5, 8, 2.6, '#000000', 0.55) + soft(s, 56, 36.5, 8, 2.6, '#000000', 0.55)
                 + soft(s, 52, 32, 6, 3.6, '#efe6da', 0.4) + wrinkles(face, 45, d, 1.9, lambda x, y: math.pi / 2, 0.3, 33, 0.7))
    for y, k in ((27.3, 1), (36.7, -1)):
        head += soft(s, 54, y, 2.8, 2.2, '#000000', 0.85)
        if rage > 0:
            head += soft(s, 54.6, y + 0.3 * k, 4.2, 3.0, '#ff2a10', rage)
        head += poly([(53.4, y - 0.2), (56.2, y + 0.9 * k), (53.8, y + 1.1 * k)], '#ff4a22' if rage > 0 else '#c9461e', 0)
        head += line(f'M51.6 {y - 2.3 * k} L57.4 {y + 0.2 * k}', '#15110f', 1.5)
    for y in (28.4, 35.6):
        head += ell(64.6, y, 1.3, 0.95, '#120d0b', 0.3, turn=30 if y < 32 else -30)
    head += soft(s, 62, 34.5, 10, 4, '#000000', 0.55)
    horn2 = [(53, 29.3), (56.5, 29.6), (62, 32), (56.5, 34.4), (53, 34.7)]
    head += shape(horn2, s.back('#a5977c'), 0.7) + line('M54.6 29.8 q1 2.2 0 4.4 M56.8 30.2 q0.8 1.8 0 3.6', '#4d422f', 0.4, 0.8)
    horn = [(60, 28.6), (64, 29), (70, 30.4), (76.5, 32), (70, 33.6), (64, 35), (60, 35.4)]
    head += shape(horn, s.back('#cabb9a'), 0.85) + soft(s, 62.5, 32, 4.5, 3.6, '#2c2216', 0.85)
    head += line('M62.6 29.3 q1.2 2.7 0 5.4 M65.4 30 q1 2 0 4 M68 30.7 q0.8 1.4 0 2.6', '#5d5038', 0.45, 0.85) + line('M63 30.7 L75 31.9', '#f3ead2', 0.55, 0.9)
    return s, o + f'<g transform="translate({move(p, 0.1, 0.8):.2f} 0)">{head}</g>'


# ---------- TYGR ----------
TIGER, TIGER_DARK, TIGER_WHITE = '#c87327', '#1d120b', '#f1e6d2'


def tiger_top(p):
    s = Svg(); c, d, w = TIGER, TIGER_DARK, TIGER_WHITE
    o = soft(s, 31, 35, 30, 16, '#000000', 0.3)
    for hip, (px, y), sh in (((39, 27), (45.5, 19.5), 0.0), ((39, 37), (44, 44.5), 0.5), ((18, 28), (15, 21), 0.5), ((18, 36), (17, 43), 0.0)):
        x = px + move(p, sh, 6.5)
        front = hip[0] > 30
        leg = tube([hip, ((hip[0] + x) / 2 + (1 if front else -1.5), (hip[1] + y) / 2), (x, y)], [9 if front else 10, 5.6, 4.4])
        o += shape(leg, s.ball(shade(c, -0.1)), 0.65)
        o += clip(s, f'tl{int(px)}{int(y)}', leg, stripe((hip[0] + x) / 2 - 2.5, y, (hip[0] + x) / 2, (hip[1] + y) / 2, 1.6, d, 1.0)
                  + stripe((hip[0] + x) / 2 + 1.5, y, (hip[0] + x) / 2 + 3, (hip[1] + y) / 2, 1.3, d, 0.8))
        o += ell(x + 1.2, y, 3.4, 2.7, s.ball(shade(c, 0.04)), 0.6) + line(f'M{x + 3} {y - 1.3} h2 M{x + 3.3} {y} h2.1 M{x + 3} {y + 1.3} h2', d, 0.4, 0.8)
    sway = move(p, 0.25, 4.5)
    tail_pts = [(13, 32), (7, 32 + sway * 0.35), (2, 32 + sway), (-3.5, 32 + sway * 0.7), (-6, 30 + sway * 0.3)]
    tail = tube(tail_pts, [4.6, 3.8, 3.4, 3.2, 3.0])
    o += shape(tail, s.ball(c), 0.65)
    o += clip(s, 'tt', tail, ''.join(line(f'M{x} {18} L{x - 0.8} {48}', d, 1.5) for x in (9, 5.2, 1.4, -2.4)) + shape(tube([(-4, 31 + sway * 0.6), (-8, 29 + sway * 0.2)], [6, 4]), d, 0))
    body = sym([(11, 32), (12.5, 26.5), (17, 24), (23, 24.8), (29, 26), (35, 23.4), (40.5, 23.6), (45, 26.5), (48, 29.5)])
    o += shape(body, s.back(c), 0.85)
    rng = random.Random(77)
    marks = ''
    for i, x in enumerate((15, 19, 23.5, 28, 32, 36.5, 41)):
        for k in (-1, 1):
            reach = rng.uniform(1.2, 4.2)
            x0 = x + rng.uniform(-1, 1)
            marks += stripe(x0 + 1.2, 32 + k * 12, x0 - rng.uniform(0.2, 2.2), 32 + k * reach, rng.uniform(1.7, 2.8), d, rng.uniform(0.8, 2.2))
            if i % 2 == 0:
                marks += stripe(x0 + 3, 32 + k * 12, x0 + 1.8, 32 + k * 6.5, 1.2, d, 0.8)
    o += clip(s, 'tb', body, marks + soft(s, 30, 22, 22, 4.6, '#f6e6c8', 0.55) + soft(s, 30, 42, 22, 4.6, '#f6e6c8', 0.5)
              + soft(s, 38, 28.5, 6, 3.6, '#ffdf9c', 0.45) + soft(s, 17, 28.5, 5, 3.4, '#ffdf9c', 0.4) + soft(s, 30, 32, 20, 1.4, '#5a2c08', 0.55))
    o += fur(body, 150, [shade(c, -0.45), shade(c, 0.22), c], 2.0, backward, 0.35, 12, 0.7)
    head = ''
    for side in SIDES:
        head += shape(side([(45.5, 27), (44.2, 23), (47.5, 21.6), (50.2, 25)]), s.ball('#3a2414'), 0.6)
        head += ell(*side([(46.8, 23.8)])[0], 1.3, 0.9, w, o=0.9)
    ruff = sym([(43, 32), (44.5, 25.5), (49, 23.8), (53, 25.4), (55, 28)])
    head += shape(ruff, s.ball(c), 0.7)
    head += fur(ruff, 36, [w, shade(c, 0.2)], 2.6, lambda x, y: math.atan2(y - 32, x - 56), 0.45, 13, 0.85)
    face = sym([(45, 29), (48.5, 26), (53, 25.8), (56.5, 28.2), (60, 29), (62.4, 30.6)])
    head += shape(face, s.ball(c), 0.7)
    head += clip(s, 'tf', face, soft(s, 59.5, 29.4, 4.6, 2.8, w, 1.0) + soft(s, 59.5, 34.6, 4.6, 2.8, w, 1.0) + soft(s, 52, 27, 3, 1.6, w, 0.9) + soft(s, 52, 37, 3, 1.6, w, 0.9)
                 + ''.join(stripe(x0, 32 + k * y0, x1, 32 + k * y1, 1.0, d, 0.4) for k in (-1, 1) for x0, y0, x1, y1 in
                           ((46, 6, 50.5, 3.6), (46.5, 3.4, 49.5, 1.2), (50.5, 7, 54, 4.6))) + line('M47 32 L52 32', d, 0.9, 0.8))
    for y, k in ((29.2, 1), (34.8, -1)):
        head += ell(53.8, y, 1.05, 0.8, '#d9a022', 0.45) + ell(54.0, y, 0.35, 0.55, O) + line(f'M52.4 {y - 1.3 * k} L55.4 {y - 0.3 * k}', d, 0.7)
    head += shape(sym([(60.6, 30.8), (62.6, 30.4), (63.6, 32)]), '#a85a52', 0.35)
    for y, k in ((30, -1), (34, 1)):
        head += line(f'M59.5 {y} q2 {k * 2} 3.6 {k * 5} M58.6 {y + k * 0.6} q0.8 {k * 2.4} 1 {k * 5.4}', '#fbf6ea', 0.25, 0.9)
    return s, o + f'<g transform="translate({move(p, 0.1, 1.1):.2f} 0)">{head}</g>'


# ---------- PTÁCI ----------
def marabou(lift=0.0):
    """lift: 0 = křídla naplno roztažená, 1 = stažená při mávnutí."""
    s = Svg(); c, d = '#39424a', '#161b20'
    span = 1.0 - 0.2 * lift
    o = ''
    for side in (-1, 1):
        def W(x, y):
            return (x - 2.5 * lift * (y / 30.0), 32 + side * y * span)
        for i, (bx, by, tx, ty) in enumerate(((38, 24, 37, 39), (35.5, 24, 32.5, 38.5), (33, 23.5, 28, 37), (30.5, 22.5, 24, 34.5), (28.5, 21, 21, 31.5), (27, 19, 19, 28))):
            o += shape(tube([W(bx, by), W((bx + tx) / 2 + 1.2, (by + ty) / 2 + 0.8), W(tx, ty)], [3.0, 2.5, 0.9]), s.ball(d), 0.45)
            o += line('M%.1f %.1f L%.1f %.1f' % (*W(bx, by), *W(tx, ty)), '#55606a', 0.25, 0.8)
        wing = [W(40, 5), W(43, 12), W(41.5, 19), W(40.5, 27), W(34, 25), W(28, 21), W(24.5, 15), W(23, 8), W(27, 4)]
        o += shape(wing, s.ball(c), 0.65)
        for i in range(9):
            y = 6 + i * 2.1
            o += shape(tube([W(30, y), W(23.5 + i * 0.25, y + 1.2), W(20.5 + i * 0.5, y + 2.0)], [2.3, 2.0, 0.7]), s.ball(shade(d, 0.05)), 0.35)
            o += line('M%.1f %.1f L%.1f %.1f' % (*W(29, y + 0.2), *W(22 + i * 0.4, y + 1.6)), '#8d98a2', 0.22, 0.7)
        for row, (x0, count, length, col) in enumerate(((31.5, 9, 4.6, '#2c343c'), (35, 9, 3.8, '#3a444e'), (38.2, 8, 3.0, '#48545f'))):
            for i in range(count):
                y = 5.5 + i * 2.4 + row * 0.6
                o += shape([W(x0 + 2, y - 1.3), W(x0 - length * 0.4, y - 1.1), W(x0 - length, y + 0.6), W(x0 - length * 0.3, y + 1.4), W(x0 + 2, y + 1.3)], col, 0.3)
                o += line('M%.1f %.1f L%.1f %.1f' % (*W(x0 + 1, y), *W(x0 - length * 0.7, y + 0.4)), '#8a96a1', 0.2, 0.55)
        o += line('M%.1f %.1f Q%.1f %.1f %.1f %.1f' % (*W(40.5, 4.5), *W(45, 14), *W(39.5, 27)), '#6c7884', 0.8, 0.9)
    for y in (-2.6, -1.0, 0.6, 2.2):
        o += shape(tube([(23, 32 + y * 0.6), (16, 32 + y * 1.1), (11.5, 32 + y * 1.5)], [3.0, 2.4, 1.0]), s.ball('#3b434b'), 0.35)
    o += soft(s, 17, 32, 6, 4, '#e9e5da', 0.75)
    for y in (30.7, 33.3):
        o += line(f'M21 {y} L3 {y}', O, 1.7) + line(f'M21 {y} L3 {y}', '#c9c2b6', 0.9)
        o += line(f'M3.2 {y} l-3.4 {-0.9 if y < 32 else 0.9} M3.2 {y} l-3.8 0.2 M3.4 {y} l-2.6 {1.2 if y < 32 else -1.2}', '#4a423a', 0.55)
    body = sym([(19, 32), (22.5, 27), (29, 24.8), (37, 25.4), (43, 28.4), (45.5, 30.5)])
    o += shape(body, s.back(c), 0.65)
    o += clip(s, 'mb', body, wrinkles(body, 70, '#8793a0', 2.6, lambda x, y: math.pi + (y - 32) * 0.05, 0.25, 21, 0.6) + soft(s, 33, 32, 9, 2.0, '#000000', 0.5))
    rng = random.Random(4)
    for i in range(46):
        a = rng.uniform(-math.pi * 0.95, math.pi * 0.95)
        r = rng.uniform(0.4, 1.0)
        x, y = 43.5 + math.cos(a) * 2.6 * r, 32 + math.sin(a) * 5.0 * r
        o += line(f'M{x:.1f} {y:.1f} l{-rng.uniform(1.8, 3.4):.1f} {math.sin(a) * 1.1:.1f}', rng.choice(['#f4f1ea', '#ddd8cc', '#c8c2b5']), 0.7, 0.95)
    o += shape(sym([(43, 29.4), (47, 29.2), (50, 29.8)]), s.back('#b97a6c'), 0.55)
    o += ell(46.5, 36.2, 3.3, 1.9, s.ball('#b9695c'), 0.5, turn=18) + soft(s, 47, 36, 2, 1.2, '#5a241c', 0.6)
    head = sym([(48.5, 29.2), (51, 28), (54, 28.6), (56, 30)])
    o += shape(head, s.ball('#c58574'), 0.65)
    o += speckle(head, 16, ['#4a2118', '#6e3326', '#2c1610'], 0.3, 0.75, 7, 0.85)
    o += speckle(head, 8, ['#e8c3ae'], 0.3, 0.6, 9, 0.7)
    bill = [(54.5, 28.9), (58, 29.3), (65, 30.6), (73, 32), (65, 33.4), (58, 34.7), (54.5, 35.1)]
    o += shape(bill, s.back('#b7a07a'), 0.65)
    o += line('M55 31.9 Q63 32.6 72 32.1', '#5d4c30', 0.55) + soft(s, 57, 32, 4, 3, '#4a3620', 0.6)
    o += line('M57 30.4 l5 0.7 M58 33.7 l4 -0.4', '#6d5a3c', 0.3, 0.8)
    for y in (29.3, 34.7):
        o += ell(53.3, y, 0.95, 0.8, '#d9d2b8', 0.35) + ell(53.5, y, 0.45, 0.5, '#140e0a')
    return s, o


_birds = pathlib.Path('nastroje/art_ptaci.py').read_text()
exec(_birds.split('def pigeon():')[0].split("FLAP = 1.0\n", 1)[1])
exec(_birds[_birds.index('def skull_bird'):_birds.index('BIRDS = {')])
FLAP = 1.0


def parrot():
    s = Svg(); red, blue, yel = '#c62f27', '#1f58a6', '#e3b21c'
    o = wings(s, blue, '#143a6c', 27, 15, 4, sweep=5, root=36)
    for side in (-1, 1):
        o += flap(shape([(36, 32 + side * 5), (37.5, 32 + side * 14), (32, 32 + side * 19), (29, 32 + side * 9)], yel, 0.5)
                  + shape([(37, 32 + side * 4), (38.5, 32 + side * 10), (33, 32 + side * 13), (31, 32 + side * 6)], '#35813b', 0.4)
                  + ''.join(line(f'M{35 - i} {32 + side * (7 + i * 3)} l-6 {side * 1.6}', '#0f2c52', 0.45, 0.8) for i in range(4)))
    o += feather(22, 30.5, -2, 27.5, 4.4, red) + feather(22, 33.5, -2, 36.5, 4.4, blue) + feather(22, 32, -4, 32, 4.8, red)
    body = sym([(18, 32), (23, 26.5), (33, 25.5), (41, 28)])
    o += shape(body, s.ball(red), 0.9) + fur(body, 40, ['#8a1a16', '#ee6a50'], 2.4, backward, 0.45, 61)
    head = ell(46, 32, 5.6, 5.4, s.ball(red), 0.9)
    for y in (28.6, 35.4):
        head += ell(48, y, 2.4, 1.7, '#efe8da', 0.3) + ell(48.5, y, 0.75, 0.75, '#140e0a')
        head += line(f'M46.4 {y} h1 M46.8 {y + 1} h1.4', '#8a2a24', 0.3)
    head += shape([(50, 29), (55, 28.6), (59, 31), (60, 34.2), (57.4, 33.6), (55, 35), (50, 35)], s.ball('#ddd5bf'), 0.8)
    head += shape([(55.4, 29.6), (59, 31.2), (60, 34.2), (57.4, 33.4), (56, 32)], '#2b2620', 0.4)
    return s, o + head


# ---------- LEŽÍCÍ TĚLA (z boku, hlava doprava, nohy k dolnímu okraji) ----------
def ground(s, x=32, y=42, rx=34, ry=15):
    return soft(s, x, y, rx, ry, '#000000', 0.34)


def limb(s, key, pts, widths, color, mark='', w=0.7):
    part = tube(pts, widths)
    return shape(part, s.ball(color), w) + (clip(s, key, part, mark) if mark else '')


def paw(s, x, y, color, claws=True):
    out = ell(x, y, 3.0, 2.4, s.ball(color), 0.6)
    return out + (line(f'M{x + 1.6} {y - 1} l1.8 -0.2 M{x + 2} {y + .2} h1.9 M{x + 1.6} {y + 1.3} l1.8 0.3', '#241810', 0.45, 0.85) if claws else '')


def cat_dead(coat, belly, dark, mark, seed):
    """Šelma leží na boku: nohy natažené dopředu a dozadu, hlava na zemi, jazyk venku."""
    s = Svg()
    o = ground(s)
    far = shade(coat, -0.4)
    sole = shade(coat, -0.55)
    # spodní (vzdálenější) pár nohou
    o += limb(s, 'fl1', [(38, 40), (45, 46), (52, 46), (58, 44.6)], [8, 4.6, 3.5, 3.2], far) + paw(s, 59.4, 44.4, far, False)
    o += limb(s, 'fl2', [(22, 40), (15, 45), (9, 45.4), (5, 44.4)], [9, 4.8, 3.5, 3.2], far) + paw(s, 4.4, 44.2, far, False)
    tail = [(13, 34), (7, 32.5), (3, 35), (1.5, 39), (2.5, 43)]
    rings = ''.join(line(f'M{x} {y} l5 2.4', dark, 1.7) for x, y in ((4, 31), (0, 34), (-1, 38.6))) if mark == 'stripes' else ''
    o += limb(s, 'tl', tail, [4.6, 3.6, 3.2, 3.0, 2.6], coat, rings)
    if mark:
        o += shape(tube([(1.8, 41), (3, 44.4)], [3.2, 2.0]), dark, 0.4)
    body = [(11.5, 30), (15, 23.5), (22, 21.5), (30, 23), (37, 20.5), (44, 22.5), (48, 28), (47.5, 35), (43, 39.5), (35, 39), (27, 36.5), (19, 39), (13.5, 36.5)]
    o += '<g transform="translate(0 6)">'
    o += shape(body, s.ball(coat), 0.9)
    inner = shape([(14, 36), (22, 34), (30, 33.5), (38, 35.5), (46, 34), (44, 40), (34, 40), (26, 37.5), (18, 40)], belly, 0, o=0.92)
    rng = random.Random(seed)
    if mark == 'stripes':
        for i, x in enumerate((15.5, 19.5, 24, 28.5, 33, 37.5, 42)):
            inner += stripe(x + 1.5, 19, x - rng.uniform(0, 2), rng.uniform(30, 35), rng.uniform(1.7, 2.7), dark, rng.uniform(0.8, 2.0))
            if i % 2:
                inner += stripe(x + 2, 41, x + 1, 35.5, 1.5, dark, 0.8)
    elif mark == 'spots':
        for _ in range(26):
            inner += ell(rng.uniform(15, 45), rng.uniform(23, 35), rng.uniform(1.0, 1.9), rng.uniform(0.9, 1.5), dark, o=0.85)
    inner += soft(s, 38, 27, 8, 6, '#fff0d0', 0.45) + soft(s, 18, 28, 6, 5, '#fff0d0', 0.35) + soft(s, 30, 40, 18, 5, '#2a1406', 0.5)
    o += clip(s, 'bd', body, inner) + fur(body, 130, [shade(coat, -0.45), shade(coat, 0.2), coat], 2.2, lambda x, y: math.pi + 0.25, 0.35, seed, 0.75)
    o += line('M17 24 Q24 31 18 37 M40 23 Q35 30 41 37', shade(coat, -0.45), 0.6, 0.5)
    o += '</g>'
    # horní nohy leží uvolněně přes břicho
    near = stripe(23, 43, 16, 42, 1.5, dark) + stripe(19, 49, 13, 46, 1.4, dark) if mark == 'stripes' else ''
    o += limb(s, 'nl1', [(17, 39), (20, 48), (14, 51), (7, 51.6)], [11, 6, 4.0, 3.4], coat, near) + paw(s, 6, 51.8, shade(coat, 0.06), False)
    near = stripe(47, 44, 44, 39, 1.5, dark) + stripe(53, 51, 52, 47, 1.3, dark) if mark == 'stripes' else ''
    o += limb(s, 'nl2', [(39, 40), (43, 49), (50, 52), (57, 52.6)], [9.6, 5.6, 4.1, 3.5], coat, near) + paw(s, 58.4, 52.8, shade(coat, 0.06), False)
    # polštářky na tlapách
    for x, y in ((5.8, 51.9), (58.6, 52.9)):
        o += ell(x, y, 1.5, 1.2, sole, 0.3) + ''.join(ell(x + dx, y + dy, 0.55, 0.55, sole, 0) for dx, dy in ((-1.6, -1.2), (0, -1.9), (1.6, -1.2)))
    # hlava leží bradou k zemi
    o += '<g transform="translate(0 6)">'
    neck = [(41, 23.5), (48, 26), (52, 33), (49, 39), (42, 36)]
    o += shape(neck, s.ball(coat), 0.7) + fur(neck, 30, [shade(coat, -0.45), shade(coat, 0.2)], 2.0, lambda x, y: math.pi + 0.5, 0.35, seed + 1)
    o += shape([(48.5, 29.5), (47, 24.5), (50.5, 23.6), (53.5, 29)], s.ball(shade(coat, -0.15)), 0.6) + shape([(49.4, 28.6), (48.6, 25.6), (50.4, 25.2), (52, 28.4)], '#4a241c', 0)
    head = [(47, 33.5), (49.5, 29), (54.5, 28.6), (58, 33), (61.5, 37), (63.5, 40.5), (62, 43.5), (57, 44.6), (51, 43), (47.5, 39)]
    o += shape(head, s.ball(coat), 0.75)
    face = soft(s, 60, 42, 5, 3, belly, 1.0) + soft(s, 52, 42, 5, 3, belly, 0.9) + soft(s, 54.5, 33.5, 2.4, 1.6, belly, 0.8)
    if mark == 'stripes':
        face += ''.join(stripe(x0, y0, x1, y1, 1.0, dark, 0.3) for x0, y0, x1, y1 in ((48, 31, 52.5, 33), (47.5, 36, 52, 37), (54, 29, 56, 32.6), (50, 43, 53, 40)))
    o += clip(s, 'hd', head, face) + fur(head, 24, [shade(coat, -0.4), shade(coat, 0.2)], 1.5, lambda x, y: math.pi + 0.6, 0.3, seed + 2)
    o += line('M52.6 36 q2.2 1.4 4.2 0.4', '#1a0f08', 0.8) + line('M52.2 34.6 q2 -0.8 4.4 0.2', shade(coat, -0.4), 0.6)
    o += shape([(61, 39), (63.6, 40.2), (63, 42.4), (61, 41.4)], '#7a3e38' if mark == 'stripes' else '#241610', 0.4)
    # vypadlý jazyk
    o += shape([(56.6, 43.2), (59.6, 43.4), (61.2, 46.4), (60.4, 48.4), (58.6, 48.2), (57.6, 45.8)], '#c9586a', 0.45) + line('M58 43.8 L59.6 46.8', '#8f2f42', 0.4)
    o += line('M62 43 Q58 43.8 54.5 42.6', '#2a1710', 0.55)
    o += '</g>'
    return s, o


def tiger_dead():
    return cat_dead(TIGER, TIGER_WHITE, TIGER_DARK, 'stripes', 19)


def dingo_dead():
    return cat_dead('#c4863f', '#f2e2c0', '#8a5826', '', 23)


def hyena_dead():
    return cat_dead('#ab936a', '#d8c59c', '#46342a', 'spots', 29)


def hoof(x, y, a=0.0):
    return poly([(x - 2.0, y - 1.6), (x + 2.2, y - 1.0), (x + 2.6, y + 1.6), (x - 1.8, y + 1.8)], '#3a2512', 0.45)


def giraffe_dead():
    s = Svg(); c = '#d9b272'
    o = ground(s, 30, 40, 34, 16)
    far = shade(c, -0.4)
    o += limb(s, 'g1', [(30, 30), (44, 39), (55, 38)], [6, 2.8, 2.2], far) + hoof(56, 38)
    o += limb(s, 'g2', [(15, 30), (23, 41), (16, 52)], [7, 3.0, 2.2], far) + hoof(16, 53)
    o += limb(s, 'gt', [(9, 27), (4, 32), (3, 41)], [2.6, 1.6, 1.4], c) + shape(tube([(3, 40), (3.6, 46)], [2.8, 0.8]), '#2c1c0e', 0.35)
    body = [(8, 27), (13, 21), (22, 20), (30, 17), (36, 20), (38, 27), (35, 34), (27, 36), (19, 33), (12, 34)]
    neck = [(29, 19), (38, 19.5), (48, 29), (56, 40), (53, 44), (45, 37), (37, 31), (32, 30)]
    o += shape(neck, s.ball(c), 0.75) + clip(s, 'gn', neck, patches(13, (26, 16, 60, 46)) + soft(s, 42, 36, 16, 6, '#3b230e', 0.55))
    o += shape(body, s.ball(c), 0.8) + clip(s, 'gb', body, patches(11, (6, 15, 42, 38)) + soft(s, 24, 37, 18, 6, '#3b230e', 0.65) + soft(s, 29, 23, 7, 5, '#fff2d0', 0.45))
    o += bristles([(31, 17.4), (39, 19.8), (48, 29), (54, 38)], -1, 1.8, '#4f3016', -0.6)
    o += limb(s, 'g3', [(13, 30), (15, 43), (7, 50), (9, 57)], [8, 3.8, 2.6, 2.2], c, patches(5, (4, 28, 20, 44))) + hoof(9.6, 57.8)
    o += limb(s, 'g4', [(30, 31), (38, 42), (47, 49), (57, 52)], [6.6, 3.6, 2.8, 2.2], c, patches(7, (28, 28, 46, 46))) + hoof(58, 52.4)
    o += shape([(52.6, 40), (50, 34), (53.4, 34.6), (55.8, 39.6)], s.ball('#cfa463'), 0.5) + line('M55 40.6 l-0.4 -6', '#6b4420', 1.3) + ell(54.6, 34.4, 1.0, 1.0, '#24160a', 0.3)
    head = [(52, 41.5), (56, 39.6), (60, 43), (63.6, 48), (65.6, 52.4), (63, 54), (59, 52), (54, 47)]
    o += shape(head, s.ball('#d4a862'), 0.7) + clip(s, 'gh', head, soft(s, 64, 52, 4, 3, '#6e5038', 0.9) + soft(s, 55, 43, 4, 3, '#8a5328', 0.8))
    o += line('M55.6 44.6 q1.8 1.4 3.6 0.6', '#1a0f08', 0.8) + ell(63.4, 52, 0.7, 0.5, '#2a1a0e')
    return s, o


def elephant_dead():
    s = Svg(); c, d = '#85807b', '#45403c'
    o = ground(s, 30, 42, 36, 20)
    far = '#4e4945'
    for i, pts in enumerate(([(36, 36), (44, 46), (52, 50)], [(17, 36), (23, 47), (21, 56)])):
        o += limb(s, f'e{i}', pts, [11, 8.6, 8], far)
    o += line('M7 27 Q1.5 32 2.5 42', O, 2.0) + line('M7 27 Q1.5 32 2.5 42', c, 1.1) + shape(tube([(2.4, 41), (3, 46)], [2.2, 0.6]), '#2a2420', 0.35)
    body = [(5.5, 30), (9, 19), (18, 13), (29, 11), (39, 14), (46, 23), (45, 36), (38, 43), (28, 41), (19, 44), (9, 40)]
    o += shape(body, s.ball(c), 0.9)
    o += clip(s, 'eb', body, soft(s, 26, 20, 15, 9, '#e0d9d0', 0.4) + soft(s, 26, 44, 24, 9, '#1c1815', 0.65) + speckle(body, 50, ['#57514c', '#a49d94', '#8b7a64'], 0.6, 1.8, 3, 0.35)
              + wrinkles(body, 130, d, 3.2, lambda x, y: math.pi * 0.62, 0.32, 4, 0.65) + line('M16 15 Q9 28 16 42 M37 14 Q31 28 39 42', d, 0.7, 0.55))
    for i, pts in enumerate(([(14, 36), (12, 48), (6, 55)], [(34, 36), (37, 48), (45, 56)])):
        o += limb(s, f'n{i}', pts, [12, 9.4, 8.6], '#7a7570', wrinkles(tube(pts, [12, 9.4, 8.6]), 26, d, 2.6, lambda x, y: 0.4, 0.3, 40 + i, 0.7))
        o += ''.join(line(f'M{pts[-1][0] + k * 2.6 - 1} {pts[-1][1] + 3.4} q1 1.2 2 0', '#2a2420', 0.7) for k in (-1, 0, 1))
    face = [(40, 22), (47, 19), (55, 24), (59, 34), (56, 42), (48, 43), (42, 36)]
    o += shape(face, s.ball('#8b8681'), 0.8) + clip(s, 'ef', face, wrinkles(face, 40, d, 2.4, lambda x, y: math.pi * 0.7, 0.3, 12, 0.65))
    trunk = [(54, 36), (59, 44), (58, 51), (52, 55.5), (45, 55)]
    o += shape(tube(trunk, [9, 6.4, 5, 3.8, 2.6]), s.ball('#7f7a75'), 0.75)
    o += line('M55.4 41 l6 -2 M56.4 46 l5.6 0 M55 50 l4.4 2.6 M51 52.4 l1.8 4 M47.4 53 l0.4 3.6', d, 0.5, 0.8)
    o += shape(tube([(52, 40), (58, 46), (62.5, 45), (63.6, 39)], [3.0, 2.4, 1.6, 0.5]), s.ball('#e8dcc0'), 0.5)
    ear = [(45, 24), (38, 18), (30, 20), (26, 27), (29, 35), (35, 40), (41, 38), (45, 32)]
    o += soft(s, 33, 33, 13, 12, '#000000', 0.4) + shape(ear, s.ball('#8a8580'), 0.75)
    o += clip(s, 'ee', ear, soft(s, 39, 27, 8, 8, '#2a2522', 0.45) + wrinkles(ear, 36, d, 2.8, lambda x, y: math.atan2(y - 27, x - 46), 0.3, 8, 0.7))
    o += line('M26 28 Q27 35 33 39', '#b9b1a8', 0.7, 0.8)
    o += soft(s, 50.5, 30, 2.8, 2.0, '#1a1512', 0.8) + line('M48.8 30 q1.7 1.3 3.6 0.2', '#120c08', 0.8)
    return s, o


def rhino_dead():
    s = Svg(); c, d = '#605a55', '#2a2624'
    o = ground(s, 32, 42, 38, 21)
    for i, pts in enumerate(([(36, 36), (45, 45), (53, 46)], [(17, 36), (24, 47), (22, 55)])):
        o += limb(s, f'r{i}', pts, [12, 9, 8], '#3c3734')
    o += line('M7 28 Q1 30 2 38', O, 2.4) + line('M7 28 Q1 30 2 38', c, 1.3) + shape(tube([(2, 37), (2.6, 42)], [3.0, 0.8]), '#1d1816', 0.35)
    body = [(5, 30), (9, 20), (17, 16), (24, 19), (32, 11), (40, 12), (47, 21), (48, 34), (42, 43), (30, 41), (19, 44), (9, 39)]
    o += shape(body, s.ball(c), 1.0)
    o += clip(s, 'rb', body, soft(s, 36, 20, 11, 9, '#efe6da', 0.42) + soft(s, 14, 24, 8, 7, '#efe6da', 0.32) + soft(s, 28, 44, 26, 9, '#000000', 0.65)
              + speckle(body, 70, ['#3a3431', '#8f857a', '#6e5540'], 0.5, 1.7, 31, 0.45) + wrinkles(body, 110, d, 2.6, lambda x, y: math.pi * 0.6, 0.32, 32, 0.65))
    for path in ('M22 18 Q16 30 22 43', 'M32 12 Q25 26 33 42', 'M44 17 Q37 30 45 41'):
        o += line(path, '#171311', 1.3, 0.85) + f'<g transform="translate(1.1 0)">{line(path, "#b9b2a8", 0.55, 0.6)}</g>'
    for path in ('M34 17 l8 7 M37 16.5 l7 6', 'M12 30 l7 6'):
        o += line(path, '#d9a89a', 0.75, 0.95)
    for i, pts in enumerate(([(15, 36), (13, 47), (6, 54)], [(36, 36), (39, 48), (47, 55)])):
        o += limb(s, f'm{i}', pts, [13, 9.6, 8.8], '#57514d', wrinkles(tube(pts, [13, 9.6, 8.8]), 22, d, 2.4, lambda x, y: 0.4, 0.3, 50 + i, 0.7))
        o += ''.join(line(f'M{pts[-1][0] + k * 2.7 - 1} {pts[-1][1] + 3.6} q1 1.2 2 0', '#171311', 0.8) for k in (-1, 0, 1))
    face = [(42, 24), (50, 27), (56, 36), (63, 42), (68, 49), (64, 54), (56, 52), (47, 47), (42, 38)]
    o += shape(face, s.ball('#645d57'), 0.95)
    o += clip(s, 'rf', face, soft(s, 52, 48, 12, 6, '#000000', 0.55) + soft(s, 52, 33, 8, 5, '#efe6da', 0.35) + wrinkles(face, 40, d, 2.2, lambda x, y: math.pi * 0.75, 0.3, 33, 0.7))
    o += shape([(45, 29), (41.6, 21), (44, 18.6), (48.6, 27)], s.ball('#57514d'), 0.7) + shape([(45.4, 27), (43.6, 22.4), (44.8, 21.4), (47.2, 26)], '#2d2421', 0)
    o += line('M50.4 38 q2 1.6 4.2 0.6', '#120c08', 0.9) + line('M49.6 35.6 L56 38', '#15110f', 1.4)
    o += ell(65, 50, 1.2, 0.9, '#120d0b', 0.3) + line('M63 53 Q56 52.6 50 48', '#171311', 0.7)
    o += shape([(57, 39.6), (60.6, 36), (64.6, 33), (62.6, 40.6), (61, 43.4)], s.ball('#a5977c'), 0.7)
    o += shape([(62.6, 45), (68, 41), (71.6, 34), (70.4, 45.6), (66.4, 50)], s.ball('#cabb9a'), 0.85) + soft(s, 65, 46.5, 4, 3.6, '#2c2216', 0.8)
    o += line('M67 43 q2.4 0.4 2.4 2.6 M69 40.6 q1.6 0.4 1.4 2', '#5d5038', 0.45, 0.85)
    return s, o


def bird_dead(make, eyes):
    """Sražený pták: rozhozená křídla, ztmavlý, zavřené oči."""
    s, o = make()
    lids = ''.join(ell(x, y, 1.3, 1.1, '#3a2018') + line(f'M{x - 1.1} {y} q1.1 0.9 2.2 0', '#0d0806', 0.55) for x, y in eyes)
    return s, soft(s, 30, 38, 30, 22, '#000000', 0.3) + f'<g opacity="0.92">{o}</g>' + lids


# ---------- LEBKY ----------
def giraffe_skull():
    s = Svg()
    o = ell(33, 36, 24, 9, '#000', 0, 0.18)
    head = sym([(13, 32), (16, 26.5), (25, 25), (31, 28), (45, 29.2), (57, 29.8), (61, 32)])
    o += shape(head, s.ball('#e7ddc5'), 1.1) + line('M15 32 L28 32 M32 32 L56 32', '#9c8d6c', 0.7)
    for side in SIDES:
        o += shape(side(tube([(24, 26), (19, 21), (15, 19)], [3.0, 2.2, 1.8])), s.ball('#d9cba6'), 0.7)
        o += ell(*side([(29, 28)])[0], 2.6, 1.8, '#2b1d12', 0.6)
    return s, o


def rhino_skull():
    s, o = hippo_skull()
    horn = [(52, 30), (58, 30), (70, 32), (58, 34), (52, 34)]
    return s, o + shape(horn, s.back('#cabb9a'), 0.8) + shape([(44, 30.4), (47, 30.6), (52, 32), (47, 33.4), (44, 33.6)], s.back('#a5977c'), 0.7)


# Jméno: (chůze, ležící tělo, lebka, velikost obrázku)
# ---------- HŘÍČKY: krokodýl z napajedla a suchý keř hnaný větrem ----------
CROC, CROC_DARK, CROC_PALE = '#5c7a35', '#33481c', '#cfc98a'
HINGE = (14, 37)


def croc_upper():
    """Horní čelist z boku: oko na hrbolu, hřeben, nozdra, zuby dolů."""
    s = Svg()
    o = ''
    for x in (21, 25.5, 30, 34.5, 39, 43.5, 48, 52.5, 57):
        o += poly([(x - 1.7, 36.4), (x, 41.6 if int(x) % 2 else 40.2), (x + 1.7, 36.4)], '#fbf6e8', 0.45)
    head = [(5, 36), (6, 28), (11, 23), (16, 19.5), (22, 20), (26, 25.5), (33, 28.5), (43, 30.5), (50, 29.8), (54, 26.6),
            (59, 27.2), (62, 31.5), (61, 35.5), (54, 37), (40, 37.4), (26, 37.6), (14, 38.6)]
    o += shape(head, s.ball(CROC), 0.9)
    inner = soft(s, 34, 37, 30, 4.5, '#1c2a0c', 0.65) + soft(s, 24, 26, 14, 5, '#d8e39a', 0.45)
    inner += speckle(head, 46, [CROC_DARK, '#7f9a4a'], 0.6, 1.7, 7, 0.75)
    o += clip(s, 'kh', head, inner)
    for x, y in ((8, 27), (11.5, 23.5), (27.5, 27), (32, 28.6), (36.5, 29.6), (41, 30.4)):
        o += poly([(x - 2.2, y + 0.6), (x + 0.2, y - 3.0), (x + 2.4, y + 0.8)], CROC_DARK, 0.5)
    o += ell(18.5, 24.4, 5.4, 4.8, s.ball('#76913f'), 0.8) + ell(19.4, 24.2, 3.4, 3.2, '#f0c030', 0.6)
    o += ell(20.2, 24.2, 0.9, 2.7, O) + ell(18.4, 22.9, 0.8, 0.8, '#fff6c8', 0)
    o += line('M13 20.4 Q19 16.4 25.6 22.4', CROC_DARK, 2.2)
    o += ell(57.6, 28.8, 1.8, 1.2, O, 0, turn=-25)
    o += line('M16 37 Q34 34.6 60 35', CROC_DARK, 0.8, 0.85)
    return s, o


def croc_lower():
    """Spodní čelist s krkem, který mizí ve vodě, zuby nahoru."""
    s = Svg()
    o = ''
    for x in (23, 27.5, 32, 36.5, 41, 45.5, 50, 54.5):
        o += poly([(x - 1.6, 39.4), (x, 34.4 if int(x) % 2 else 36.0), (x + 1.6, 39.4)], '#f4eed8', 0.45)
    jaw = [(6, 34), (14, 36), (22, 39.2), (42, 39.0), (57, 38.2), (60.5, 40), (58, 43.6), (46, 45.6), (32, 47), (24, 50.5),
           (20, 58), (16, 64), (2, 64), (1, 52), (2, 42)]
    o += shape(jaw, s.ball(CROC), 0.9)
    inner = shape([(14, 46), (30, 43.4), (48, 43), (60, 41.4), (56, 46), (34, 48), (24, 52), (18, 64), (10, 64)], CROC_PALE, 0, o=0.95)
    inner += ''.join(line(f'M{x} {y} q1.4 2.4 0.4 4.8', '#8d8a52', 0.55, 0.8) for x, y in ((18, 50), (24, 45.4), (30, 43.8), (36, 43.4), (42, 43), (48, 42.6)))
    inner += speckle(jaw, 34, [CROC_DARK, '#7f9a4a'], 0.6, 1.5, 11, 0.6) + soft(s, 8, 58, 14, 10, '#1c2a0c', 0.6)
    o += clip(s, 'kc', jaw, inner)
    return s, o


def tumble(seed):
    """Suchý keř sbalený do koule: spletené větvičky ve třech odstínech."""
    rng = random.Random(seed)
    s = Svg()
    o = soft(s, 32, 32, 25, 25, '#c9a25e', 0.5)
    for color, width, count, far in (('#4a2f14', 2.3, 34, 29.0), ('#8a6230', 1.5, 46, 27.0), ('#c99a55', 1.0, 40, 24.0), ('#ead19a', 0.7, 24, 19.0)):
        for _ in range(count):
            a = rng.uniform(0, math.tau)
            # Část větviček jde napříč středem, ať je to koule, a ne hnízdo.
            b = a + rng.uniform(1.0, 3.1) * rng.choice((-1, 1))
            r0, r1, rm = rng.uniform(far * 0.35, far), rng.uniform(far * 0.35, far), rng.uniform(far * 0.0, far * 1.15)
            x0, y0 = 32 + math.cos(a) * r0, 32 + math.sin(a) * r0
            x1, y1 = 32 + math.cos(b) * r1, 32 + math.sin(b) * r1
            mx, my = 32 + math.cos((a + b) / 2) * rm, 32 + math.sin((a + b) / 2) * rm
            o += line(f'M{x0:.1f} {y0:.1f} Q{mx:.1f} {my:.1f} {x1:.1f} {y1:.1f}', color, width)
            if rng.random() < 0.35:
                tx, ty = x1 + math.cos(b + 0.8) * 4.5, y1 + math.sin(b + 0.8) * 4.5
                o += line(f'M{x1:.1f} {y1:.1f} L{tx:.1f} {ty:.1f}', color, width * 0.7)
    return s, o


ANIMALS = {
    'dingo': (dingo_top, dingo_dead, wolf_skull, 256),
    'hyena': (hyena_top, hyena_dead, wolf_skull, 256),
    'zirafa': (giraffe_top, giraffe_dead, giraffe_skull, 320),
    'slon': (elephant_top, elephant_dead, mammoth_skull, 384),
    'nosorozec': (rhino_top, rhino_dead, rhino_skull, 384),
    'tygr': (tiger_top, tiger_dead, None, 320),
}


def put(name, made, px):
    s, body = made
    pathlib.Path(f'kresby/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 64 64">'
        f'<defs>{"".join(s.defs.values())}</defs><g transform="translate(32 32) scale(0.93) translate(-32 -32)">{body}</g></svg>')


if __name__ == '__main__':
    for name, (top, dead, skull, px) in ANIMALS.items():
        put(name, top(None), px)
        for i in range(10):
            put(f'{name}_{i}', top(i / 10), px)
        put(name + '_dead', dead(), px)
        if skull:
            put(name + '_skull', skull(), 192)
    put('krok_hlava', croc_upper(), 300)
    put('krok_celist', croc_lower(), 300)
    put('chmyri', tumble(4), 192)
    put('chmyri_b', tumble(9), 192)
    for i in range(5):
        put(f'nosorozec_zuri{i}', rhino_top(None if i == 4 else i / 4, 1.0), 384)
    for name, make, eyes, lifts, px in (('papousek', parrot, ((48, 28.6), (48, 35.4)), (1.0, 0.86, 0.66, 0.86), 128),
                                         ('marabu', None, ((53.3, 29.3), (53.3, 34.7)), (0.0, 0.5, 1.0, 0.5), 320)):
        for i, k in enumerate(lifts):
            if make:
                FLAP = k
                write_bird(f'{name}_{i}', make(), px)
            else:
                write_bird(f'{name}_{i}', marabou(k), px)
        FLAP = 1.0
        rest = make if make else marabou
        write_bird(name, rest(), px)
        write_bird(name + '_dead', bird_dead(rest, eyes), px)
        write_bird(name + '_skull', skull_bird(), 128)
