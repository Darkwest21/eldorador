"""Zvířata v osadě: stoj a dva kroky chůze (an_{druh}_{0..2})."""
import math
import pathlib
import random

O = '#2b1d12'


def shade(c, k):
    r, g, b = (int(c[i:i+2], 16) for i in (1, 3, 5))
    t = 255 if k > 0 else 0
    return '#%02x%02x%02x' % tuple(int(v + (t - v) * abs(k)) for v in (r, g, b))

def smooth(pts, sharp=()):
    """Uzavřená křivka přes body (Catmull-Rom), body v 'sharp' jsou ostré rohy."""
    n = len(pts); d = f'M{pts[0][0]} {pts[0][1]}'
    for i in range(n):
        p0, p1, p2, p3 = pts[(i-1) % n], pts[i], pts[(i+1) % n], pts[(i+2) % n]
        a = p1 if i in sharp else (p1[0] + (p2[0]-p0[0])/6, p1[1] + (p2[1]-p0[1])/6)
        b = p2 if (i+1) % n in sharp else (p2[0] - (p3[0]-p1[0])/6, p2[1] - (p3[1]-p1[1])/6)
        d += f' C{a[0]:.2f} {a[1]:.2f} {b[0]:.2f} {b[1]:.2f} {p2[0]} {p2[1]}'
    return d + ' Z'

class A:
    def __init__(s, style, frame):
        s.style, s.defs, s.n, s.frame = style, '', 0, frame
        s.w = 1.3 if style == 'A' else 2.0
    def p(s, d, fill, stroke=True, extra=''):
        st = f'stroke="{O}" stroke-width="{s.w}"' if stroke else 'stroke="none"'
        return f'<path d="{d}" fill="{fill}" {st} stroke-linejoin="round" stroke-linecap="round" {extra}/>'
    def line(s, d, w, c, op=1.0):
        return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>'
    def ell(s, x, y, rx, ry, fill, stroke=False, extra=''):
        st = f'stroke="{O}" stroke-width="{s.w}"' if stroke else 'stroke="none"'
        return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" {st} {extra}/>'
    def grad(s, c):
        if s.style == 'B':
            return c
        s.n += 1
        s.defs += (f'<linearGradient id="g{s.n}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{shade(c, .22)}"/>'
                   f'<stop offset=".5" stop-color="{c}"/><stop offset="1" stop-color="{shade(c, -.3)}"/></linearGradient>')
        return f'url(#g{s.n})'
    def body(s, d, c, inside='', dim=None):
        """Obrys těla: barva, to co je uvnitř (skvrny, srst, stín) a nakonec linka."""
        s.n += 1
        cid = f'c{s.n}'
        s.defs += f'<clipPath id="{cid}"><path d="{d}"/></clipPath>'
        out = s.p(d, s.grad(c), False)
        out += f'<g clip-path="url(#{cid})">{inside}'
        if s.style == 'B':
            out += f'<path d="{d}" fill="none" stroke="{dim or shade(c, -.55)}" stroke-width="9" opacity=".34" transform="translate(-1.5 -3.5)"/>'
        out += '</g>'
        return out + s.p(d, 'none')
    def fur(s, pts, c, L=2.6, w=.7, ang=(-1.0, .7), op=.75):
        if s.style == 'B':
            pts = pts[::4]; w *= 1.7; L *= 1.3
        return ''.join(s.line(f'M{x} {y} q{ang[0]*L*.3:.1f} {ang[1]*L*.8:.1f} {ang[0]*L:.1f} {ang[1]*L:.1f}', w, c, op) for x, y in pts)
    def eye(s, x, y, r=1.35, iris='#1b120b', brow=False):
        out = s.ell(x, y, r*1.25, r, '#1b120b') + s.ell(x + .1, y, r*.75, r*.75, iris) + s.ell(x + .2, y, r*.38, r*.55, '#0d0805') + s.ell(x + r*.45, y - r*.4, r*.3, r*.3, '#fff')
        if brow:
            out += s.line(f'M{x-r*2.4} {y-r*1.7} Q{x} {y-r*1.9} {x+r*1.9} {y-r*.5}', 1.0, O)
        return out


def scatter(x0, y0, x1, y1, n, seed):
    r = random.Random(seed)
    return [(round(r.uniform(x0, x1), 1), round(r.uniform(y0, y1), 1)) for _ in range(n)]

## Chůze: [přední blíž, zadní blíž, přední dál, zadní dál] = (posun chodidla, zvednutí).
GAIT = [[(0, 0)] * 4,
        [(4.5, 3.5), (-3, 0), (-3, 0), (4.5, 3.5)],
        [(-3, 0), (4.5, 3.5), (4.5, 3.5), (-3, 0)]]


def bend(pts, top, g, step):
    """Čím níž je bod, tím víc se posune (chodidlo celé, kyčel vůbec)."""
    dx, up = step
    out = []
    for x, y in pts:
        k = max(0.0, min(1.0, (y - top) / (g - top)))
        out.append((round(x + dx * k, 2), round(y - up * k * k, 2)))
    return out


def front(s, x, top, g, w, c, foot, step):
    pts = [(x-w*.75, top), (x+w*.75, top), (x+w*.55, top+(g-top)*.45), (x+w*.34, g-7), (x+w*.42, g-2.5), (x-w*.34, g-2.5), (x-w*.34, g-8), (x-w*.55, top+(g-top)*.45)]
    return s.p(smooth(bend(pts, top, g, step), (0, 1)), s.grad(c)) + foot_(s, x + step[0], g - step[1], w, c, foot)


def hind(s, x, top, g, w, c, foot, step):
    h = g - top
    pts = [(x-w*.9, top), (x+w*1.05, top+1), (x+w*.75, top+h*.33), (x-w*.05, top+h*.62), (x+w*.2, g-6), (x+w*.38, g-2.5), (x-w*.42, g-2.5), (x-w*.5, g-7), (x-w*.95, top+h*.6), (x-w*.5, top+h*.38)]
    return s.p(smooth(bend(pts, top, g, step), (0, 1, 8)), s.grad(c)) + foot_(s, x + step[0], g - step[1], w, c, foot)


def column(s, x, top, g, w, c, step):
    pts = [(x-w*.55, top), (x+w*.55, top), (x+w*.42, top+(g-top)*.55), (x+w*.5, g-1), (x+w*.3, g), (x-w*.4, g), (x-w*.5, g-1.5), (x-w*.45, top+(g-top)*.55)]
    out = s.p(smooth(bend(pts, top, g, step), (0, 1)), s.grad(c))
    fx, fy = x + step[0], g - step[1]
    return out + ''.join(s.ell(fx + w * k, fy - 1.4, 1.5, 1.4, '#e6ddc8', True) for k in (-.18, .1, .36))

def foot_(s, x, g, w, c, foot):
    if foot == 'hoof':
        return s.p(f'M{x-w*.42} {g-3.4} L{x+w*.45} {g-3.4} L{x+w*.72} {g} L{x-w*.55} {g} Z', '#2a2019')
    d = smooth([(x-w*.5, g-3.6), (x+w*.3, g-4), (x+w*.95, g-1.8), (x+w*.85, g), (x-w*.55, g)], (3, 4))
    out = s.p(d, s.grad(c))
    out += s.line(f'M{x+w*.35} {g-.3} v-1.6 M{x+w*.65} {g-.3} v-1.5', .7, O)
    if foot == 'claw':
        out += s.line(f'M{x+w*.75} {g-.4} l2 .8 M{x+w*.45} {g-.1} l1.6 .9', 1.0, '#e8dcc0')
    return out

