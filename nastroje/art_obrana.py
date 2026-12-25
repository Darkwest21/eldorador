"""Bojiště: překážky a zajímavosti na mapách, dělník s nářadím shora."""
import math
import pathlib
import random

from art import O, Svg, ell, line, path, rod, save, shade


def big(name, make, w, h, stroke=1.4):
    s = Svg()
    body = make(s)
    pathlib.Path(f'kresby/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w * 4}" height="{h * 4}" viewBox="0 0 {w} {h}"><defs>{"".join(s.defs.values())}</defs>'
        f'<g stroke="{O}" stroke-width="{stroke}" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>')


def shadow(cx, cy, rx, ry):
    return ell(cx, cy, rx, ry, '#000', 'opacity=".22" stroke="none"')


def cave(s):
    b = shadow(64, 108, 58, 10)
    b += path('M6 108 L18 72 L34 52 L46 62 L62 22 L80 48 L92 40 L108 66 L122 108 Z', s.grad('#8d877c'))
    b += path('M62 22 L53 45 L60 40 L66 47 L70 38 L74 42 Z', '#eef1f2') + path('M92 40 L86 54 L93 50 L99 55 Z', '#eef1f2')
    b += line('M28 66 l6 16 M96 62 l-4 18 M74 50 l6 12 M16 90 l10 4', 1.2, '#5f594f')
    b += path('M42 110 L42 88 C42 68 88 68 88 88 L88 110 Z', s.grad('#6b6459'))
    b += path('M48 110 L48 91 C48 76 82 76 82 91 L82 110 Z', '#120d0a', 'stroke="none"')
    for x in (55, 68, 76):
        b += path(f'M{x-3} 79 L{x} 87 L{x+3} 79 Z', '#8d877c', 'stroke-width="0.8"')
    b += ell(59, 98, 1.8, 2.2, '#ffd34a', 'stroke="none"') + ell(69, 98, 1.8, 2.2, '#ffd34a', 'stroke="none"')
    for x, y, r in ((36, 106, 7), (94, 107, 8), (104, 110, 5), (26, 110, 4.5)):
        b += ell(x, y, r, r * 0.75, s.grad('#a7a196'))
    return b


def volcano(s):
    b = shadow(64, 112, 62, 11)
    b += path('M3 112 C24 96 40 66 48 36 L58 30 L70 34 L80 30 C88 66 106 98 126 112 Q64 122 3 112 Z', s.grad('#5a4438'))
    b += path('M48 36 Q56 42 58 30 Q64 40 70 34 Q74 42 80 30 Q70 22 56 24 Z', '#ff7b1c')
    b += path('M55 30 Q64 26 74 30 Q70 36 64 35 Q58 36 55 30 Z', '#ffd23a', 'stroke="none"')
    for d in ('M54 36 Q48 56 52 66 Q54 76 46 88', 'M70 36 Q74 52 68 62 Q64 74 72 86 Q76 96 70 104', 'M78 34 Q88 56 90 70'):
        b += line(d, 6.5, '#a52a0c') + line(d, 3.6, '#ff7b1c') + line(d, 1.3, '#ffd23a')
    b += line('M30 90 l8 -12 M96 92 l-6 -14 M40 104 l10 -8 M86 106 l-8 -10', 1.2, '#2f231d')
    for x, y, r in ((14, 112, 7), (26, 115, 4), (108, 113, 8), (118, 116, 4)):
        b += ell(x, y, r, r * 0.7, s.grad('#4a3b33'))
    return b


def bones(s):
    bone = '#efe6cc'
    b = shadow(32, 52, 28, 6)
    b += line('M6 46 Q22 40 40 44', 4.2, O) + line('M6 46 Q22 40 40 44', 2.4, bone)
    for i, x in enumerate((12, 19, 26, 33)):
        h = 14 + (i % 3) * 4
        d = f'M{x} {44} C{x-5} {44-h*0.6} {x-1} {44-h} {x+6} {44-h-2}'
        b += line(d, 4.0, O) + line(d, 2.2, bone)
    b += path('M38 40 C40 28 56 28 60 36 L62 42 L52 43 L54 46 L60 46 L58 52 L44 52 C40 50 37 46 38 40 Z', s.grad(bone))
    b += ell(47, 37, 4, 4.4, '#2b1d12', 'stroke="none"') + ell(57, 39, 1.4, 1.2, '#2b1d12', 'stroke="none"')
    b += line('M46 48 v4 M50 48 v4 M54 48 v4', 1.2)
    return b


