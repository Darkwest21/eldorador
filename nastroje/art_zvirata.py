"""Zvířata na bojišti: běh, ležící tělo a lebka. Spouštět z kořene projektu:
python3 nastroje/art_zvirata.py
Pohled shora, hlava doprava; ležící zvíře je z boku (nohy k dolnímu okraji)."""
import math
import pathlib
import random

O = '#241a12'
IVORY = '#efe6cf'


def shade(c, k):
    r, g, b = (int(c[i:i + 2], 16) for i in (1, 3, 5))
    t = 255 if k > 0 else 0
    return '#%02x%02x%02x' % tuple(round(v + (t - v) * abs(k)) for v in (r, g, b))


class Svg:
    def __init__(self):
        self.defs = {}

    def back(self, c):
        """Oblý hřbet shora: světlý pás uprostřed, tmavé boky."""
        key = 'v' + c[1:]
        self.defs[key] = (f'<linearGradient id="{key}" x1="0" y1="0" x2="0" y2="1">'
                          f'<stop offset="0" stop-color="{shade(c, -0.42)}"/><stop offset="0.28" stop-color="{c}"/>'
                          f'<stop offset="0.45" stop-color="{shade(c, 0.2)}"/><stop offset="0.72" stop-color="{c}"/>'
                          f'<stop offset="1" stop-color="{shade(c, -0.48)}"/></linearGradient>')
        return f'url(#{key})'

    def ball(self, c):
        key = 'b' + c[1:]
        self.defs[key] = (f'<radialGradient id="{key}" cx="0.4" cy="0.35" r="0.72">'
                          f'<stop offset="0" stop-color="{shade(c, 0.22)}"/><stop offset="0.55" stop-color="{c}"/>'
                          f'<stop offset="1" stop-color="{shade(c, -0.36)}"/></radialGradient>')
        return f'url(#{key})'


# ---------- tvary ----------
def spline(pts, closed=True):
    """Hladká křivka přes body (Catmull-Rom -> Bezier). Vrací úseky (p1, c1, c2, p2)."""
    n = len(pts)
    out = []
    for i in range(n if closed else n - 1):
        p0 = pts[(i - 1) % n] if closed or i > 0 else pts[0]
        p1, p2 = pts[i], pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if closed or i + 2 < n else pts[-1]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        out.append((p1, c1, c2, p2))
    return out


def d_of(pts, closed=True):
    seg = spline(pts, closed)
    d = f'M{seg[0][0][0]:.2f} {seg[0][0][1]:.2f}'
    for _, c1, c2, p in seg:
        d += f' C{c1[0]:.2f} {c1[1]:.2f} {c2[0]:.2f} {c2[1]:.2f} {p[0]:.2f} {p[1]:.2f}'
    return d + (' Z' if closed else '')


def shape(pts, fill, w=0.9, stroke=O, o=1.0, closed=True):
    st = f'stroke="{stroke}" stroke-width="{w}"' if w else 'stroke="none"'
    return f'<path d="{d_of(pts, closed)}" fill="{fill}" opacity="{o}" {st} stroke-linejoin="round" stroke-linecap="round"/>'


def poly(pts, fill, w=0.8, stroke=O, o=1.0):
    d = 'M' + ' L'.join(f'{x:.2f} {y:.2f}' for x, y in pts) + ' Z'
    st = f'stroke="{stroke}" stroke-width="{w}"' if w else 'stroke="none"'
    return f'<path d="{d}" fill="{fill}" opacity="{o}" {st} stroke-linejoin="round"/>'


def line(d, color=O, w=0.8, o=1.0):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" opacity="{o}" stroke-linecap="round" stroke-linejoin="round"/>'


def ell(x, y, rx, ry, fill, w=0.0, o=1.0, turn=0):
    st = f'stroke="{O}" stroke-width="{w}"' if w else 'stroke="none"'
    rot = f' transform="rotate({turn} {x:.2f} {y:.2f})"' if turn else ''
    return f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{rx}" ry="{ry}" fill="{fill}" opacity="{o}" {st}{rot}/>'


def sym(upper):
    """Horní polovina zezadu dopředu -> celý obrys zrcadlený podle osy y = 32."""
    return upper + [(x, 64 - y) for x, y in reversed(upper) if abs(y - 32) > 0.01]


def flip(pts):
    return [(x, 64 - y) for x, y in pts]


def tube(pts, widths):
    """Zužující se tvar podél osy (noha, ocas, chobot, kel)."""
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        ax, ay = pts[max(i - 1, 0)]
        bx, by = pts[min(i + 1, len(pts) - 1)]
        n = math.hypot(bx - ax, by - ay) or 1
        nx, ny = -(by - ay) / n * widths[i] / 2, (bx - ax) / n * widths[i] / 2
        left.append((x + nx, y + ny))
        right.append((x - nx, y - ny))
    (x0, y0), (x1, y1) = pts[-2], pts[-1]
    n = math.hypot(x1 - x0, y1 - y0) or 1
    tip = (x1 + (x1 - x0) / n * widths[-1] / 2, y1 + (y1 - y0) / n * widths[-1] / 2)
    return left + [tip] + right[::-1]