def legs(s, fr, hr, top_f, top_h, g, wf, wh, c, foot, cfar=None):
    cfar = cfar or shade(c, -.34)
    nf, nh, ff, fh = GAIT[s.frame]
    far = front(s, fr[1], top_f, g-1.6, wf*.92, cfar, foot, ff) + hind(s, hr[1], top_h, g-1.6, wh*.92, cfar, foot, fh)
    return far, front(s, fr[0], top_f, g, wf, c, foot, nf) + hind(s, hr[0], top_h, g, wh, c, foot, nh)


def shadow(s, x=50, y=72.5, rx=34):
    return s.ell(x, y, rx, 3.6, '#000', extra='opacity=".22"')


def sway(s, part, x, y, deg=6):
    return f'<g transform="rotate({[0, deg, -deg][s.frame]} {x} {y})">{part}</g>'

# ------------------------------------------------ zvířata
def wolf(s):
    c, light, dark = '#8b8c93', '#dedbd2', '#54535c'
    far, near = legs(s, (60, 68), (33, 42), 44, 40, 72, 5.6, 6.4, c, 'paw')
    tail = s.p(smooth([(28, 35), (19, 39), (11, 49), (6, 61), (8, 65), (15, 62), (22, 54), (29, 47)], (4,)), s.grad(shade(c, -.08)))
    tail += s.p(smooth([(9, 56), (6, 61), (8, 65), (15, 61), (13, 59)], (2,)), dark, False)
    ear2 = s.p('M75 24 L80 11 L84 25 Z', shade(c, -.3))
    d = smooth([(93, 31), (89, 28.5), (83, 26), (79.5, 22), (74, 21), (69, 25), (63, 29), (56, 30), (46, 33.5), (35, 33), (27, 35), (24, 41), (27, 49), (35, 50), (45, 50), (56, 55), (63, 51), (67, 44), (72, 39), (78, 36.5), (84, 35), (91, 34.5), (93.5, 33)], ())
    inner = s.p(smooth([(94, 33), (84, 30.5), (76, 32), (70, 38), (66, 47), (58, 58), (48, 53), (40, 52), (46, 60), (80, 56), (96, 44)]), light, False)
    inner += s.p(smooth([(72, 20), (62, 27), (50, 32), (36, 30), (24, 34), (30, 38), (44, 40), (58, 36), (68, 32)]), dark, False, 'opacity=".7"')
    inner += s.fur(scatter(30, 34, 64, 48, 40, 1), dark) + s.fur(scatter(66, 30, 74, 46, 10, 2), dark, ang=(-.7, 1))
    head = s.p('M69.5 26 L71.5 11 L79 22.5 Z', s.grad(c)) + s.p('M72 23 L72.8 15.5 L76.5 21.5 Z', '#6e4a42', False)
    ruff = s.p('M65 34 L63 40 L66 39 L64 46 L68 43 L67 50 L72 40 Z', s.grad(light))
    nose = s.p(smooth([(90.5, 29.5), (94.5, 30), (95, 32.5), (92, 33)]), '#1b120b')
    mouth = s.line('M94 34 Q87 36.5 80 35', .9, O) + s.p('M87 35.6 l1.2 2.2 l1 -2.4 Z', '#fff', False)
    return shadow(s, 48) + far + sway(s, tail, 28, 36) + ear2 + near + s.body(d, c, inner) + ruff + head + nose + mouth + s.eye(80.5, 27.3, 1.3, '#e3a11d', True) + s.line('M57 38 q-4 7 0 13 M36 37 q7 4 2 13', .9, O, .5)

def bear_shape(s, c, far_c, fur_dark, fur_light, muzzle, claw):
    """Medvěd: těžké tlapy srostlé s tělem, hrb nad plecemi a hlava nesená nízko."""
    keep, s.w = s.w, 1.35
    nf, nh, ff, fh = GAIT[s.frame]

    def fore(x, w, col, step, g=72.0):
        pts = [(x-w*.75, 46), (x+w*.75, 46), (x+w*.52, g-10), (x+w*.5, g-4), (x+w*.98, g-2.2), (x+w*.9, g), (x-w*.5, g), (x-w*.58, g-7)]
        out = s.p(smooth(bend(pts, 46, g, step), (0, 1)), col)
        fx, fy = x + step[0], g - step[1]
        return out + s.line(f'M{fx+w*.45:.1f} {fy-.2:.1f} l1.5 .7 M{fx+w*.72:.1f} {fy-.6:.1f} l1.6 .7', .8, claw)

    def rear(x, w, col, step, g=72.0):
        pts = [(x-w*1.0, 42), (x+w*.95, 45), (x+w*.62, g-13), (x+w*.42, g-4.5), (x+w*.95, g-2.2), (x+w*.85, g), (x-w*.62, g), (x-w*.68, g-6), (x-w*1.0, g-14)]
        out = s.p(smooth(bend(pts, 42, g, step), (0, 1)), col)
        fx, fy = x + step[0], g - step[1]
        return out + s.line(f'M{fx+w*.42:.1f} {fy-.2:.1f} l1.5 .7 M{fx+w*.68:.1f} {fy-.6:.1f} l1.6 .7', .8, claw)

    far = fore(74, 10.5, far_c, ff, 70.6) + rear(39, 11, far_c, fh, 70.6)
    near = fore(63, 12, c, nf) + rear(28, 13, c, nh)
    d = smooth([(97, 52), (93.5, 48.5), (87, 44), (83.5, 39.5), (78, 37), (72, 33), (64, 24.5), (56, 24), (46, 29), (35, 28), (24, 31), (17, 39), (15.5, 49), (20, 57), (31, 58.5), (45, 61), (58, 62), (69, 59.5), (76, 56), (84, 56), (91, 56.5), (96.5, 55.5)], ())
    inner = s.p(smooth([(99, 50), (89, 47.5), (84, 51), (86, 58), (99, 58)]), muzzle, False)
    inner += s.p(smooth([(14, 52), (30, 51), (48, 55), (66, 51), (76, 50), (72, 64), (20, 64)]), far_c, False, 'opacity=".55"')
    inner += s.fur(scatter(18, 28, 72, 55, 110, 3), fur_dark, L=3.8, w=.55, ang=(-.9, .9), op=.8)
    inner += s.fur(scatter(44, 26, 70, 40, 40, 4), fur_light, L=3.2, w=.55, ang=(-.9, .8), op=.8)
    # Chlupy trčící přes obrys na břiše a na zádech.
    tufts = ''.join(s.line(f'M{x} {y} l{dx} {dy}', 1.1, O, .8) for x, y, dx, dy in (
        (30, 58.6, -1.8, 2.4), (37, 59.6, -1.8, 2.4), (45, 60.8, -1.9, 2.3), (53, 61.6, -1.9, 2.2), (61, 61.4, -1.9, 2.2),
        (17, 42, -2.4, .4), (16, 49, -2.4, 1.0), (50, 26.6, -2.2, -1.4), (38, 28.2, -2.4, -1.0)))
    ear2 = s.ell(83, 37, 2.8, 3.2, far_c, True)
    ear = s.ell(77.5, 36.8, 3.2, 3.6, c, True) + s.ell(77.8, 37.3, 1.4, 1.8, fur_dark)
    nose = s.p(smooth([(94.5, 49.5), (98.6, 50.6), (98.4, 53.4), (95.4, 53.6)]), '#150e09')
    mouth = s.line('M97 55.3 Q92 57.4 86 55.2', .8, O)
    out = (shadow(s, 50, 72.5, 37) + far + ear2 + tufts + near + s.body(d, c, inner) + ear + nose + mouth
           + s.ell(87, 45.6, 1.15, .95, '#120b06') + s.ell(87.4, 45.2, .35, .35, '#fff')
           + s.line('M83.5 43.4 Q87 42.4 90.5 45.2', .9, O, .8) + s.line('M70 40 q-8 9 -2 20 M33 36 q9 7 4 21', .9, O, .4))
    s.w = keep
    return out