def cycad(s):
    b = shadow(32, 58, 18, 4.5)
    b += path('M26 58 Q28 40 27 30 L37 30 Q36 44 39 58 Z', s.grad('#8a5f34'))
    b += line('M28 36 l8 3 M28 43 l8 3 M27 50 l10 3', 1.1)
    for i, (dx, dy) in enumerate(((-27, 8), (-24, -12), (-10, -24), (8, -25), (23, -14), (28, 6), (-16, 16), (17, 15))):
        tx, ty = 32 + dx, 28 + dy
        mx, my = 32 + dx * 0.5, 28 + dy * 0.5 - 9
        c = '#3f7d35' if i % 2 else '#55983f'
        b += path(f'M32 29 Q{mx-4} {my-3} {tx} {ty} Q{mx+4} {my+6} 32 29 Z', s.grad(c))
        b += line(f'M32 29 Q{mx} {my+1} {tx} {ty}', 0.8, '#2b5524')
    return b + ell(32, 29, 4.5, 4, s.grad('#c8862c'))


def fern(s):
    b = shadow(32, 54, 22, 4.5)
    for i, (dx, dy) in enumerate(((-26, -6), (-20, -26), (-4, -34), (15, -30), (26, -10), (-13, -18), (9, -20))):
        tx, ty = 32 + dx, 52 + dy
        mx, my = 32 + dx * 0.35, 52 + dy - 6
        c = '#4c9440' if i % 2 else '#66ad4c'
        b += line(f'M32 52 Q{mx} {my} {tx} {ty}', 2.6, O) + line(f'M32 52 Q{mx} {my} {tx} {ty}', 1.2, c)
        for k in range(2, 8):
            t = k / 8.0
            x = (1 - t) ** 2 * 32 + 2 * t * (1 - t) * mx + t * t * tx
            y = (1 - t) ** 2 * 52 + 2 * t * (1 - t) * my + t * t * ty
            r = 4.6 * (1 - t * 0.55)
            b += ell(x - r * 0.7, y + 1, r, r * 0.45, c, 'stroke-width="0.7"') + ell(x + r * 0.7, y + 1, r, r * 0.45, c, 'stroke-width="0.7"')
    return b


def geyser(s):
    b = ell(32, 36, 30, 20, s.grad('#b39b7a'))
    b += ell(32, 34, 20, 12, s.grad('#8c7358')) + ell(32, 33, 11, 6.5, '#2a1c14')
    b += ell(29, 32, 4, 2, '#7fc3d6', 'stroke="none"')
    for x, y, r in ((7, 40, 4), (56, 30, 3.5), (48, 50, 4.5), (15, 22, 3)):
        b += ell(x, y, r, r * 0.75, s.grad('#c9b391'))
    return b


def tunnel(s):
    """Skalní klenba přes cestu (3 pole široká, 2 vysoká); vlevo a vpravo tmavý vjezd."""
    rnd = random.Random(8)
    b = path('M12 9 L28 6 L44 2 L62 7 L78 4 L84 10 L86 54 L78 62 L62 58 L46 63 L30 59 L14 62 L10 52 Z', s.grad('#958b7b'), 'stroke-width="1.8"')
    for x, y, r in ((27, 19, 12), (50, 17, 13), (69, 22, 12), (36, 39, 14), (62, 42, 15), (25, 51, 8), (50, 53, 7), (72, 52, 7)):
        pts = [(x + math.cos(a) * r * rnd.uniform(.75, 1.05), y + math.sin(a) * r * .72 * rnd.uniform(.75, 1.05)) for a in [i * math.pi / 4 for i in range(8)]]
        b += path('M' + ' L'.join(f'{px:.1f} {py:.1f}' for px, py in pts) + ' Z', s.grad(rnd.choice(['#a59b89', '#8b8170', '#b0a694'])))
    b += ell(44, 29, 7, 3.5, '#5f7f3d', 'stroke="none"') + ell(70, 14, 7, 3, '#5f7f3d', 'stroke="none"')
    for side in (1, -1):
        x = lambda v: 48 - side * (48 - v)
        b += path(f'M{x(13)} 8 C{x(1)} 10 {x(1)} 54 {x(13)} 58 C{x(22)} 48 {x(22)} 18 {x(13)} 8 Z', '#140f0b', 'stroke="none"')
        for k, (vx, vy) in enumerate(((13, 8), (19, 17), (21, 29), (20, 41), (17, 51), (12, 58))):
            b += ell(x(vx), vy, 5.2, 6.2, s.grad('#b8ad98' if k % 2 else '#a0957f'))
    return b