def inside(poly_pts, x, y):
    hit = False
    j = len(poly_pts) - 1
    for i in range(len(poly_pts)):
        (xi, yi), (xj, yj) = poly_pts[i], poly_pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def fur(pts, n, colors, length, angle, w=0.55, seed=1, o=0.8):
    """Chlupy: krátké tahy uvnitř obrysu. angle(x, y) = směr v radiánech."""
    dense = []
    for p1, c1, c2, p2 in spline(pts):
        for k in range(6):
            t = k / 6
            dense.append(tuple((1 - t) ** 3 * p1[i] + 3 * (1 - t) ** 2 * t * c1[i] + 3 * (1 - t) * t * t * c2[i] + t ** 3 * p2[i] for i in (0, 1)))
    xs, ys = [p[0] for p in dense], [p[1] for p in dense]
    rng = random.Random(seed)
    paths = [[] for _ in colors]
    done = 0
    while done < n:
        x, y = rng.uniform(min(xs), max(xs)), rng.uniform(min(ys), max(ys))
        a = angle(x, y) + rng.uniform(-0.25, 0.25)
        ex, ey = x + math.cos(a) * length, y + math.sin(a) * length
        if not (inside(dense, x, y) and inside(dense, ex, ey)):
            continue
        paths[done % len(colors)].append(f'M{x:.1f} {y:.1f} L{ex:.1f} {ey:.1f}')
        done += 1
    return ''.join(line(' '.join(p), c, w, o) for p, c in zip(paths, colors))


def backward(x, y):
    return math.pi + (y - 32) * 0.035


def claws(x, y, n=3, size=1.0):
    return ''.join(poly([(x, y + (i - (n - 1) / 2) * 1.8 * size - 0.6 * size), (x + 2.4 * size, y + (i - (n - 1) / 2) * 1.8 * size),
                         (x, y + (i - (n - 1) / 2) * 1.8 * size + 0.6 * size)], '#d9cdb4', 0.35) for i in range(n))


def bristles(pts, side, length, color, lean=-0.55):
    """Tuhé štětiny podél čáry; side = na kterou stranu trčí."""
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(int(math.hypot(x1 - x0, y1 - y0) / 1.1), 1)
        for i in range(n):
            x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            k = length * (0.75 + 0.25 * ((i * 7) % 4) / 3)
            out.append(f'M{x:.1f} {y:.1f} l{k * lean:.1f} {k * side:.1f}')
    return line(' '.join(out), color, 0.7)


def closed_eye(x, y, size=1.0):
    return line(f'M{x - 1.6 * size} {y} q{1.6 * size} {1.4 * size} {3.2 * size} 0', O, 0.8 * size)


def move(p, shift, k):
    return 0.0 if p is None else math.sin((p + shift) * math.tau) * k


def write(name, s, body, px=256):
    pathlib.Path(f'kresby/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 64 64">'
        f'<defs>{"".join(s.defs.values())}</defs><g transform="translate(32 32) scale(0.93) translate(-32 -32)">{body}</g></svg>')


# ---------- VLK ----------
WOLF, WOLF_DARK, WOLF_LIGHT = '#8b8a86', '#585755', '#cfcabd'


def wolf_top(p):
    s = Svg()
    out = ''
    sway = move(p, 0.25, 4.0)
    for hip, paw_x, y, shift in (((40, 27), 46, 20.5, 0.0), ((40, 37), 46, 43.5, 0.09), ((20, 27), 17, 20.5, 0.55), ((20, 37), 17, 43.5, 0.64)):
        px = paw_x + move(p, shift, 7.0)
        out += shape(tube([hip, ((hip[0] + px) / 2 + 1, (hip[1] + y) / 2), (px, y)], [6.5, 3.8, 3.0]), s.ball(shade(WOLF, -0.12)), 0.8)
        out += ell(px + 1, y, 3.4, 2.5, s.ball(WOLF_DARK), 0.7) + line(f'M{px + 2.6} {y - 1} h1.6 M{px + 2.8} {y + .6} h1.6', O, 0.45)
    tail = [(17, 32), (10, 32 + sway * 0.5), (3, 32 + sway)]
    out += shape(tube(tail, [3.6, 7.6, 2.2]), s.back(WOLF), 0.8)
    out += shape(tube([(6, 32 + sway * 0.75), (2.4, 32 + sway * 1.05)], [4.6, 1.8]), WOLF_DARK, 0)
    out += fur(tube(tail, [3.6, 7.6, 2.2]), 26, [WOLF_DARK, WOLF_LIGHT], 2.2, lambda x, y: math.pi, 0.5, 4)
    body = sym([(13, 32), (15, 27.5), (20, 24.8), (27, 26), (33, 24.6), (39, 22.8), (44, 25.2), (47, 29)])
    out += shape(body, s.back(WOLF), 1.0)
    out += shape(sym([(14, 32), (22, 29), (30, 28.8), (38, 28), (45, 30.5)]), WOLF_DARK, 0, o=0.75)
    out += fur(body, 100, [shade(WOLF, -0.45), WOLF_DARK, '#aeaaa0'], 2.3, backward, 0.5, 2)
    bob = move(p, 0.1, 1.2)
    head = ''
    for side in (lambda q: q, flip):
        head += poly(side([(44.5, 28), (41.5, 20), (50, 24.8)]), s.ball(WOLF), 0.8) + poly(side([(44.6, 25.8), (43, 22), (47.6, 24.6)]), '#5a403a', 0)
    face = sym([(43.5, 30), (46, 26.2), (50.5, 25.4), (54, 28.2), (59, 29.6), (62.6, 30.8)])
    head += shape(face, s.ball(WOLF), 0.95)
    head += shape(sym([(50.5, 30.4), (55, 29.4), (60, 30.4), (62.4, 31.3)]), WOLF_LIGHT, 0)
    head += fur(face, 36, [WOLF_DARK, WOLF_LIGHT], 1.6, backward, 0.45, 5)
    head += line('M45.5 32 L57 32', WOLF_DARK, 1.6, 0.8)
    for y in (28.4, 35.6):
        head += ell(52.4, y, 1.5, 1.05, '#e8b33a', 0.5) + ell(52.8, y, 0.55, 0.8, O)
        head += line(f'M50.4 {y + (-1.7 if y < 32 else 1.7)} l4 {0.7 if y < 32 else -0.7}', WOLF_DARK, 0.9)
    head += ell(62.2, 32, 1.7, 2.0, '#1a130d', 0.5) + ell(62.5, 31.3, 0.5, 0.4, '#8a8078')
    return s, out + f'<g transform="translate({bob:.2f} 0)">{head}</g>'