def bear(s):
    return bear_shape(s, '#63401f', '#3f2813', '#2f1c0c', '#9a6c3c', '#8f6a45', '#b9ab90')

def boar(s):
    c, dark = '#6d5038', '#33241a'
    far, near = legs(s, (62, 70), (30, 39), 46, 44, 72, 6.2, 8, c, 'hoof')
    tail = s.line('M22 39 Q13 38 13 47 Q13 52 11 54', 2.6, O) + s.line('M22 39 Q13 38 13 47 Q13 52 11 54', 1.2, c) + s.p('M12 52 l-4 6 l3 -1 l0 3 l3 -6 Z', dark)
    crest = 'M75 28 L76 19 L71 25 L70 15 L65 23 L63 14 L59 23 L55 17 L52 26 L47 21 L44 30 L39 26 L36 34 L31 31 L29 37 L50 36 L68 32 Z'
    ear2 = s.p('M77 31 Q81 17 86 17 Q87 25 83 34 Z', shade(c, -.3))
    d = smooth([(92, 46), (86, 40), (81, 34), (76, 28), (67, 24), (56, 25), (44, 31), (32, 34), (23, 38), (19, 45), (23, 53), (33, 55), (45, 54), (56, 57), (66, 58), (74, 56), (82, 55), (90, 54)], (0, 17))
    inner = s.fur(scatter(22, 30, 76, 54, 70, 5), dark, L=3.6, w=.8) + s.p(smooth([(96, 49), (82, 46), (70, 50), (60, 60), (96, 62)]), shade(c, .14), False, 'opacity=".8"')
    ear = s.p('M70 30 Q70 16 75 13 Q81 20 78 32 Z', s.grad(c)) + s.p('M73 28 Q73 20 75.5 17 Q78 22 76.5 29 Z', '#8a5a4a', False)
    disc = s.p(smooth([(90, 45), (95, 45.5), (96.5, 50), (95, 55), (90, 54.5)], (0, 4)), '#a9746a') + s.ell(94, 48.5, .9, 1.4, O) + s.ell(93.5, 52.5, .9, 1.2, O)
    tusk = s.p('M84 54 Q92 56 91 45 Q88 52 83 50.5 Z', '#f1e8cf') 
    return shadow(s, 50) + far + sway(s, tail, 22, 39, 9) + s.p(crest, dark) + ear2 + near + s.body(d, c, inner) + ear + disc + s.line('M90 54.5 Q84 57 79 53', .9, O) + tusk + s.eye(81, 40, 1.1, '#3a1d0a', True) + s.line('M61 36 q-6 9 0 18 M36 40 q8 5 2 15', .9, O, .45)

def tiger(s):
    c, white, stripe = '#e8872a', '#f6ead2', '#2c1a0e'
    far, near = legs(s, (60, 69), (31, 41), 44, 40, 72, 7.6, 8.6, c, 'claw')
    td = 'M25 36 C15 36 13 49 10 56 C8 61 3 62 3 56'
    tail = s.line(td, 7.6, O) + s.line(td, 5.6, c) + s.line('M15.5 39 l4 4 M11.5 47 l5 2.5 M8 54.5 l5 2.8', 2.0, stripe) + s.line('M3 58.5 L3 56', 5.6, stripe)
    d = smooth([(92, 36), (89.5, 30), (84, 25.5), (77, 23), (70, 26), (65, 31), (57, 31), (45, 34.5), (33, 32), (24, 34.5), (20.5, 41), (23, 49), (31, 52), (43, 50), (53, 52), (62, 54), (68, 49), (72, 46), (80, 46.5), (87, 43.5), (91.5, 40)], ())
    def st(x, y, h, lean, w=3.0):
        return s.p(f'M{x-w/2} {y} Q{x+lean} {y+h*.5} {x+lean*.3} {y+h} Q{x+lean+w*.9} {y+h*.45} {x+w/2} {y} Z', stripe, False)
    inner = s.p(smooth([(95, 37), (84, 36), (76, 42), (68, 47), (60, 51), (46, 48), (34, 49), (38, 58), (70, 60), (96, 50)]), white, False)
    inner += ''.join(st(x, y, h, l) for x, y, h, l in ((27, 32, 13, -4), (35, 30, 18, -3.5), (43, 32, 14, -3), (50, 31, 19, -3), (57, 29, 13, -2.5), (64, 28, 17, -2)))
    inner += st(24, 52, 8, 2, 2.4) + ''.join(s.p(d_, stripe, False) for d_ in ('M63 52 l8 -4 l-5 6 Z', 'M29 52 l9 -5 l-4 7 Z'))
    inner += s.p(smooth([(94, 36), (86, 34), (82, 38), (84, 45), (94, 44)]), white, False) + s.p(smooth([(77, 40), (73, 43), (70, 39), (74, 36)]), white, False)
    inner += s.line('M74 24 l2 5 M79 24.5 l0 4 M71.5 32 l5 1.5 M72 37 l5 -.5 M83 25.5 l-1 3.5', 1.5, stripe)
    ears = s.ell(79, 23, 3.4, 4, shade(c, -.3), True) + s.ell(72.5, 24.5, 4, 4.4, s.grad(c), True) + s.ell(72.8, 25.2, 1.9, 2.3, white)
    nose = s.p('M88.5 34 L93 34.5 L91.3 37.6 Z', '#b3564e')
    whisk = s.line('M87 40 l10 -1 M87 41.5 l10 1.5 M86 42.5 l8 3.5', .45, '#fff', .9)
    mouth = s.line('M91.3 37.6 Q91 41 87.5 42 Q84 42.5 82.5 40.5', .9, O) + s.p('M86.5 42.2 l1 2.4 l1.2 -2.8 Z', '#fff', False)
    return shadow(s, 49) + far + sway(s, tail, 24, 36) + near + s.body(d, c, inner) + ears + nose + mouth + whisk + s.eye(83, 30.5, 1.4, '#e7b21c', True) + s.line('M59 39 q-4 7 0 13 M33 37 q7 5 2 14', .9, O, .4)