# ---------- dělník shora (kouká doprava): 0 nápřah, 1 v půli, 2 rána ----------
def digger(s, frame, tool):
    skin, hair, tunic = '#e8bd90', '#5a3a1e', '#8a6a3c'
    angle = [-135, -65, -4][frame]
    a = math.radians(angle)
    hx, hy = 34 + math.cos(a) * 3, 32 + math.sin(a) * 6
    ex, ey = hx + math.cos(a) * 20, hy + math.sin(a) * 20
    b = shadow(27, 36, 14, 14)
    b += ell(25, 32, 9, 15, s.grad(tunic))
    b += rod(f'M24 19 L{hx - 3} {hy - 2}', skin, 3.6) + rod(f'M24 45 L{hx} {hy + 1}', skin, 3.6)
    b += rod(f'M{hx - math.cos(a) * 4} {hy - math.sin(a) * 4} L{ex} {ey}', '#9a6a34', 2.6)
    nx, ny = -math.sin(a), math.cos(a)
    if tool == 'axe':
        b += path(f'M{ex - math.cos(a) * 5} {ey - math.sin(a) * 5} L{ex + nx * 9 - math.cos(a) * 6} {ey + ny * 9 - math.sin(a) * 6} '
                  f'Q{ex + nx * 12} {ey + ny * 12} {ex + nx * 9 + math.cos(a) * 5} {ey + ny * 9 + math.sin(a) * 5} L{ex + math.cos(a) * 2} {ey + math.sin(a) * 2} Z', s.grad('#b9bec4'))
    else:
        b += path(f'M{ex + nx * 12 - math.cos(a) * 6} {ey + ny * 12 - math.sin(a) * 6} Q{ex + math.cos(a) * 6} {ey + math.sin(a) * 6} {ex - nx * 12 - math.cos(a) * 6} {ey - ny * 12 - math.sin(a) * 6} '
                  f'Q{ex - math.cos(a)} {ey - math.sin(a)} {ex + nx * 12 - math.cos(a) * 6} {ey + ny * 12 - math.sin(a) * 6} Z', s.grad('#9aa0a8'))
    b += ell(hx - 3, hy - 2, 2.8, 2.8, skin) + ell(hx, hy + 1, 2.8, 2.8, skin)
    b += ell(27, 32, 7.5, 7.5, s.grad(hair)) + ell(32.5, 32, 2.6, 3.2, skin, 'stroke="none"')
    return b


for tool in ('axe', 'pick'):
    for frame in range(3):
        s = Svg()
        save(f'dig_{tool}_{frame}', s, digger(s, frame, tool), px=256, stroke=1.4)


def pickaxe_icon(s):
    return rod('M14 55 L42 22', '#b07a32', 5) + path('M20 10 Q46 4 58 34 Q50 24 41 22 Q32 17 20 10 Z', s.grad('#b4bac2')) + ell(42, 22, 3.2, 3.2, '#6b4a26')


def map_icon(s):
    b = path('M6 12 L23 6 L41 13 L58 7 L58 52 L41 58 L23 51 L6 57 Z', s.grad('#e6d4a8'))
    b += line('M23 6 V51 M41 13 V58', 1.6, '#a8895a') + line('M12 46 Q20 30 30 36 Q40 42 48 24', 3.0, '#8d5a2a')
    return b + ell(49, 22, 4.5, 4.5, '#d9402c')


for name, make in (('pickaxe', pickaxe_icon), ('maps', map_icon)):
    s = Svg()
    save(f'ico_{name}', s, make(s), px=96, stroke=2.4)

for name, make in (('bones', bones), ('cycad', cycad), ('fern', fern), ('geyser', geyser)):
    s = Svg()
    save(name, s, make(s), px=256, stroke=1.3)
big('cave', cave, 128, 128)
big('volcano', volcano, 128, 128)
big('tunnel', tunnel, 96, 64)