def wolf_dead():
    s = Svg()
    out = ell(31, 37, 29, 14, '#000', 0, 0.16)
    for pts in ([(22, 34), (15, 41), (13, 49)], [(37, 35), (44, 43), (53, 45)]):
        out += shape(tube(pts, [6, 3.6, 2.6]), shade(WOLF, -0.35), 0.8) + ell(pts[-1][0], pts[-1][1], 2.6, 2.1, WOLF_DARK, 0.7)
    tail = [(16, 28), (8, 27), (2, 31)]
    out += shape(tube(tail, [4, 7, 1.8]), s.back(WOLF), 0.8) + shape(tube([(4.6, 29), (1.8, 31.4)], [4, 1.4]), WOLF_DARK, 0)
    body = [(13, 29), (18, 22.5), (28, 22), (38, 21), (45, 26), (46, 34), (40, 38), (30, 36.5), (19, 38), (13.5, 34.5)]
    out += shape(body, s.ball(WOLF), 1.0) + shape([(16, 34), (26, 33), (38, 34), (43, 35.5), (31, 35.8), (20, 36.8)], WOLF_LIGHT, 0, o=0.8)
    out += fur(body, 80, [WOLF_DARK, '#aeaaa0'], 2.4, lambda x, y: math.pi + 0.15, 0.5, 7)
    for pts in ([(18, 33), (10, 37), (4, 42)], [(41, 33), (50, 36), (59, 36.5)]):
        out += shape(tube(pts, [7, 4, 2.8]), s.ball(WOLF), 0.8) + ell(pts[-1][0], pts[-1][1], 2.8, 2.3, WOLF_DARK, 0.7)
    head = [(41, 27), (47, 28.5), (51, 33), (57, 39), (62, 45), (60, 48), (53, 47.5), (45, 44), (40, 37)]
    out += shape(head, s.ball(WOLF), 0.95) + shape([(48, 43), (54, 43.5), (60, 46.5), (54, 46.5), (47, 45)], WOLF_LIGHT, 0)
    out += poly([(45, 31), (52, 25.5), (51, 35)], s.ball(WOLF), 0.8) + poly([(46.8, 31), (50.4, 28.4), (49.8, 33)], '#5a403a', 0)
    out += closed_eye(50.5, 38.5) + ell(61, 46, 1.6, 1.7, '#1a130d', 0.5) + line('M52 44.6 q4 1 7.5 2.4', O, 0.6)
    return s, out


# ---------- DIVOČÁK ----------
BOAR, BOAR_DARK, BOAR_LIGHT = '#5a4a40', '#2b201a', '#96806c'


def hoof(x, y):
    return ell(x + 0.6, y - 1.1, 2.4, 1.25, '#1f1813', 0.6) + ell(x + 0.6, y + 1.1, 2.4, 1.25, '#1f1813', 0.6)


def boar_top(p):
    s = Svg()
    out = ''
    sway = move(p, 0.0, 2.6)
    for hip, paw_x, y, shift in (((39, 24), 42, 16.5, 0.0), ((39, 40), 42, 47.5, 0.5), ((19, 26), 18, 20, 0.5), ((19, 38), 18, 44, 0.0)):
        px = paw_x + move(p, shift, 5.5)
        out += shape(tube([hip, (px, y)], [7, 3.6]), s.ball(shade(BOAR, -0.2)), 0.8) + hoof(px, y)
    out += line(f'M11 32 Q6 {32 + sway * .4:.1f} 4 {31 + sway:.1f}', O, 2.6) + line(f'M11 32 Q6 {32 + sway * .4:.1f} 4 {31 + sway:.1f}', BOAR, 1.3)
    out += line(f'M4 {31 + sway:.1f} l-2.4 {-1.4 + sway * .3:.1f} M4 {31 + sway:.1f} l-2.6 {.4 + sway * .3:.1f} M4 {31 + sway:.1f} l-2 {2 + sway * .3:.1f}', BOAR_DARK, 0.9)
    body = sym([(9.5, 32), (12, 27), (18, 24.5), (26, 23), (34, 17.5), (41, 18.5), (46, 23), (49, 28)])
    out += shape(body, s.back(BOAR), 1.05)
    out += fur(body, 130, [BOAR_DARK, BOAR_LIGHT, shade(BOAR, -0.35)], 2.6, backward, 0.55, 11)
    # hřívá z tuhých štětin po hřbetě
    out += shape(sym([(13, 32), (22, 30.2), (36, 29.2), (47, 31)]), BOAR_DARK, 0, o=0.9)
    for side in (-1, 1):
        out += bristles([(15, 32 + side * 0.8), (30, 32 + side * 2.4), (46, 32 + side * 1.4)], side, 2.6, BOAR_DARK, -0.9)
    out += line('M17 32 L45 32', BOAR_LIGHT, 0.6, 0.45)
    bob = move(p, 0.25, 0.9)
    head = ''
    for side in (lambda q: q, flip):
        head += poly(side([(43, 25.5), (38.5, 17), (48.5, 22.5)]), s.ball(BOAR), 0.8) + poly(side([(43.4, 23.4), (41, 19.4), (46.6, 22.4)]), '#6b4742', 0)
    face = sym([(43, 29), (44.5, 23.5), (50, 25), (55, 27.6), (60.5, 28.4), (62, 30)])
    head += shape(face, s.ball(shade(BOAR, -0.08)), 1.0) + fur(face, 30, [BOAR_DARK, BOAR_LIGHT], 1.6, backward, 0.45, 12)
    head += line('M46 32 L57 32', BOAR_DARK, 2.2, 0.75)
    for side in (lambda q: q, flip):
        head += poly(side(tube([(54.5, 27.6), (58.5, 25), (61.5, 21.8), (61, 19.6)], [3.0, 2.2, 1.3, 0.4])), IVORY, 0.65)
    for y in (27.6, 36.4):
        head += ell(50, y, 1.25, 1.0, '#140e0a', 0.4) + ell(50.4, y - 0.35, 0.35, 0.3, '#fff')
    head += ell(61.6, 32, 2.3, 4.2, s.ball('#b9857c'), 0.8) + ell(62.2, 30.3, 0.8, 1.0, '#4a2a26') + ell(62.2, 33.7, 0.8, 1.0, '#4a2a26')
    return s, out + f'<g transform="translate({bob:.2f} 0)">{head}</g>'