def lion(s):
    c, mane, dmane = '#d9a550', '#94551f', '#5f3312'
    far, near = legs(s, (60, 69), (31, 41), 44, 40, 72, 7.6, 8.6, c, 'claw')
    td = 'M25 37 C14 38 16 52 12 58 C11 60 10 61 9 62'
    tail = s.line(td, 5.6, O) + s.line(td, 3.8, c) + s.p(smooth([(11, 59), (9, 66), (3, 68), (5, 63), (7, 60)], (2,)), dmane)
    d = smooth([(94, 36), (91, 30), (85, 25), (75, 24), (66, 30), (55, 32), (44, 35), (33, 32), (24, 35), (20.5, 42), (23, 49), (31, 52), (43, 50), (55, 53), (64, 55), (74, 49), (84, 47), (91, 43)], ())
    inner = s.p(smooth([(60, 52), (46, 47), (34, 49), (40, 58), (62, 58)]), shade(c, .3), False, 'opacity=".8"')
    def ring(cx, cy, rx, ry, n, jag, rot=0.0):
        import math
        pts = []
        for i in range(n * 2):
            a = math.pi * i / n + rot
            k = 1.0 if i % 2 == 0 else 1.0 - jag
            pts.append((round(cx + math.cos(a) * rx * k, 1), round(cy + math.sin(a) * ry * k, 1)))
        return smooth(pts, tuple(range(0, n * 2, 2)))
    m = s.p(ring(70, 39, 20, 21, 15, .17, .1), s.grad(dmane)) + s.p(ring(73, 37, 16.5, 17.5, 13, .15, .3), s.grad(mane))
    m += s.fur(scatter(58, 26, 74, 52, 22, 7), dmane, L=5, w=.9, ang=(-.7, .8))
    face = smooth([(95, 37), (92, 31), (87, 27), (80, 24.5), (73, 27), (70, 33), (71, 40), (76, 46), (83, 48), (90, 46), (93.5, 42)], ())
    f = s.p(face, s.grad(c)) + s.p(smooth([(95, 37), (87, 36), (83, 40), (85, 47), (93, 45)]), '#f2e2bd', False)
    ear = s.ell(74, 26.5, 4.2, 4.4, s.grad(c), True) + s.ell(74.3, 27, 2, 2.2, dmane)
    nose = s.p('M89 34.5 L95.5 35.5 L92.8 39.5 Z', '#6e3b30')
    mouth = s.line('M92.8 39.5 Q92.5 43 89 44 Q86 44.5 84 42.5', .9, O) + s.p('M87.5 44.2 l1 2.4 l1.3 -2.8 Z', '#fff', False)
    whisk = ''.join(s.ell(x, y, .5, .5, O) for x, y in ((87, 39.5), (89, 41), (87, 42)))
    return shadow(s, 49) + far + sway(s, tail, 24, 37) + near + s.body(d, c, inner) + m + f + ear + nose + mouth + whisk + s.eye(83.5, 31.5, 1.35, '#c9881a', True) + s.line('M33 37 q7 5 2 14', .9, O, .45)

def horse(s):
    c, mane = '#9a5a2e', '#2f1c10'
    far, near = legs(s, (58, 63), (30, 40), 44, 40, 74, 5.2, 7.4, c, 'hoof')
    tail = s.p(smooth([(26, 34), (17, 37), (11, 48), (10, 60), (7, 68), (14, 65), (18, 57), (20, 47), (27, 41)], (4,)), s.grad(mane))
    tail += s.line('M22 38 Q13 46 12 62 M24 40 Q17 48 16 58', .8, '#6b4326')
    ear2 = s.p('M77 14 L81 3 L83.5 15 Z', shade(c, -.3))
    d = smooth([(93, 31), (89.5, 25), (84, 18), (79, 12.5), (73, 12), (65, 19), (59, 29), (54, 33), (45, 35), (36, 32), (27, 32), (21.5, 38), (22, 47), (29, 51), (40, 52), (51, 53), (60, 52), (65, 46), (68, 39), (72, 31), (77, 27), (82, 31), (87, 35), (92, 35)], ())
    inner = s.p(smooth([(95, 29), (86, 28), (86, 36), (95, 37)]), '#4a2c1a', False) + s.p('M81 14 Q85 18 88 25 L85 26 Q82 19 79 16 Z', '#f1e6d2', False)
    inner += s.p(smooth([(62, 50), (46, 47), (32, 46), (38, 58), (62, 58)]), shade(c, -.3), False, 'opacity=".45"') + s.line('M31 36 q6 -3 10 0 M55 37 q4 3 3 8', 2.2, shade(c, .3), .6)
    m = s.p('M77 11 Q66 10 63 17 Q56 19 58 25 Q51 28 55 33 Q52 37 56 38 Q62 30 66 24 Q71 16 79 14 Z', s.grad(mane))
    fore = s.p('M76 11 Q84 11 85 20 Q80 15 76 15 Z', mane)
    ear = s.p('M71.5 14 L73 2.5 L78 12.5 Z', s.grad(c)) + s.p('M73.6 11 L74 6 L76.4 11.5 Z', '#5a2f22', False)
    return shadow(s, 48, 74.5) + far + sway(s, tail, 25, 35, 5) + ear2 + near + s.body(d, c, inner) + m + fore + ear + s.eye(81, 20, 1.3, '#4a250c') + s.ell(90.5, 29, .9, 1.4, '#140c06') + s.line('M92.5 33.2 Q89 34 86.5 32.5', .8, O) + s.line('M60 40 q-4 6 0 11 M33 37 q8 5 2 14', .9, O, .45)

def deer(s):
    c, belly, antler = '#a86a3a', '#efdfc0', '#d8bd8a'
    far, near = legs(s, (56, 62), (32, 40), 44, 42, 73, 3.9, 5.8, c, 'hoof')
    def horns(dx, dy, col):
        beam = f'M{75+dx} {15+dy} C{70+dx} {9+dy} {64+dx} {9+dy} {60+dx} {2+dy}'
        tines = f'M{73.5+dx} {13+dy} Q{78+dx} {10+dy} {78+dx} {5+dy} M{68+dx} {9.5+dy} Q{71+dx} {5+dy} {70+dx} {1+dy} M{63.5+dx} {6.5+dy} Q{58+dx} {8+dy} {55+dx} {5+dy}'
        return s.line(beam, 3.6, O) + s.line(tines, 2.9, O) + s.line(beam, 2.0, col) + s.line(tines, 1.4, col)
    ear2 = s.p('M75 17 Q80 7 85 8 Q83 15 78 19 Z', shade(c, -.3))
    d = smooth([(92, 25), (88, 21), (82, 17.5), (77, 15), (72, 16), (68, 22), (62, 31), (57, 36), (46, 37.5), (36, 36), (28, 36), (23.5, 40), (25, 47), (31, 50), (42, 49), (52, 51), (60, 52), (65, 46), (69, 38), (73, 30), (78, 27), (85, 28.5), (91, 28.5)], ())
    inner = s.p(smooth([(60, 49), (46, 46), (34, 47), (40, 56), (60, 57)]), belly, False) + s.p(smooth([(18, 34), (30, 35), (31, 45), (22, 50)]), belly, False)
    inner += s.p(smooth([(94, 27), (83, 24), (77, 28), (71, 36), (68, 44), (78, 40), (94, 32)]), belly, False, 'opacity=".75"')
    inner += s.fur(scatter(36, 38, 56, 44, 14, 8), '#e8cfa4', L=1.6, w=.9)
    tail = s.p(smooth([(27, 36), (20, 33), (18, 39), (24, 42)]), s.grad(belly))
    ear = s.p('M71 18 Q61 13 60 7 Q69 8 75 16 Z', s.grad(c)) + s.p('M70 15.5 Q65 12.5 63.5 10 Q69 10.5 72.5 15 Z', '#d9a58c', False)
    nose = s.p(smooth([(89, 22.5), (93, 23.5), (93.5, 27), (90, 27)]), '#1b120b')
    return shadow(s, 48, 73.5, 29) + far + horns(5, 1, shade(antler, -.3)) + ear2 + near + s.body(d, c, inner) + tail + horns(0, 0, antler) + ear + nose + s.eye(81, 20.5, 1.4, '#3a1d0a') + s.line('M59 40 q-4 6 0 10 M33 40 q6 4 2 10', .8, O, .4)

def bison(s):
    c, front_c, dark, horn = '#8a5b37', '#4a2f1d', '#24150c', '#e4d5b0'
    far, near = legs(s, (60, 70), (29, 38), 50, 43, 72, 7.4, 8.4, '#5b3b25', 'hoof')
    tail = s.line('M23 34 Q14 37 13 50', 3.4, O) + s.line('M23 34 Q14 37 13 50', 1.8, c) + s.p('M11 48 Q8 57 12 62 L14 57 L16 60 Q17 53 15 48 Z', dark)
    horn2 = s.p('M85 33 Q94 30 92 19 Q89 27 82 28 Z', shade(horn, -.3))
    d = smooth([(94, 52), (93.5, 44), (90, 36), (84, 30), (78, 25), (71, 16), (62, 14), (53, 19), (45, 28), (35, 30), (26, 31.5), (20.5, 38), (21, 48), (27, 53), (38, 52), (48, 52), (56, 57), (64, 59), (72, 58), (80, 60), (87, 57), (92, 56)], ())
    shag = 'M50 10 L100 10 L100 70 L72 72 L68 61 L64 66 L62 56 L57 60 L55 50 L50 52 L51 42 L46 41 L50 33 L45 29 L50 22 Z'
    inner = s.p(shag, front_c, False) + s.fur(scatter(50, 18, 76, 54, 70, 9), dark, L=4, w=.9, ang=(-.6, 1)) + s.fur(scatter(56, 16, 74, 34, 18, 10), '#8d6440', L=3, ang=(-.6, 1))
    inner += s.p(smooth([(97, 40), (90, 36), (82, 35), (76, 42), (76, 54), (84, 60), (97, 60)]), '#362114', False)
    beard = s.p('M72 55 L73 67 L77 62 L79 70 L82 63 L86 68 L86 60 L91 62 L89 54 Z', s.grad(dark))
    cap = s.p('M76 27 L75 22 L79 24 L80 19 L83 25 L87 24 L86 30 L91 34 L84 34 L80 31 Z', s.grad(dark))
    horn1 = s.p('M79 34 Q68 34 70 20 Q73 28 82 28.5 Z', s.grad(horn))
    ear = s.p('M75 36 Q68 36 67 42 Q73 43 78 40 Z', s.grad(front_c))
    muzzle = s.p(smooth([(95, 47), (95.5, 54), (90, 57), (86, 53), (88, 47)]), '#7d6356') + s.ell(92.5, 50.5, 1.1, 1.5, O)
    return shadow(s, 52, 72.5, 36) + far + sway(s, tail, 23, 34, 8) + horn2 + near + beard + s.body(d, c, inner) + cap + horn1 + ear + muzzle + s.line('M95 54 Q90 55.5 87 53.5', .9, O) + s.eye(85, 40.5, 1.15, '#3a1d0a', True) + s.line('M31 38 q9 5 3 15', .9, O, .5)


# ------------------------------------------------ další zvířata
def zebra(s):
    c, black = '#efebe0', '#24201c'
    far, near = legs(s, (58, 63), (30, 40), 44, 40, 74, 5.2, 7.4, c, 'hoof', '#b9b4a8')
    socks = ''.join(s.line(f'M{x-2.6+dx*.6} {y-up*.4} h5', 1.7, black) for x, (dx, up) in ((30, GAIT[s.frame][1]), (58, GAIT[s.frame][0])) for y in (62, 66.5))
    tail = s.line('M25 35 Q15 40 14 52', 4.4, O) + s.line('M25 35 Q15 40 14 52', 2.4, c) + s.p('M12 50 Q8 60 11 67 L14 61 L16 65 Q18 56 16 50 Z', black)
    mane = s.p('M78 11 L74 6 L72 12 L68 9 L67 16 L62 15 L62 22 L57 22 L58 29 L54 32 L58 36 L68 22 L80 13 Z', c)
    mane += ''.join(s.line(d_, 1.8, black) for d_ in ('M74 8 L76 13', 'M68 11 L71 17', 'M63 17 L66 23', 'M59 24 L62 29'))
    d = smooth([(93, 31), (89.5, 25), (84, 18), (79, 12.5), (73, 12), (65, 19), (59, 29), (54, 33), (45, 35), (36, 32), (27, 32), (21.5, 38), (22, 47), (29, 51), (40, 52), (51, 53), (60, 52), (65, 46), (68, 39), (72, 31), (77, 27), (82, 31), (87, 35), (92, 35)], ())
    inner = ''.join(s.p(f'M{x} {y} q{l} {h*.5} {l*.4} {h} q{l+3} {-h*.55} 3.6 {-h} Z', black, False) for x, y, h, l in
                    ((25, 30, 24, -5), (33, 30, 25, -3), (41, 33, 22, -2), (49, 32, 23, -1), (57, 27, 28, 1)))
    inner += ''.join(s.line(d_, 2.2, black) for d_ in ('M63 22 L72 29', 'M67 17 L75 25', 'M72 13 L79 21', 'M63 34 L69 40', 'M59 40 L68 46'))
    inner += s.p(smooth([(95, 28), (87, 27), (84, 33), (86, 38), (95, 37)]), '#3a302a', False)
    ear = s.p('M71.5 14 L73 2.5 L78 12.5 Z', c) + s.p('M73.6 11 L74 6 L76.4 11.5 Z', black, False)
    ear2 = s.p('M77 14 L81 3 L83.5 15 Z', '#c9c4b6')
    return shadow(s, 48, 74.5) + far + sway(s, tail, 25, 35, 6) + ear2 + mane + near + socks + s.body(d, c, inner, '#8d877a') + ear + s.eye(81, 20, 1.3, '#3a2410') + s.ell(90.5, 30, .9, 1.4, '#0d0805') + s.line('M92.5 33.6 Q89 34.5 86.5 33', .8, O)


def horned(s, c, belly, stripe, horns, tail_dark):
    far, near = legs(s, (56, 62), (32, 40), 44, 42, 73, 3.9, 5.8, c, 'hoof')
    d = smooth([(92, 25), (88, 21), (82, 17.5), (77, 15), (72, 16), (68, 22), (62, 31), (57, 36), (46, 37.5), (36, 36), (28, 36), (23.5, 40), (25, 47), (31, 50), (42, 49), (52, 51), (60, 52), (65, 46), (69, 38), (73, 30), (78, 27), (85, 28.5), (91, 28.5)], ())
    inner = s.p(smooth([(60, 49), (46, 46), (34, 47), (40, 56), (60, 57)]), belly, False) + s.p(smooth([(20, 34), (29, 36), (31, 46), (22, 50)]), belly, False)
    inner += s.p(smooth([(94, 27), (83, 24), (77, 28), (71, 36), (68, 44), (78, 40), (94, 32)]), belly, False) + stripe(s)
    tail = s.p(smooth([(27, 36), (20, 36), (19, 46), (23, 44)]), tail_dark)
    ear = s.p('M71 18 Q62 12 61 6 Q70 8 75 16 Z', c) + s.p('M70 15.5 Q66 12.5 64.5 9.5 Q69.5 10.5 72.5 15 Z', '#d9a58c', False)
    nose = s.p(smooth([(89, 22.5), (93, 23.5), (93.5, 27), (90, 27)]), '#1b120b')
    ear2 = s.p('M75 17 Q80 7 85 8 Q83 15 78 19 Z', shade(c, -.3))
    return shadow(s, 48, 73.5, 28) + far + horns(s, 5, 1, '#8a6e4c') + ear2 + near + s.body(d, c, inner) + sway(s, tail, 26, 37, 14) + horns(s, 0, 0, '#cbb189') + ear + nose + s.eye(81, 20.5, 1.4, '#3a1d0a') + s.line('M59 40 q-4 6 0 10 M33 40 q6 4 2 10', .8, O, .4)