def boar_dead():
    s = Svg()
    out = ell(32, 39, 29, 14, '#000', 0, 0.16)
    for pts in ([(23, 37), (18, 44), (17, 51)], [(36, 37), (42, 45), (50, 47)]):
        out += shape(tube(pts, [6.4, 3.8, 2.8]), shade(BOAR, -0.4), 0.8) + ell(pts[-1][0], pts[-1][1], 2.3, 1.9, '#1f1813', 0.6)
    out += line('M13 28 q-6 -1 -8 4', O, 2.4) + line('M13 28 q-6 -1 -8 4', BOAR, 1.2) + line('M5 32 l-2.6 2 M5 32 l-1 3.2 M5 32 l1 3', BOAR_DARK, 0.9)
    body = [(11, 30), (15, 22), (25, 18.5), (37, 17.5), (46, 23), (48, 33), (42, 40), (29, 40), (16, 37.5)]
    out += shape(body, s.ball(BOAR), 1.05) + fur(body, 100, [BOAR_DARK, BOAR_LIGHT], 2.6, lambda x, y: math.pi + 0.2, 0.55, 14)
    out += bristles([(16, 22), (26, 18.8), (37, 17.8), (45, 22)], -1, 3.2, BOAR_DARK)
    for pts in ([(19, 36), (11, 41), (6, 46)], [(40, 36), (49, 40), (58, 40)]):
        out += shape(tube(pts, [7.6, 4.2, 3]), s.ball(shade(BOAR, -0.1)), 0.8) + ell(pts[-1][0], pts[-1][1], 2.5, 2.1, '#1f1813', 0.6)
    head = [(40, 24), (47, 27), (53, 33), (59.5, 37), (62.5, 44), (55, 47), (47, 46), (41, 39)]
    out += shape(head, s.ball(shade(BOAR, -0.08)), 1.0)
    out += poly([(44, 29), (50, 23), (50.5, 32)], s.ball(BOAR), 0.8) + poly([(45.6, 29), (48.6, 26), (49, 30.4)], '#6b4742', 0)
    out += ell(60.4, 42, 2.0, 3.8, s.ball('#b9857c'), 0.8, turn=-28) + ell(60.2, 40.8, 0.55, 0.8, '#4a2a26') + ell(61.4, 43.2, 0.55, 0.8, '#4a2a26')
    out += poly(tube([(52, 43), (56, 41.5), (57.5, 37.5)], [2.8, 1.7, 0.4]), IVORY, 0.65) + closed_eye(49.6, 36, 0.9)
    return s, out


# ---------- MEDVĚD ----------
BEAR, BEAR_DARK, BEAR_LIGHT = '#70482a', '#3c2515', '#a3774d'


def walk_legs(p, spec, stride):
    """Krok velkých zvířat: zadní levá, přední levá, zadní pravá, přední pravá."""
    return [(hip, (x + move(p, shift, stride), y)) for hip, x, y, shift in spec]


def bear_top(p):
    s = Svg()
    out = ''
    legs = walk_legs(p, (((39, 23), 44, 15, 0.25), ((39, 41), 44, 49, 0.75), ((18, 24), 17, 17, 0.0), ((18, 40), 17, 47, 0.5)), 5.5)
    for hip, (px, y) in legs:
        out += shape(tube([hip, (px, y)], [11, 7.6]), s.ball(shade(BEAR, -0.14)), 0.9)
        out += ell(px + 1.4, y, 5.0, 3.9, s.ball(BEAR_DARK), 0.85) + claws(px + 5.6, y, 3, 0.95)
    out += ell(8.6, 32, 2.8, 3.4, s.ball(BEAR_DARK), 0.8)
    body = sym([(8.5, 32), (10.5, 24.5), (16, 20.5), (23, 20), (29, 21.5), (35, 16.5), (42, 17.5), (46.5, 22.5), (49, 28)])
    out += shape(body, s.back(BEAR), 1.1)
    out += ell(35, 32, 8, 9, s.ball(shade(BEAR, 0.1)), 0, 0.75)
    out += fur(body, 170, [BEAR_DARK, BEAR_LIGHT, shade(BEAR, -0.3)], 2.8, backward, 0.6, 21)
    out += line('M29 22 Q33 32 29 42', BEAR_DARK, 1.0, 0.55)
    bob = move(p, 0.1, 1.0)
    head = ''
    for y, ey in ((23.4, 24.0), (40.6, 40.0)):
        head += ell(46.6, y, 3.5, 3.5, s.ball(BEAR), 0.9) + ell(47, ey, 1.7, 1.8, BEAR_DARK)
    face = sym([(43.5, 30), (45.5, 25), (50.5, 22.8), (55.5, 25), (57.5, 29)])
    head += shape(face, s.ball(shade(BEAR, 0.04)), 1.0) + fur(face, 44, [BEAR_DARK, BEAR_LIGHT], 1.8, backward, 0.5, 22)
    head += shape(sym([(53, 29), (57.5, 28.2), (61.5, 29.4), (63.2, 32)]), s.ball(BEAR_LIGHT), 0.85)
    for y in (27.8, 36.2):
        head += ell(53.4, y, 1.2, 1.1, '#140e0a', 0.4) + ell(53.8, y - 0.35, 0.35, 0.3, '#fff')
    head += ell(61.9, 32, 2.0, 2.6, '#1a120c', 0.5) + ell(62.3, 31.2, 0.6, 0.5, '#8a7a6c') + line('M54 32 L59.6 32', BEAR_DARK, 0.7)
    return s, out + f'<g transform="translate({bob:.2f} 0)">{head}</g>'