def antelope(s):
    def horns(s, dx, dy, col):
        d = f'M{76+dx} {15+dy} C{68+dx} {8+dy} {60+dx} {6+dy} {62+dx} {-2+dy} C{63+dx} {-6+dy} {67+dx} {-7+dy} {70+dx} {-8+dy}'
        return s.line(d, 4.4, O) + s.line(d, 2.4, col) + ''.join(s.line(f'M{x+dx} {y+dy} l2.6 -1.8', .9, O) for x, y in ((72, 12), (68, 9.5), (64, 6.5), (62, 3)))
    return horned(s, '#c9772f', '#f4e8cf', lambda s: s.line('M27 37 Q25 44 29 50 M33 38 Q31 42 33 46', 2.4, '#2e1a0c') + s.p(smooth([(62, 44), (48, 43), (34, 44), (48, 48), (62, 49)]), '#e0a45c', False), horns, '#3a2414')


def gazelle(s):
    def horns(s, dx, dy, col):
        d = f'M{76+dx} {15+dy} C{74+dx} {7+dy} {68+dx} {4+dy} {64+dx} {4+dy}'
        return s.line(d, 4.0, O) + s.line(d, 2.1, col) + ''.join(s.line(f'M{x+dx} {y+dy} l2.4 -1.6', .9, O) for x, y in ((74, 11), (71, 7.5), (67.5, 5.5)))
    return horned(s, '#e2ac66', '#fbf3df', lambda s: s.p(smooth([(68, 43), (56, 42), (42, 43), (27, 42), (34, 49), (52, 48), (66, 50)]), '#4a2a14', False) + s.line('M91 27 Q84 24 80 21', 2.0, '#5a341a'), horns, '#2e1a0c')


def moose(s):
    c, dark, horn = '#5f432f', '#382619', '#cdae78'
    far, near = legs(s, (58, 66), (30, 40), 44, 40, 74, 5.0, 7.6, '#8c745c', 'hoof')
    def antler(dx, dy, col):
        return s.p(f'M{76+dx} {20+dy} C{66+dx} {19+dy} {54+dx} {18+dy} {52+dx} {6+dy} L{57+dx} {11+dy} L{57+dx} {0+dy} L{62+dx} {9+dy} L{66+dx} {-3+dy} L{69+dx} {9+dy} L{74+dx} {2+dy} C{75+dx} {9+dy} {77+dx} {14+dy} {79+dx} {19+dy} Z', col)
    d = smooth([(96, 34), (91, 26), (83, 20.5), (76, 18.5), (69, 22), (58, 22), (48, 29), (37, 32), (27, 31), (21.5, 37), (22, 46), (29, 50), (40, 49), (50, 51), (60, 53), (68, 47), (72, 39), (75, 36), (76, 44), (80, 44), (81, 34), (86, 33), (90, 40), (95.5, 40)], ())
    inner = s.fur(scatter(26, 28, 70, 46, 40, 11), dark, L=4, w=.9) + s.p(smooth([(98, 34), (88, 30), (84, 34), (89, 42), (98, 42)]), '#8a6a52', False)
    tail = s.p(smooth([(25, 33), (18, 34), (19, 40), (24, 38)]), c)
    ear = s.p('M73 21 Q64 20 61 14 Q70 13 77 19 Z', c)
    return shadow(s, 50, 74.5, 33) + far + antler(7, 2, shade(horn, -.3)) + sway(s, tail, 25, 34, 10) + near + s.body(d, c, inner) + antler(0, 0, horn) + ear + s.ell(92.5, 34, 1.1, 1.6, '#0d0805') + s.line('M95 40 Q91 41 87 36', .8, O) + s.eye(83, 26, 1.25, '#3a1d0a') + s.line('M58 36 q-5 7 0 13 M33 37 q8 5 2 13', .9, O, .45)


def reindeer(s):
    c, white, horn = '#8d7762', '#ece5d6', '#b49468'
    far, near = legs(s, (56, 63), (31, 40), 44, 41, 73, 4.6, 6.6, '#6b5340', 'hoof')
    def antler(dx, dy, col):
        beam = f'M{77+dx} {22+dy} C{66+dx} {17+dy} {57+dx} {8+dy} {64+dx} {-5+dy}'
        tines = f'M{69+dx} {17+dy} Q{74+dx} {13+dy} {74+dx} {7+dy} M{62+dx} {8+dy} Q{56+dx} {8+dy} {53+dx} {4+dy} M{61+dx} {1+dy} L{55+dx} {-4+dy} M{79+dx} {21+dy} Q{89+dx} {19+dy} {91+dx} {11+dy} M{87+dx} {18+dy} L{95+dx} {16+dy}'
        return s.line(beam, 4.0, O) + s.line(tines, 3.2, O) + s.line(beam, 2.2, col) + s.line(tines, 1.6, col)
    d = smooth([(94, 33), (90, 27.5), (83, 22.5), (76, 21.5), (68, 26), (60, 32), (50, 34), (40, 33), (29, 32), (23, 38), (25, 47), (31, 51), (43, 50), (53, 52), (62, 53), (68, 50), (73, 52), (75, 44), (80, 41), (83, 37), (90, 38), (94, 36.5)], ())
    inner = s.p(smooth([(82, 30), (72, 28), (64, 36), (62, 50), (70, 58), (78, 48), (84, 40)]), white, False) + s.p(smooth([(18, 32), (29, 33), (28, 44), (20, 48)]), white, False)
    inner += s.fur(scatter(32, 36, 60, 48, 24, 12), '#5d4a39', L=3, w=.8) + s.p(smooth([(96, 34), (90, 32), (87, 36), (90, 40), (96, 38)]), white, False)
    tail = s.p(smooth([(27, 33), (20, 32), (19, 39), (25, 39)]), white)
    ear = s.p('M73 24 Q64 22 62 16 Q71 16 76 22 Z', c)
    ruff = s.p('M66 47 L68 55 L71 51 L72 57 L75 50 L76 52 L76 44 Z', white)
    nose = s.p(smooth([(91, 30), (95, 32), (95, 35.5), (91.5, 35)]), '#1b120b')
    return shadow(s, 49, 73.5, 31) + far + antler(5, 1, shade(horn, -.3)) + near + ruff + s.body(d, c, inner) + sway(s, tail, 26, 34, 10) + antler(0, 0, horn) + ear + nose + s.eye(82.5, 27, 1.3, '#3a1d0a') + s.line('M59 40 q-4 6 0 10 M33 39 q6 5 2 11', .8, O, .4)


def muskox(s):
    c, dark, saddle, horn = '#4a3628', '#24180f', '#8d7458', '#e6d8b4'
    far, near = legs(s, (61, 70), (29, 38), 52, 50, 72, 7.0, 8.4, '#a89880', 'hoof')
    d = smooth([(94, 50), (92.5, 42), (87, 34), (80, 31), (72, 29), (62, 20), (48, 23), (34, 24), (23, 28), (17, 38), (17, 52), (19, 65), (25, 59), (30, 66), (36, 60), (43, 67), (49, 61), (56, 66), (62, 60), (69, 63), (74, 57), (80, 57), (86, 56), (92, 55)],
               (11, 12, 13, 14, 15, 16, 17, 18, 19))
    inner = s.p(smooth([(60, 20), (46, 27), (32, 26), (26, 30), (36, 37), (52, 36), (64, 30)]), saddle, False) + s.fur(scatter(20, 34, 72, 58, 60, 13), dark, L=7, w=.9, ang=(-.35, 1))
    inner += s.p(smooth([(97, 46), (89, 44), (84, 50), (86, 57), (97, 57)]), '#b9a78c', False)
    boss = s.p('M88 34 Q80 30 75 37 Q71 47 74 53 Q77 58 85 52 Q80 52 79 47 Q79 41 85 40 Q89 39 90 36 Z', horn)
    ear = s.p('M76 33 Q68 32 67 38 Q73 40 78 37 Z', dark)
    return shadow(s, 52, 72.5, 37) + far + near + s.body(d, c, inner) + ear + boss + s.ell(92.5, 49, 1.1, 1.5, '#0d0805') + s.line('M94 53 Q91 54 88 52.5', .9, O) + s.eye(86, 43.5, 1.15, '#3a1d0a')