def bear_dead():
    s = Svg()
    out = ell(32, 39, 30, 16, '#000', 0, 0.16)
    for pts in ([(22, 37), (18, 45), (19, 52)], [(37, 37), (44, 46), (52, 49)]):
        out += shape(tube(pts, [10, 8, 7]), shade(BEAR, -0.4), 0.9) + claws(pts[-1][0] + 2, pts[-1][1] + 1, 3, 0.8)
    body = [(8, 29), (11, 20.5), (21, 16), (33, 13.5), (43, 19), (47, 30), (43, 39), (31, 41), (17, 39), (9.5, 35)]
    out += shape(body, s.ball(BEAR), 1.1) + fur(body, 150, [BEAR_DARK, BEAR_LIGHT], 2.8, lambda x, y: math.pi + 0.25, 0.6, 23)
    for pts in ([(17, 34), (10, 40), (5, 46)], [(39, 34), (49, 37), (57, 35)]):
        out += shape(tube(pts, [11.5, 8.5, 7]), s.ball(BEAR), 0.9) + ell(pts[-1][0], pts[-1][1], 3.6, 3.2, s.ball(BEAR_DARK), 0.7)
        out += claws(pts[-1][0] + (2.5 if pts[-1][0] > 30 else -4.5), pts[-1][1] + 1.5, 3, 0.8)
    out += ell(50, 40, 9, 8.6, s.ball(shade(BEAR, 0.04)), 1.0)
    out += ell(56.6, 45.4, 4.2, 5, s.ball(BEAR_LIGHT), 0.85, turn=-45) + ell(59.2, 48.2, 1.8, 1.6, '#1a120c', 0.5, turn=45)
    out += ell(52, 31.8, 3.3, 3.3, s.ball(BEAR), 0.9) + ell(52.2, 32.2, 1.5, 1.5, BEAR_DARK) + closed_eye(51, 40)
    return s, out


# ---------- HROCH ----------
HIPPO, HIPPO_DARK, HIPPO_PINK = '#8b7880', '#54454c', '#bd9294'


def toes(x, y):
    return ''.join(ell(x, y + d, 1.5, 1.25, '#d9c3bc', 0.5) for d in (-2.5, 0, 2.5))


def hippo_top(p):
    s = Svg()
    out = ''
    sway = move(p, 0.0, 2.0)
    legs = walk_legs(p, (((37, 22), 41, 14.5, 0.25), ((37, 42), 41, 49.5, 0.75), ((17, 22), 16, 15, 0.0), ((17, 42), 16, 49, 0.5)), 4.0)
    for hip, (px, y) in legs:
        out += shape(tube([hip, (px, y)], [11, 8]), s.ball(shade(HIPPO, -0.15)), 0.9) + toes(px + 4, y)
    out += shape(tube([(10, 32), (5, 32 + sway * .6), (3, 32 + sway)], [4.4, 3, 1.6]), s.ball(HIPPO_DARK), 0.7)
    body = sym([(7.5, 32), (8.8, 24), (14.5, 18.8), (23.5, 16.8), (33, 17.6), (40, 20), (44.5, 24.5), (46, 29)])
    out += shape(body, s.back(HIPPO), 1.1)
    out += ell(21, 32, 11, 9, s.ball(shade(HIPPO, 0.1)), 0, 0.6)
    out += line('M11 32 L38 32', shade(HIPPO, 0.25), 1.0, 0.5)
    for d in ('M39.5 21.5 Q43 32 39.5 42.5', 'M36 19.5 Q39 32 36 44.5', 'M13 24 Q11 32 13 40', 'M27 19 q3 3 2 7', 'M27 45 q3 -3 2 -7'):
        out += line(d, HIPPO_DARK, 0.8, 0.6)
    rng = random.Random(31)
    out += ''.join(ell(rng.uniform(13, 36), rng.uniform(22, 42), .7, .6, HIPPO_DARK, 0, .45) for _ in range(30))
    bob = move(p, 0.1, 0.7)
    head = ''
    for side in (lambda q: q, flip):
        head += shape(side([(42.5, 23.5), (41, 19.2), (44.5, 18.6), (46.2, 22.4)]), s.ball(HIPPO), 0.8) + shape(side([(43, 22.4), (42.4, 20), (44.4, 20), (45, 22)]), HIPPO_PINK, 0)
    face = sym([(41.5, 29), (43.5, 23), (48.5, 23.6), (53, 24.6), (57.5, 20.8), (62, 22), (63.4, 27)])
    head += shape(face, s.ball(HIPPO), 1.05)
    head += shape(sym([(55, 27), (58.5, 22.8), (61.8, 24), (62.8, 29)]), HIPPO_PINK, 0, o=0.75)
    head += line('M46 32 L55 32', HIPPO_DARK, 0.9, 0.6) + line('M52 26 Q54 32 52 38', HIPPO_DARK, 0.7, 0.55)
    for y in (24.6, 39.4):
        head += ell(47.4, y, 2.7, 2.7, s.ball(HIPPO), 0.8) + ell(47.9, y, 1.15, 1.15, '#140e0a') + ell(48.3, y - .4, .35, .3, '#fff')
    for y in (26, 38):
        head += ell(59, y, 2.6, 2.5, s.ball(shade(HIPPO, 0.06)), 0.8) + ell(59.6, y, 1.0, 1.4, '#3a2328')
    for side in (lambda q: q, flip):
        head += poly(side([(59.5, 21.2), (61.2, 17.6), (62.6, 21.8)]), IVORY, 0.6)
    return s, out + f'<g transform="translate({bob:.2f} 0)">{head}</g>'