def elephant(s):
    c, dark, ivory = '#97969c', '#6f6d75', '#f2ead2'
    nf, nh, ff, fh = GAIT[s.frame]
    soft = lambda v: (v[0] * .8, v[1] * .7)
    far = column(s, 68, 42, 70.5, 10, dark, soft(ff)) + column(s, 38, 42, 70.5, 10, dark, soft(fh))
    near = column(s, 58, 44, 72, 12, c, soft(nf)) + column(s, 27, 40, 72, 12.5, c, soft(nh))
    tail = s.line('M19 27 Q10 34 11 49', 3.8, O) + s.line('M19 27 Q10 34 11 49', 2.0, c) + s.p('M9 47 Q6 55 9 59 L11 54 L13 58 Q15 52 13 47 Z', '#3a353a')
    d = smooth([(90, 26), (87, 16), (79, 10), (70, 14), (62, 14), (48, 11), (32, 14), (20, 22), (16, 35), (18, 50), (26, 54), (40, 55), (54, 55), (66, 53), (73, 47), (80, 43), (86, 38)], ())
    wave = [0, -3, 3][s.frame]
    trunk = s.p(f'M82 22 C93 22 98 36 {95+wave*.3} 50 C{94+wave*.5} 56 {96+wave} 61 {100+wave} 58 C{101+wave} 67 {89+wave} 69 {88+wave*.7} 60 C{86+wave*.3} 50 89 42 79 38 Z', c)
    trunk += ''.join(s.line(f'M{88+wave*k} {y} q3.5 1.6 7 0', .9, O, .55) for y, k in ((42, .1), (47, .25), (52, .4), (57, .6)))
    tusk = s.p('M80 41 Q84 55 98 51 Q90 50 87 39 Z', ivory)
    ear = s.p(smooth([(75, 15), (63, 11), (54, 20), (54, 33), (60, 44), (68, 45), (71, 36), (77, 27)]), shade(c, -.12)) + s.p(smooth([(72, 19), (63, 16), (58, 23), (59, 33), (63, 39), (68, 34), (73, 26)]), '#a58f96', False, 'opacity=".55"')
    wrinkle = s.line('M28 24 q-5 10 -1 22 M46 17 q10 14 2 34 M80 16 q5 5 4 11', 1.0, O, .35)
    return shadow(s, 48, 72.5, 37) + far + sway(s, tail, 19, 27, 9) + near + s.body(d, c, wrinkle) + trunk + ear + tusk + s.eye(81.5, 23, 1.2, '#3a1d0a')


def camel(s):
    c, dark = '#d0a366', '#8a6436'
    far, near = legs(s, (57, 64), (31, 40), 42, 40, 76, 4.6, 6.8, c, 'paw')
    knees = ''
    tail = s.line('M27 34 Q18 40 18 54', 3.4, O) + s.line('M27 34 Q18 40 18 54', 1.7, c) + s.p('M16 52 Q13 60 16 64 L18 59 L20 63 Q22 56 20 52 Z', dark)
    d = smooth([(97, 16), (93, 10), (86, 6.5), (80, 8), (76, 16), (73, 27), (68, 31), (62, 26), (57, 17), (51, 20), (48, 29), (44, 21), (39, 15), (33, 21), (29, 32), (23, 37), (24, 46), (31, 50), (44, 50), (55, 52), (64, 53), (72, 47), (80, 38), (84, 28), (84.5, 20), (90, 20), (95.5, 20)], ())
    inner = s.fur(scatter(34, 17, 46, 26, 14, 14), dark, L=3, w=1.0) + s.fur(scatter(52, 19, 63, 28, 12, 15), dark, L=3, w=1.0) + s.p(smooth([(64, 52), (74, 40), (82, 30), (86, 24), (90, 40), (70, 60)]), shade(c, -.2), False, 'opacity=".6"')
    ear = s.p('M81 10 Q76 3 79 2 Q84 3 85 8 Z', c)
    halter = s.line('M92 10 L90 20', 1.4, '#8d2f22') + s.line('M91 15 Q84 17 80 12', 1.2, '#8d2f22')
    return shadow(s, 48, 76.5, 31) + far + sway(s, tail, 27, 35, 7) + near + knees + s.body(d, c, inner) + ear + s.ell(95, 14.5, .9, 1.2, '#0d0805') + s.line('M97 18 Q93 19 89 17.5', .9, O) + s.eye(86, 11.5, 1.2, '#3a1d0a') + s.line('M83 9 Q86 8 89 10', 1.2, O) + halter + s.line('M62 38 q-4 7 0 13 M33 36 q7 5 2 14', .9, O, .4)


def monkey(s):
    c, face, dark = '#8d5c3a', '#e9c39a', '#5e3a22'
    nf, nh, ff, fh = GAIT[s.frame]
    def limb(pts, w, col, step, top):
        p = bend(pts, top, 72, step)
        dd = f'M{p[0][0]} {p[0][1]} Q{p[1][0]} {p[1][1]} {p[2][0]} {p[2][1]}'
        hx, hy = p[2]
        return s.line(dd, w + s.w * 1.6, O) + s.line(dd, w, col) + s.p(f'M{hx-3.2} {hy+1.6} Q{hx-3} {hy-2.6} {hx+2} {hy-2} L{hx+6} {hy+1.4} Q{hx+1} {hy+3} {hx-3.2} {hy+1.6} Z', face)
    far = limb([(62, 48), (70, 58), (68, 69)], 5.4, dark, ff, 48) + limb([(38, 54), (50, 60), (43, 69)], 6, dark, fh, 54)
    near = limb([(58, 48), (56, 60), (60, 70)], 6.4, c, nf, 48) + limb([(34, 52), (44, 62), (33, 70)], 7.4, c, nh, 52)
    td = 'M30 50 C16 52 8 40 12 30 C16 21 28 23 26 31 C25 35 20 35 20 31'
    tail = s.line(td, 4.4 + s.w * 1.6, O) + s.line(td, 4.4, c)
    d = smooth([(68, 44), (60, 39), (48, 40), (36, 43), (28, 50), (30, 58), (40, 62), (52, 58), (62, 57), (69, 52)], ())
    inner = s.p(smooth([(68, 52), (56, 50), (46, 56), (50, 64), (68, 62)]), face, False, 'opacity=".85"')
    head = s.ell(58.5, 31, 5.2, 5.6, c, True) + s.ell(58.5, 31.5, 2.8, 3.2, face) + s.ell(83.5, 30, 5, 5.4, c, True) + s.ell(83.5, 30.5, 2.6, 3, face)
    head += s.ell(71, 31, 12.5, 12, s.grad(c), True) + s.p('M67 19 Q69 15 72 18 Q74 14 76 19 Z', c)
    head += s.p(smooth([(68, 27), (73, 25.5), (75, 29), (78, 25.5), (82, 28), (82, 35), (78, 41), (71, 40), (66.5, 34)]), face)
    head += s.eye(71.5, 31, 1.5, '#4a2408') + s.eye(78.5, 31, 1.5, '#4a2408') + s.ell(74.5, 35, .8, .6, O) + s.ell(77, 35, .8, .6, O) + s.line('M71 38 Q75.5 41 80 37.5', 1.0, O)
    return shadow(s, 48, 72.5, 26) + far + sway(s, tail, 30, 50, 9) + s.body(d, c, inner) + near + head