def hippo_dead():
    s = Svg()
    out = ell(32, 39, 31, 17, '#000', 0, 0.16)
    for pts in ([(22, 39), (17, 46), (17, 53)], [(36, 39), (42, 48), (50, 51)]):
        out += shape(tube(pts, [10, 8, 7]), shade(HIPPO, -0.4), 0.9)
    body = [(6.5, 28), (10, 18.5), (21, 14), (35, 15), (44, 21), (46, 34), (40, 42), (25, 42.5), (11, 38)]
    out += shape(body, s.ball(HIPPO), 1.1) + shape([(11, 35), (23, 34), (35, 36), (40, 39), (28, 41.5), (16, 39)], HIPPO_PINK, 0, o=0.7)
    for d in ('M41 22 Q45 30 41 39', 'M37 19 Q41 30 36 40', 'M13 22 Q10 30 14 37'):
        out += line(d, HIPPO_DARK, 0.8, 0.6)
    for pts in ([(16, 34), (9, 40), (6, 47)], [(37, 35), (48, 38), (57, 36)]):
        out += shape(tube(pts, [11, 8.6, 7.4]), s.ball(HIPPO), 0.9)
        out += ''.join(ell(pts[-1][0] + d * .5, pts[-1][1] + 3.2 + d * .2, 1.3, 1.1, '#d9c3bc', 0.45) for d in (-3.4, 0, 3.4))
    head = [(40, 28), (48, 31), (52, 36), (60, 39), (63.5, 46), (60, 52), (52, 50), (44, 48), (39, 40)]
    out += shape(head, s.ball(HIPPO), 1.05) + shape([(52, 44), (61, 46), (60, 50), (53, 49), (47, 46)], HIPPO_PINK, 0, o=0.8)
    out += line('M45 43 Q53 47 62 47', O, 0.7)
    out += shape([(43, 30), (44, 25.6), (47.4, 26.6), (47, 31)], s.ball(HIPPO), 0.8)
    out += ell(48.4, 36, 2.6, 2.3, s.ball(HIPPO), 0.7) + closed_eye(48.6, 36.6, 0.85)
    out += ell(59, 41.6, 2.0, 1.7, s.ball(HIPPO), 0.7) + ell(59.5, 41.8, .9, .8, '#3a2328') + poly([(54.5, 46.5), (57.6, 43), (57.8, 47.6)], IVORY, 0.6)
    return s, out


# ---------- MAMUT ----------
MAM, MAM_DARK, MAM_LIGHT = '#70401f', '#391f10', '#a96c3c'


def tusk(pts, widths, s):
    return shape(tube(pts, widths), s.ball(IVORY), 0.8) + line(d_of(pts[:-1], False), '#b9a983', 0.6, 0.8)


def mammoth_top(p):
    s = Svg()
    out = ''
    sway = move(p, 0.0, 2.8)
    legs = walk_legs(p, (((32, 21), 35, 11.5, 0.25), ((32, 43), 35, 52.5, 0.75), ((12, 21), 11, 12.5, 0.0), ((12, 43), 11, 51.5, 0.5)), 4.5)
    for hip, (px, y) in legs:
        out += shape(tube([hip, (px, y)], [12, 9.4]), s.ball(shade(MAM, -0.22)), 0.9) + toes(px + 4.6, y)
    out += shape(tube([(6, 32), (3, 32 + sway * .5), (1.5, 32 + sway)], [4, 2.4, 2.6]), MAM_DARK, 0.7)
    body = sym([(3.5, 32), (5, 23.5), (10, 17), (19, 14), (28, 15), (34, 18.5), (38.5, 22), (41, 28)])
    out += shape(body, s.back(MAM), 1.1)
    out += ell(26, 32, 10, 10, s.ball(shade(MAM, 0.12)), 0, 0.7)
    out += fur(body, 240, [MAM_DARK, MAM_LIGHT, shade(MAM, -0.3)], 4.0, backward, 0.65, 41)
    # dlouhé chlupy přes obrys
    for side in (1, -1):
        out += ''.join(line(f'M{x} {32 - side * h} l-3.2 {-side * 2.6}', MAM_DARK, 0.8) for x, h in ((9, 14.4), (14, 17), (19, 17.8), (24, 17.4), (29, 16.4), (33, 13.8)))
    bob = move(p, 0.1, 0.6)
    swing = move(p, 0.35, 2.4)
    head = ''
    for side in (lambda q: q, flip):
        head += shape(side([(38, 24), (35.5, 17.5), (41, 16), (44.5, 22)]), s.ball(shade(MAM, -0.12)), 0.85)
    face = sym([(36.5, 30), (39, 22.8), (45, 21), (50, 23.8), (53.5, 28)])
    head += shape(face, s.ball(shade(MAM, 0.06)), 1.05) + fur(face, 70, [MAM_DARK, MAM_LIGHT], 2.6, backward, 0.55, 42)
    head += ell(43.5, 32, 4.6, 5.4, s.ball(shade(MAM, 0.18)), 0, 0.8)
    trunk = [(50, 32), (55, 32 + swing * .35), (59.5, 32 + swing * .75), (62.4, 32 + swing)]
    head += shape(tube(trunk, [8.6, 6.0, 4.4, 3.4]), s.back(shade(MAM, -0.06)), 0.95)
    for i, (x, y) in enumerate(((53, 32 + swing * .22), (56, 32 + swing * .45), (58.8, 32 + swing * .68))):
        head += line(f'M{x} {y - 2.6 + i * .4} q1 2.6 0 {5.2 - i * .8}', MAM_DARK, 0.6)
    for side in (lambda q: q, flip):
        head += tusk(side([(49, 26), (54, 19), (59.5, 16.2), (63, 18.6), (62.6, 24)]), [3.8, 3.4, 2.6, 1.8, 0.6], s)
    for y in (25, 39):
        head += ell(48, y, 1.2, 1.0, '#140e0a', 0.4) + ell(48.4, y - .35, .35, .3, '#fff')
    return s, out + f'<g transform="translate({bob:.2f} 0)">{head}</g>'