def crocodile(s):
    c, belly, dark = '#5f8340', '#c3bd74', '#39521f'
    nf, nh, ff, fh = GAIT[s.frame]
    def leg(x, col, step):
        dx, up = step[0] * .8, step[1] * .8
        return s.p(f'M{x-4} 62 Q{x-7+dx*.4} 67 {x-3+dx} {71-up} L{x-4+dx} {73-up} L{x+7+dx} {73-up} Q{x+6+dx} {70-up} {x+2+dx} {69.5-up} Q{x+1} 66 {x+5} 62 Z', col) \
            + ''.join(s.line(f'M{x+2+k*2.2+dx} {72.6-up} l1.2 1', .9, '#efe8cc') for k in range(3))
    far = leg(36, dark, fh) + leg(72, dark, ff)
    near = leg(28, c, nh) + leg(64, c, nf)
    gape = [1.5, 7, 3][s.frame]
    jaw = s.p(f'M70 58 Q80 {62+gape*.5} 99 {61+gape} Q100 {65+gape} 93 {66+gape} Q80 {68+gape*.4} 68 65 Z', belly)
    mouth = s.p(f'M72 59 L97 58 L98 {61+gape} Q84 {62+gape*.6} 72 61 Z', '#8c3c34', False)
    teeth = ''.join(s.p(f'M{x} {58.4} l1.4 3.2 l1.6 -3.1 Z', '#fbf6e2', False) for x in (80, 85, 90, 94))
    teeth += ''.join(s.p(f'M{x} {61.3+gape*(x-72)/28} l1.4 -3 l1.6 3.1 Z', '#fbf6e2', False) for x in (82.5, 87.5, 92.5))
    tsw = [0, -3, 3][s.frame]
    d = smooth([(99, 55), (95, 52), (88, 54), (80, 51), (77, 46), (72, 47), (68, 51), (58, 49), (44, 49), (30, 52), (18, 58+tsw*.5), (1, 60+tsw), (12, 65+tsw*.7), (26, 66), (42, 68), (58, 68), (70, 65), (78, 60), (92, 59), (99, 58)], (11,))
    inner = s.p(smooth([(80, 60), (68, 61), (52, 63), (30, 62), (10, 64+tsw), (30, 72), (70, 72)]), belly, False)
    inner += ''.join(s.ell(x, y, 2.2, 1.6, dark) for x, y in ((34, 57), (42, 55), (50, 57), (58, 55), (64, 58), (46, 60), (24, 60)))
    ridge = ''.join(s.p(f'M{x-3.6} {y+2.5} L{x} {y-4} L{x+2.6} {y+2} Z', dark) for x, y in ((22, 55+tsw*.3), (29, 52), (36, 50), (43, 49), (50, 49), (57, 49), (64, 50)))
    return shadow(s, 50, 72.5, 45) + far + ridge + mouth + jaw + s.body(d, c, inner) + teeth + near + s.ell(95, 52.5, 2.4, 1.8, c, True) + s.ell(95.6, 52.3, .7, .7, '#0d0805') + s.ell(75.5, 47.5, 3.6, 3.4, c, True) + s.eye(76, 47.5, 1.7, '#e2b32a') + s.line('M70 44 Q76 42 81 47', 1.3, O)


def serpent(s):
    c, mark, light = '#c8993a', '#5b3a14', '#f0dc9a'
    phase = [0.0, 2.1, 4.2][s.frame]
    spine = []
    for i in range(25):
        x = 5 + i * 2.2
        spine.append((x, 65 + math.sin(x * .17 + phase) * 5.0 * min(1.0, (60 - x) / 16)))
    x0, y0 = spine[-1]
    for i in range(1, 13):
        t = i / 12.0
        p = [(x0, y0), (68, y0 + 2), (68, 52), (64, 44), ]
        q = [(64, 44), (61, 37), (66, 32), (74, 34)]
        seg, u = (p, t * 2) if t <= .5 else (q, t * 2 - 1)
        a = (1 - u) ** 3; b = 3 * u * (1 - u) ** 2; cc = 3 * u * u * (1 - u); dd = u ** 3
        spine.append(tuple(a * seg[0][k] + b * seg[1][k] + cc * seg[2][k] + dd * seg[3][k] for k in (0, 1)))
    n = len(spine)
    left, right = [], []
    for i, (x, y) in enumerate(spine):
        ax, ay = spine[max(i - 1, 0)]
        bx, by = spine[min(i + 1, n - 1)]
        L = math.hypot(bx - ax, by - ay) or 1
        nx, ny = -(by - ay) / L, (bx - ax) / L
        w = .8 + min(1.0, i / 16) * 4.8 - max(0.0, (i - 24) / 13) * 2.0
        left.append((round(x + nx * w, 2), round(y + ny * w, 2)))
        right.append((round(x - nx * w, 2), round(y - ny * w, 2)))
    d = smooth(left + right[::-1], (0, n - 1, n, 2 * n - 1))
    inner = ''
    for i in range(3, n - 2, 3):
        x, y = spine[i]
        inner += s.p(f'M{x-3.4} {y} L{x} {y-3.8} L{x+3.4} {y} L{x} {y+3.8} Z', mark, False) + s.ell(x, y, 1.0, 1.0, light)
    head = s.p(smooth([(70, 30), (79, 28), (88, 31), (94, 35), (90, 39), (80, 40.5), (71, 38.5)], ()), c)
    head += s.line('M75 30.5 Q81 31 86 34', 2.2, mark) + s.line('M93 36.5 Q85 39 76 36.5', .9, O)
    tongue = ''
    if s.frame != 2:
        tongue = s.line('M93 37 Q98 39 100 37 l3.6 -2 M100 37 l3.6 2.4', 1.2, '#c0302a')
    return shadow(s, 44, 71.5, 40) + s.body(d, c, inner) + tongue + head + s.eye(83.5, 33.5, 1.6, '#e2b32a', True)


def polar(s):
    return bear_shape(s, '#e9ebe4', '#b9c3c8', '#aab6be', '#ffffff', '#d5d9d2', '#6f6a5e')


# jméno -> (kresba, styl, kde je zem). Vlk má srst a stíny (A), ostatní výrazný styl (B) – vybral uživatel.
ZVIRATA = {'vlk': (wolf, 'A', 72), 'medved': (bear, 'B', 72), 'divocak': (boar, 'B', 72), 'tygr': (tiger, 'B', 72), 'lev': (lion, 'B', 72),
           'kun': (horse, 'B', 74), 'jelen': (deer, 'B', 73), 'bizon': (bison, 'B', 72), 'zebra': (zebra, 'B', 74), 'antilopa': (antelope, 'B', 73),
           'gazela': (gazelle, 'B', 73), 'los': (moose, 'B', 74), 'sob': (reindeer, 'B', 73), 'pizmon': (muskox, 'B', 72), 'slon': (elephant, 'B', 72),
           'velbloud': (camel, 'B', 76), 'opice': (monkey, 'B', 72), 'krokodyl': (crocodile, 'B', 72), 'had': (serpent, 'B', 71),
           'ledni_medved': (polar, 'B', 72)}

for name, (draw, style, ground) in ZVIRATA.items():
    for frame in range(3):
        s = A(style, frame)
        body = draw(s)
        pathlib.Path(f'kresby/an_{name}_{frame}.svg').write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 64 64"><defs>{s.defs}</defs>'
            f'<g transform="translate(2 {54 - ground * 0.6:.2f}) scale(0.6)">{body}</g></svg>')