def mammoth_dead():
    s = Svg()
    out = ell(31, 40, 31, 19, '#000', 0, 0.16)
    for pts in ([(18, 40), (13, 48), (14, 55)], [(32, 40), (38, 50), (46, 54)]):
        out += shape(tube(pts, [11, 9, 8.4]), shade(MAM, -0.42), 0.9)
    out += shape(tube([(6, 28), (2.5, 32), (2.5, 39)], [3.4, 2.4, 3]), MAM_DARK, 0.7)
    body = [(4, 31), (7, 20), (16, 13), (28, 9.5), (39, 13), (46, 24), (44, 37), (33, 43), (18, 42), (8, 39)]
    out += shape(body, s.ball(MAM), 1.1) + fur(body, 220, [MAM_DARK, MAM_LIGHT], 4.0, lambda x, y: math.pi * 0.72, 0.65, 43)
    out += ''.join(line(f'M{x} {y} q-1 4 -2.6 5.4', MAM_DARK, 0.9) for x, y in ((11, 39), (16, 41), (21, 41.5), (26, 42), (31, 42), (36, 40)))
    for pts in ([(13, 36), (7, 42), (5, 50)], [(34, 36), (40, 44), (38, 52)]):
        out += shape(tube(pts, [12, 9.6, 8.8]), s.ball(MAM), 0.9)
        out += ''.join(ell(pts[-1][0] + d, pts[-1][1] + 3.6, 1.4, 1.2, '#d9c3bc', 0.45) for d in (-2.6, 0, 2.6))
    out += ell(47, 33, 10.5, 11, s.ball(shade(MAM, 0.04)), 1.05)
    out += fur([(37, 33), (47, 22), (57, 33), (47, 44)], 46, [MAM_DARK, MAM_LIGHT], 2.6, lambda x, y: math.pi * 0.7, 0.55, 44)
    out += shape(tube([(53, 37), (57, 45), (54, 52), (47, 55), (41, 55)], [8.6, 6.4, 5, 3.8, 2.8]), s.ball(shade(MAM, -0.08)), 0.95)
    out += line('M54.6 42 l5 -2 M54 47.6 l4.6 1.6 M49 52 l1.6 4.4', MAM_DARK, 0.6)
    out += shape([(41, 27), (37, 33), (38.5, 41), (44, 39), (45, 31)], s.ball(shade(MAM, -0.14)), 0.85)
    out += tusk([(51.5, 41), (58, 47), (62, 45), (63, 38), (60, 32)], [3.8, 3.4, 2.6, 1.6, 0.6], s)
    out += closed_eye(50.6, 31, 1.0)
    return s, out


# ---------- LEBKY (shora, nos doprava) ----------
BONE, SOCKET = '#e7ddc5', '#35281d'


def bone(pts, s, w=1.1):
    return shape(pts, s.ball(BONE), w)


def seam(d):
    return line(d, '#9c8d6c', 0.7)


def socket(x, y, rx, ry, turn=0):
    return ell(x, y, rx, ry, SOCKET, 0.8, 1.0, turn)


def arch(s, d):
    return line(d, O, 4.2) + line(d, BONE, 2.4)


def teeth(x0, x1, y, side, n):
    step = (x1 - x0) / n
    return ''.join(poly([(x0 + i * step, y), (x0 + i * step + step * .5, y + side * 1.9), (x0 + i * step + step, y)], IVORY, 0.45) for i in range(n))


def shadow_skull(rx=24, ry=13):
    return ell(33, 34, rx, ry, '#000', 0, 0.2)


def wolf_skull():
    s = Svg()
    out = shadow_skull(23, 11)
    out += arch(s, 'M29 28 Q34 19.5 41 27') + arch(s, 'M29 36 Q34 44.5 41 37')
    out += teeth(41, 52, 29.4, -1, 5) + teeth(41, 52, 34.6, 1, 5)
    out += bone(sym([(13, 32), (16, 27), (23, 24.6), (30, 27), (38, 29), (46, 29.4), (53, 30), (56, 32)]), s)
    out += seam('M15 32 L31 32') + seam('M33 32 L50 32') + seam('M29 27.5 Q32 32 29 36.5')
    out += socket(36.5, 28.2, 2.9, 1.8, 20) + socket(36.5, 35.8, 2.9, 1.8, -20) + socket(53.6, 32, 1.6, 1.4)
    for y, side in ((29.6, -1), (34.4, 1)):
        out += poly([(50, y), (53.5, y + side * 4.2), (54, y)], IVORY, 0.55)
    return s, out


def boar_skull():
    s = Svg()
    out = shadow_skull(27, 12)
    out += arch(s, 'M22 27 Q28 18 36 27') + arch(s, 'M22 37 Q28 46 36 37')
    out += teeth(38, 54, 29, -1, 6) + teeth(38, 54, 35, 1, 6)
    out += bone(sym([(8, 32), (10, 24.5), (18, 22.5), (24, 26.4), (33, 26), (42, 28.4), (54, 29), (59.5, 30), (61, 32)]), s)
    out += seam('M10 32 L58 32') + seam('M22 26 Q26 32 22 38')
    out += socket(29.5, 27.6, 2.5, 1.8, 15) + socket(29.5, 36.4, 2.5, 1.8, -15) + socket(58.6, 30.6, 1.1, 1.0) + socket(58.6, 33.4, 1.1, 1.0)
    for side in (lambda q: q, flip):
        out += shape(side(tube([(49, 29), (52.5, 23.5), (57, 20), (60.5, 20.8)], [3.6, 2.8, 1.8, 0.5])), s.ball(IVORY), 0.7)
    return s, out


def bear_skull():
    s = Svg()
    out = shadow_skull(25, 15)
    out += arch(s, 'M24 26 Q33 14.5 43 25') + arch(s, 'M24 38 Q33 49.5 43 39')
    out += teeth(42, 52, 27.6, -1, 4) + teeth(42, 52, 36.4, 1, 4)
    out += bone(sym([(11, 32), (14, 24), (23, 21.5), (31, 25), (38, 24), (44, 27), (52, 28), (56, 30), (57, 32)]), s)
    out += seam('M13 32 L34 32') + seam('M36 32 L52 32') + seam('M28 24.5 Q33 32 28 39.5')
    out += socket(38.5, 26.6, 3.1, 2.4, 15) + socket(38.5, 37.4, 3.1, 2.4, -15) + socket(54, 32, 2.0, 2.6)
    for y, side in ((28.4, -1), (35.6, 1)):
        out += poly([(49.6, y - side * .6), (53.6, y + side * 5.6), (54.6, y)], IVORY, 0.65)
    return s, out


def hippo_skull():
    s = Svg()
    out = shadow_skull(29, 16)
    out += bone(sym([(5, 32), (7, 24), (16, 21.5), (21, 25), (27, 20.5), (34, 25.5), (44, 27), (50, 22), (57, 18), (62, 23), (62.5, 32)]), s)
    out += seam('M7 32 L60 32') + seam('M36 27 Q40 32 36 37') + seam('M50 24 Q54 32 50 40')
    out += socket(27.4, 24.8, 3.0, 2.6) + socket(27.4, 39.2, 3.0, 2.6) + socket(56.5, 26.4, 2.4, 1.8) + socket(56.5, 37.6, 2.4, 1.8)
    out += socket(12, 27, 3.2, 1.9, 10) + socket(12, 37, 3.2, 1.9, -10)
    for side in (lambda q: q, flip):
        out += shape(side(tube([(56.5, 20.5), (61, 14.5), (60.5, 9.5), (56.5, 9)], [5, 3.8, 2.6, 1])), s.ball(IVORY), 0.8)
        out += shape(side(tube([(61, 27), (63.6, 26)], [2.8, 1.2])), s.ball(IVORY), 0.6)
    return s, out


def mammoth_skull():
    s = Svg()
    out = shadow_skull(29, 21)
    out += bone(sym([(5, 32), (7, 22), (15, 15.5), (26, 16), (32, 22), (40, 23.5), (45, 26), (46.5, 32)]), s, 1.2)
    out += ''.join(ell(x, y, 2.3, 1.9, '#c6b797', 0, 0.8) for x, y in ((13, 23), (13, 41), (19, 20), (19, 44), (12, 32)))
    out += seam('M7 32 L27 32') + seam('M20 17.5 Q27 26 25 30') + seam('M20 46.5 Q27 38 25 34')
    out += socket(31.6, 25, 3.0, 2.6, 25) + socket(31.6, 39, 3.0, 2.6, -25)
    out += socket(36, 32, 4.4, 5.6)
    for side in (lambda q: q, flip):
        out += tusk(side([(43, 25), (50, 17), (57, 12.5), (62.5, 14.5), (62, 22.5)]), [6, 5.2, 4, 2.8, 0.8], s)
    return s, out


ANIMALS = {
    'wolf': (wolf_top, wolf_dead, wolf_skull, 256),
    'boar': (boar_top, boar_dead, boar_skull, 256),
    'bear': (bear_top, bear_dead, bear_skull, 320),
    'hippo': (hippo_top, hippo_dead, hippo_skull, 320),
    'mammoth': (mammoth_top, mammoth_dead, mammoth_skull, 384),
}
if __name__ == '__main__':
    for name, (top, dead, skull, px) in ANIMALS.items():
        write(name, *top(None), px=px)
        for i in range(10):
            write(f'{name}_{i}', *top(i / 10), px=px)
        write(name + '_dead', *dead(), px=px)
        write(name + '_skull', *skull(), px=192)
