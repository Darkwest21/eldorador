# Všechny obrázky v jednom stylu: tmavý obrys, měkké stínování.
# Bojiště: pohled shora, postavy koukají doprava (hra je otáčí za cílem).
# EM: pohled šikmo shora, stín je součástí obrázku.
import math
import random
import pathlib

O = '#2b1d12'
SKIN, WOOD, DARK = '#eabd8e', '#a8753f', '#6b4a2f'
STONE, BRONZE, HIDE = '#a7a7a0', '#d6a04c', '#c9a06a'


def shade(c, k):
    r, g, b = (int(c[i:i + 2], 16) for i in (1, 3, 5))
    t = 255 if k > 0 else 0
    return '#%02x%02x%02x' % tuple(round(v + (t - v) * abs(k)) for v in (r, g, b))


class Svg:
    def __init__(self):
        self.defs = {}

    def grad(self, c):
        """Světlo zleva shora."""
        key = 'g' + c[1:]
        self.defs[key] = (f'<radialGradient id="{key}" cx="0.38" cy="0.32" r="0.75">'
                          f'<stop offset="0" stop-color="{shade(c, 0.28)}"/><stop offset="0.6" stop-color="{c}"/>'
                          f'<stop offset="1" stop-color="{shade(c, -0.28)}"/></radialGradient>')
        return f'url(#{key})'


def save(name, s, body, px=128, stroke=2.0):
    pathlib.Path(f'art/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{px}" viewBox="0 0 64 64">'
        f'<defs>{"".join(s.defs.values())}</defs>'
        f'<g stroke="{O}" stroke-width="{stroke}" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>')


def path(d, fill='none', extra=''):
    return f'<path d="{d}" fill="{fill}" {extra}/>'


def ell(cx, cy, rx, ry, fill, extra=''):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" {extra}/>'


def rod(d, color, w):
    """Tyč s obrysem."""
    return (f'<path d="{d}" fill="none" stroke="{O}" stroke-width="{w + 3}"/>'
            f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}"/>')


def line(d, w=1.0, color=O):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}"/>'


def poly(pts, fill):
    return path('M' + ' L'.join(f'{x} {y}' for x, y in pts) + ' Z', fill)


# ---------- postava shora ----------
def head(s, hat, color, x=30, y=32):
    # Shora je vidět temeno, po stranách uši a vpředu špička nosu.
    face = ell(x + 8.6, y, 2.4, 2.0, SKIN, 'stroke-width="1.4"')
    ears = ell(x, y - 8.6, 2.2, 1.8, SKIN, 'stroke-width="1.4"') + ell(x, y + 8.6, 2.2, 1.8, SKIN, 'stroke-width="1.4"')
    if hat == 'helmet':
        return (face + ell(x, y, 10, 10, s.grad(BRONZE)) + ell(x, y, 7, 7, 'none', f'stroke="{shade(BRONZE, -0.3)}" stroke-width="1.2"')
                + rod(f'M{x-10} {y} L{x+9} {y}', '#a2432f', 2.6))
    if hat == 'cap':
        return (face + ears + ell(x, y, 8.8, 8.8, s.grad('#8a5a34'))
                + line(f'M{x-8} {y} L{x+8} {y} M{x} {y-8} L{x} {y+8}', 1.0, shade('#8a5a34', -0.45)) + ell(x, y, 1.8, 1.8, '#c9a06a', 'stroke="none"'))
    strands = ''.join(line(f'M{x-1} {y} q{dx/2+1} {dy/2} {dx} {dy}', 1.0, shade(color, -0.45))
                      for dx, dy in ((7, -3), (7, 3), (2, -7), (2, 7), (-6, -5), (-6, 5), (-8, 0)))
    return face + ears + ell(x, y, 8.6, 8.6, s.grad(color)) + strands


def man(s, tunic, weapon='', hat='hair', hair='#5a3a1e', hands=((44, 23), (44, 41)), extra='', fur=False):
    (ax, ay), (bx, by) = hands
    body = ell(41, 25, 6, 3.6, DARK) + ell(18, 39, 6, 3.6, DARK)
    body += rod(f'M29 17 Q38 14 {ax} {ay}', shade(tunic, -0.12), 6.5) + rod(f'M29 47 Q38 50 {bx} {by}', shade(tunic, -0.12), 6.5)
    body += path('M28 12 Q39 13 40 24 Q42 32 40 40 Q39 51 28 52 Q18 51 19 40 Q17 32 19 24 Q18 13 28 12 Z', s.grad(tunic))
    body += line('M25 15 Q30 20 37 18 M25 49 Q30 44 37 46', 1.4, shade(tunic, -0.4))
    if fur:
        body += ''.join(ell(x, y, 1.8, 1.4, shade(tunic, -0.45), 'stroke="none"') for x, y in ((24, 18), (22, 40), (27, 47), (35, 18), (33, 45), (21, 28)))
    body += extra + weapon
    body += ell(ax, ay, 3.6, 3.6, SKIN) + ell(bx, by, 3.6, 3.6, SKIN)
    return body + head(s, hat, hair)


def stone_head(s, pts):
    return poly(pts, s.grad(STONE))


def blade(s, color, pts):
    return poly(pts, s.grad(color))


def unit(name, tunic, make, **kw):
    s = Svg()
    weapon = make(s)
    save(name, s, man(s, tunic, weapon, **kw))


unit('club', '#a86a3a', lambda s: path('M41 41 L58 20 Q63 16 63 23 Q63 30 56 31 L46 45 Z', s.grad('#96622f')) + ell(58, 24, 1.3, 1.3, DARK), fur=True, hair='#3b2414')
unit('axe', '#8f6a44', lambda s: rod('M38 46 L55 22', WOOD, 3.5) + stone_head(s, [(48, 18), (59, 13), (62, 27), (55, 28)]), fur=True, hair='#2e2018')
unit('spear', '#9a4f3a', lambda s: rod('M16 47 L56 36', WOOD, 3) + stone_head(s, [(54, 32), (64, 34), (55, 40)]), hat='cap', hands=((42, 24), (40, 40)))
unit('dagger', '#8a3434', lambda s: blade(s, BRONZE, [(45, 38), (61, 36), (63, 40), (46, 44)]) + rod('M45 36 L45 46', DARK, 2.5), hat='cap',
     extra=ell(40, 16, 7, 7, '#8a5a34') + ell(40, 16, 2.5, 2.5, BRONZE))
unit('sword', '#7a2a30', lambda s: blade(s, BRONZE, [(45, 37), (61, 32), (64, 35), (62, 39), (46, 44)]) + line('M47 40 L60 36', 1.0, shade(BRONZE, -0.4)) + rod('M44 35 L46 47', DARK, 3), hat='helmet',
     extra=ell(41, 14, 9, 9, '#a2432f') + ell(41, 14, 6, 6, '#c9a06a') + ell(41, 14, 2.6, 2.6, BRONZE))
unit('stone', '#4f7a9a', lambda s: stone_head(s, [(43, 36), (50, 34), (54, 40), (50, 47), (43, 45)]), hair='#c98a2e', hands=((43, 22), (45, 43)))
unit('sling', '#5f7f4a', lambda s: line('M44 41 Q56 56 41 58 M44 41 Q62 50 41 58', 1.6, '#e0c9a0') + stone_head(s, [(36, 55), (43, 54), (45, 60), (38, 62)]), hair='#7a3d1e', hands=((43, 22), (45, 41)))
unit('atlatl', '#8a6a3a', lambda s: rod('M12 46 L58 44', WOOD, 2.6) + stone_head(s, [(56, 40), (64, 44), (56, 48)]) + rod('M24 48 L44 46', HIDE, 3.5) + poly([(12, 42), (17, 46), (12, 50)], '#d8d0c0'), hat='cap', hands=((42, 22), (38, 46)))
unit('bow', '#3f6b3f', lambda s: rod('M40 10 Q62 32 40 54', '#8a5a2b', 3.2) + line('M40 10 L32 33 L40 54', 1.0, '#eee6d0') + line('M32 33 L60 32', 2.0, WOOD) + poly([(58, 29), (64, 32), (58, 35)], STONE),
     hair='#c9672a', hands=((50, 31), (34, 35)), extra=path('M8 40 L24 48 L21 54 L6 46 Z', '#7a4a28') + line('M7 45 L3 43 M8 48 L4 47', 1.6, '#d8d0c0'))
unit('crossbow', '#6a4f7a', lambda s: path('M30 29 L58 29 L58 36 L30 36 Z', s.grad('#8a5a2b')) + rod('M48 12 Q62 32 48 53', '#5b5b58', 3.6) + line('M48 12 L38 32 L48 53', 1.2, '#eee6d0') + poly([(57, 29), (64, 32), (57, 35)], STONE), hat='helmet', hands=((48, 26), (36, 38)))

# ---------- zvířata shora ----------
def leg(color, hip, paw):
    (hx, hy), (px, py) = hip, paw
    return rod(f'M{hx} {hy} L{px:.1f} {py}', shade(color, -0.15), 3.6) + ell(f'{px:.1f}', py, 3.8, 3.0, shade(color, -0.3))


def wave(p, shift=0.0):
    return math.sin((p + shift) * math.tau)


def wolf(p):
    """Trysk: přední a zadní pár nohou se natahují proti sobě. p = fáze kroku 0-1, None = stoj."""
    s = Svg()
    c = '#8d9097'
    move = lambda shift, k: 0.0 if p is None else wave(p, shift) * k
    sway, bob = move(0.25, 5.0), move(0.1, 1.6)
    body = path(f'M17 28 Q4 {25 + sway:.1f} 2 {32 + sway:.1f} Q6 {37 + sway:.1f} 18 36 Z', s.grad('#767980'))
    for side, y_hip, y_paw, lag in ((0, 25, 17, 0.0), (1, 39, 47, 0.09)):
        body += leg(c, (21, y_hip), (18 + move(0.55 + lag, 8.0), y_paw))
        body += leg(c, (39, y_hip), (42 + move(lag, 8.0), y_paw))
    body += (path('M14 32 Q15 21 29 23 Q37 19 45 24 Q50 32 45 40 Q37 45 29 41 Q15 43 14 32 Z', s.grad(c))
             + line('M18 32 Q30 29 42 32', 3.0, shade(c, -0.3)))
    face = (path('M42 24 L45 16 L51 25 Z', s.grad(c)) + path('M42 40 L45 48 L51 39 Z', s.grad(c))
            + path('M42 26 Q52 23 55 28 L63 30 Q65 32 63 34 L55 36 Q52 41 42 38 Q39 32 42 26 Z', s.grad(c))
            + ell(54, 28.5, 1.4, 1.4, '#ffd34d', 'stroke="none"') + ell(54, 35.5, 1.4, 1.4, '#ffd34d', 'stroke="none"') + ell(62.5, 32, 2, 2, O))
    return s, body + f'<g transform="translate({bob:.1f} 0)">{face}</g>'


def boar(p):
    """Klus: nohy se střídají křížem."""
    s = Svg()
    c = '#80563b'
    move = lambda shift, k: 0.0 if p is None else wave(p, shift) * k
    sway, bob = move(0.0, 3.0), move(0.0, 1.2)
    body = line(f'M10 32 Q2 {30 + sway:.1f} 4 {24 + sway * 1.6:.1f}', 2.5)
    for x_hip, y_hip, y_paw, shift in ((20, 22, 11, 0.0), (20, 42, 53, 0.5), (38, 22, 12, 0.5), (38, 42, 52, 0.0)):
        body += leg(c, (x_hip, y_hip), (x_hip + move(shift, 8.5), y_paw))
    body += (path('M8 32 Q9 17 27 17 Q42 16 47 24 Q52 32 47 40 Q42 48 27 47 Q9 47 8 32 Z', s.grad(c))
             + path('M12 32 L18 28 L20 31 L25 27 L28 31 L34 27 L36 31 L42 29 L44 32 L42 35 L36 33 L34 37 L28 33 L25 37 L20 33 L18 36 Z', '#3f2a1c'))
    face = (path('M42 23 L43 14 L50 22 Z', s.grad(c)) + path('M42 41 L43 50 L50 42 Z', s.grad(c))
            + path('M43 23 Q55 22 61 28 L61 36 Q55 42 43 41 Q39 32 43 23 Z', s.grad('#73492f'))
            + ell(60, 32, 3.5, 5, '#d79a86') + ell(61, 30, 0.9, 1.1, O) + ell(61, 34, 0.9, 1.1, O)
            + line('M52 24 Q62 18 63 25', 2.6, '#f4ecd8') + line('M52 40 Q62 46 63 39', 2.6, '#f4ecd8')
            + ell(51, 27, 1.5, 1.5, O) + ell(51, 37, 1.5, 1.5, O))
    return s, body + f'<g transform="translate({bob:.1f} 0)">{face}</g>'


for name, make in (('wolf', wolf), ('boar', boar)):
    save(name, *make(None))
    for i in range(6):
        save(f'{name}_{i}', *make(i / 6))

# ---------- past a tábor shora ----------
s = Svg()
body = ell(32, 32, 27, 27, s.grad('#8a6a44')) + ell(32, 32, 21, 21, '#4a3422', 'stroke="none"')
for x, y in ((32, 17), (45, 25), (44, 41), (31, 48), (19, 40), (19, 24), (32, 32)):
    body += ell(x, y, 6.5, 6.5, s.grad(WOOD)) + ell(x - 1, y - 1, 2.6, 2.6, '#f0d9ac', 'stroke="none"') + ell(x - 1, y - 1, 0.9, 0.9, O, 'stroke="none"')
save('stakes', s, body)
s = Svg()
save('stake', s, ell(36, 34, 17, 14, s.grad('#8a6a44'), 'stroke="none"') + ell(37, 34, 9, 8, '#4a3422', 'stroke="none"')
     + path('M36 25 L14 32 L36 41 Z', s.grad(WOOD)) + path('M22 29.5 L14 32 L22 36 Z', '#f0d9ac') + ell(36, 33, 5, 8, s.grad('#c99a5c')) + ell(36, 33, 2, 4, 'none', f'stroke="{DARK}" stroke-width="1"'))
s = Svg()
body = path('M10 22 Q16 6 32 10 Q46 4 54 18 Q64 30 55 42 Q56 58 38 55 Q26 64 15 52 Q2 46 8 34 Q4 26 10 22 Z', s.grad('#5f4326'), f'stroke="#3d2a16" stroke-width="1.5"')
body += ''.join(ell(x, y, rx, ry, '#8a6b45', 'stroke="none" opacity="0.8"') for x, y, rx, ry in ((22, 20, 7, 3), (42, 36, 9, 4), (24, 44, 6, 2.5), (44, 17, 4, 2)))
body += ''.join(ell(x, y, r, r, '#3d2a16', 'stroke="none"') for x, y, r in ((30, 28, 3), (17, 34, 2), (46, 47, 2.5), (35, 49, 1.6), (50, 27, 1.8)))
body += ell(29, 27, 1, 0.8, '#d8c6a0', 'stroke="none"') + ell(45.3, 46, 0.9, 0.7, '#d8c6a0', 'stroke="none"')
save('mud', s, body)
s = Svg()
body = poly([(20, 4), (44, 4), (58, 20), (58, 42), (44, 58), (20, 58), (6, 42), (6, 20)], s.grad(HIDE))
body += ''.join(line(f'M32 31 L{x} {y}', 1.3, shade(HIDE, -0.45)) for x, y in ((20, 4), (44, 4), (58, 20), (58, 42), (44, 58), (20, 58), (6, 42), (6, 20)))
body += path('M6 24 L18 31 L6 38 Z', '#3a281a') + ell(32, 31, 4.5, 4.5, '#3a281a') + rod('M28 27 L37 36 M37 27 L28 36', DARK, 1.6)
save('camp', s, body, px=192)

# ---------- stroje shora (zatím jen návrh) ----------
def crew(s, tunic, x, y, k=0.55, **kw):
    return f'<g transform="translate({x} {y}) scale({k})">{man(s, tunic, **kw)}</g>'


s = Svg()
save('gastraphetes', s, man(s, '#6a5a3a', path('M32 29 L60 29 L60 35 L32 35 Z', s.grad(WOOD)) + path('M30 24 L35 24 L35 40 L30 40 Z', s.grad(DARK))
     + rod('M46 4 Q66 32 46 60', '#8a5a2b', 4.5) + line('M46 4 L38 32 L46 60', 1.2, '#eee6d0') + poly([(56, 27), (64, 32), (56, 37)], STONE), hat='cap', hands=((47, 25), (44, 39))), px=192)
s = Svg()
save('oxybeles', s, rod('M38 32 L22 12 M38 32 L22 52 M38 32 L60 32', DARK, 3)
     + path('M14 28 L58 28 L58 36 L14 36 Z', s.grad(WOOD)) + rod('M42 3 Q66 32 42 61', '#8a5a2b', 4.5) + line('M42 3 L22 32 L42 61', 1.2, '#eee6d0')
     + poly([(55, 28), (64, 32), (55, 36)], BRONZE) + ell(17, 32, 4, 4, DARK) + crew(s, '#4a6a6a', -4, 15, hair='#7a3d1e'), px=192)
s = Svg()
save('balista', s, path('M8 27 L58 27 L58 37 L8 37 Z', s.grad(WOOD)) + path('M36 8 L48 8 L48 26 L36 26 Z', s.grad(HIDE)) + path('M36 38 L48 38 L48 56 L36 56 Z', s.grad(HIDE))
     + ell(42, 17, 4, 6, s.grad('#8a5a2b')) + ell(42, 47, 4, 6, s.grad('#8a5a2b')) + line('M38 12 L46 12 M38 22 L46 22 M38 42 L46 42 M38 52 L46 52', 1.6)
     + rod('M42 16 Q30 12 24 2', DARK, 4) + rod('M42 48 Q30 52 24 62', DARK, 4) + line('M24 2 L16 32 L24 62', 1.4, '#eee6d0')
     + path('M16 30.5 L62 30.5 L62 33.5 L16 33.5 Z', '#8a8a84') + poly([(56, 27), (64, 32), (56, 37)], STONE) + crew(s, '#7a4a3a', -6, 14, hat='helmet'), px=192)
LEATHER_TOP = '#8a5a34'


# ---------- kamenomety ----------
def boulder(s, x, y, r):
    pts = ((-1.0, -0.15), (-0.6, -0.85), (0.2, -1.0), (0.85, -0.55), (1.0, 0.25), (0.45, 0.95), (-0.5, 0.85))
    facet = ((-0.55, -0.65), (0.15, -0.75), (0.35, -0.2), (-0.35, -0.05))
    at = lambda list_: 'M' + ' L'.join(f'{x + px * r:.1f} {y + py * r:.1f}' for px, py in list_) + ' Z'
    return path(at(pts), s.grad(STONE), 'stroke-width="1.2" stroke-linejoin="round"') + path(at(facet), '#c6c6bf', 'stroke="none"')


def iron(spots, w=2.4):
    return ''.join(line(f'M{x} {y} l0 {h}', w, '#55524c') + ell(x, y + h / 2, 0.6, 0.6, '#c9c6bd', 'stroke="none"') for x, y, h in spots)


def catapult_small(name, thrown):
    s = Svg()
    body = ell(32, 33, 25, 19, '#000', 'opacity="0.2" stroke="none"')
    body += path('M10 18 L52 18 L52 24 L10 24 Z M10 40 L52 40 L52 46 L10 46 Z', s.grad(WOOD)) + path('M14 22 L20 22 L20 42 L14 42 Z M40 22 L46 22 L46 42 L40 42 Z', s.grad('#96622f'))
    body += ell(36, 21, 4, 4, s.grad(HIDE)) + ell(36, 43, 4, 4, s.grad(HIDE)) + rod('M36 21 L36 43', '#c9a06a', 3)
    if thrown:
        body += rod('M34 32 L54 32', '#b0773c', 4.5) + ell(56, 32, 7, 6.5, s.grad('#96622f')) + ell(56, 32, 4, 3.6, '#4a3020', 'stroke="none"')
        body += line('M50 20 Q62 24 64 30 M50 44 Q62 40 64 34', 1.2, '#f2ead6')
    else:
        body += rod('M38 32 L14 32', '#b0773c', 4.5) + ell(12, 32, 8, 7.5, s.grad('#96622f')) + boulder(s, 12, 32, 5)
    body += line('M20 32 L14 52', 1.0, '#e0c9a0') + crew(s, '#4a5a7a', -3, 34, k=0.42, hat='cap')
    save(name, s, body, px=256)


def catapult_heavy(name, thrown):
    s = Svg()
    wheels = ''.join(path(f'M{x} {y} h14 q3 0 3 3 v3 q0 3 -3 3 h-14 q-3 0 -3 -3 v-3 q0 -3 3 -3 Z', s.grad(DARK)) for x, y in ((11, 4), (43, 4), (11, 51), (43, 51)))
    body = ell(32, 34, 30, 24, '#000', 'opacity="0.2" stroke="none"') + wheels
    body += path('M6 12 L60 12 L60 19 L6 19 Z M6 45 L60 45 L60 52 L6 52 Z', s.grad(WOOD)) + path('M12 16 L20 16 L20 48 L12 48 Z M46 16 L54 16 L54 48 L46 48 Z', s.grad('#96622f'))
    body += iron(((10, 12, 7), (56, 12, 7), (10, 45, 7), (56, 45, 7)))
    body += ell(36, 17, 5, 5, s.grad(HIDE)) + ell(36, 47, 5, 5, s.grad(HIDE)) + rod('M36 18 L36 46', '#c9a06a', 4.5)
    if thrown:
        body += rod('M30 32 L52 32', DARK, 5.5) + ell(54, 32, 9.5, 9.5, s.grad(DARK)) + ell(54, 32, 6.5, 6.5, '#2b1d12')
        body += line('M46 16 Q62 22 64 30 M46 48 Q62 42 64 34', 1.4, '#f2ead6')
    else:
        body += rod('M42 32 L18 32', DARK, 5.5) + ell(16, 32, 10, 10, s.grad(DARK)) + boulder(s, 16, 32, 7)
    body += iron(((28, 29, 6),)) + crew(s, '#7a4a3a', -5, 36, k=0.4, hat='helmet') + crew(s, '#5f7f4a', -5, 1, k=0.4, hat='cap')
    save(name, s, body, px=256)


def trebuchet(name, thrown):
    "Velký trebuchet se závažím: nabitý má kámen vzadu, po hodu rameno míří dopředu."
    s = Svg()
    body = ell(32, 34, 31, 27, '#000', 'opacity="0.22" stroke="none"')
    # mohutný rám s kováním
    body += path('M3 11 L61 11 L61 17 L3 17 Z M3 47 L61 47 L61 53 L3 53 Z', s.grad('#7a5230'))
    body += path('M6 15 L11 15 L11 49 L6 49 Z M53 15 L58 15 L58 49 L53 49 Z', s.grad('#96622f'))
    body += rod('M12 15 L30 25 M52 15 L34 25 M12 49 L30 39 M52 49 L34 39', '#96622f', 2.6)
    body += iron(((5, 11, 6), (20, 11, 6), (44, 11, 6), (59, 11, 6), (5, 47, 6), (20, 47, 6), (44, 47, 6), (59, 47, 6)), 2.0)
    # hromada kamenů a navijáky
    body += boulder(s, 14, 56.5, 3.6) + boulder(s, 20.5, 58, 3.2) + boulder(s, 17.5, 53.5, 3.0)
    for y in (7, 57):
        if y == 57:
            x = 46
        else:
            x = 18
        body += ell(x, y, 6, 6, s.grad('#8a5a2b')) + ell(x, y, 3.6, 3.6, '#4a3020') + line(f'M{x-6} {y} L{x+6} {y} M{x} {y-6} L{x} {y+6} M{x-4} {y-4} L{x+4} {y+4} M{x-4} {y+4} L{x+4} {y-4}', 0.9, '#c9a06a')
    if thrown:
        # závaží dopadlo dozadu, rameno vystřelilo dopředu, prak plácl před stroj
        body += path('M5 21 L23 21 L23 43 L5 43 Z', s.grad('#5e3d22')) + boulder(s, 10, 26, 4) + boulder(s, 17, 37, 4.4) + boulder(s, 11, 36, 3.4) + boulder(s, 18, 27, 3.6)
        body += iron(((8, 21, 22), (20, 21, 22)), 2.2)
        body += path('M18 28 L56 30.5 L56 33.5 L18 36 Z', s.grad('#b0773c'))
        body += line('M56 32 Q66 18 60 6 M56 32 Q68 22 63 8', 1.2, '#e0c9a0') + ell(60, 6.5, 3.2, 2.4, s.grad(LEATHER_TOP))
        body += line('M44 14 Q62 22 63 40 M40 20 Q52 26 54 38', 1.3, '#f2ead6')
    else:
        body += path('M8 30 L44 28 L44 36 L8 34 Z', s.grad('#b0773c'))
        body += path('M41 20 L60 20 L60 44 L41 44 Z', s.grad('#5e3d22')) + boulder(s, 46, 26, 4.4) + boulder(s, 54, 29, 3.8) + boulder(s, 47, 37, 3.8) + boulder(s, 54, 38, 4.4) + boulder(s, 50.5, 32.5, 3.2)
        body += iron(((44, 20, 24), (57, 20, 24)), 2.2)
        # prak s balvanem vzadu
        body += line('M9 32 Q2 20 4 30 M9 32 Q2 44 4 34', 1.2, '#e0c9a0') + ell(8, 32, 9.5, 9, s.grad(LEATHER_TOP)) + boulder(s, 8, 32, 7)
    # sloupy s osou a praporky
    body += path('M27 8 L37 8 L37 22 L27 22 Z M27 42 L37 42 L37 56 L27 56 Z', s.grad('#6a4526')) + rod('M32 19 L32 45', '#9a9a94', 3)
    body += ell(32, 14, 3, 3, '#55524c') + ell(32, 50, 3, 3, '#55524c')
    body += line('M16 32 L40 32', 0.8, '#5a3a20') + iron(((24, 29.6, 5), (38, 29, 6)), 1.8)
    for y, d in ((13, -1), (51, 1)):
        body += line(f'M32 {y} L32 {y + d * 2}', 1.6, DARK) + path(f'M32 {y - 4} Q24 {y - 6} 18 {y - 2} L22 {y} L18 {y + 3} Q25 {y + 1} 32 {y + 3} Z', s.grad('#c8323c'), 'stroke-width="0.9"')
    body += crew(s, '#4a5a7a', 31, -3, k=0.34, hat='helmet') + crew(s, '#7a4a3a', 0, 44, k=0.34, hat='cap') + crew(s, '#5f7f4a', 44, 40, k=0.34, hat='cap')
    save(name, s, body, px=512, stroke=1.0)


for suffix, thrown in (('', False), ('_throw', True)):
    catapult_small('catapult_small' + suffix, thrown)
    catapult_heavy('catapult' + suffix, thrown)

# ---------- EM (šikmo shora) ----------
def shadow(cx, cy, rx, ry):
    return ell(cx, cy, rx, ry, '#000', 'opacity="0.28" stroke="none"')


LEATHER = '#5e3a20'


# ---------- osadníci: realistické postavy (návrh A) ----------
EDGE = '#33251a'


def mix(a, b, k):
    return '#%02x%02x%02x' % tuple(round(int(a[i:i + 2], 16) * (1 - k) + int(b[i:i + 2], 16) * k) for i in (1, 3, 5))


def lit(s, c, k=0.15):
    """Světlo zleva, stín vpravo."""
    key = f'l{c[1:]}{int(k * 100)}'
    s.defs[key] = (f'<linearGradient id="{key}" x1="0" y1="0" x2="1" y2="0.35">'
                   f'<stop offset="0" stop-color="{shade(c, k)}"/><stop offset="0.45" stop-color="{c}"/>'
                   f'<stop offset="1" stop-color="{shade(c, -k * 1.6)}"/></linearGradient>')
    return f'url(#{key})'


def form(s, d, c, w=0.55):
    return path(d, lit(s, c), f'stroke="{EDGE}" stroke-width="{w}"')


def thin(d, color, w=0.6, o=1.0):
    return path(d, 'none', f'stroke="{color}" stroke-width="{w}" opacity="{o}"')


def dot(x, y, rx, ry, color, w=0.0):
    edge = f'stroke="{EDGE}" stroke-width="{w}"' if w else 'stroke="none"'
    return ell(f'{x:.2f}', f'{y:.2f}', rx, ry, color, edge)


def limb(s, pts, widths, c):
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        (ax, ay), (bx, by) = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        dx, dy = bx - ax, by - ay
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n * widths[i] / 2, dx / n * widths[i] / 2
        left.append((x + nx, y + ny))
        right.append((x - nx, y - ny))
    return form(s, 'M' + ' L'.join(f'{x:.2f} {y:.2f}' for x, y in left + right[::-1]) + ' Z', c)


# ---------- nástroje (x, y = ruka, která je drží) ----------
def haft(d, w=1.7, color='#8a6236'):
    return (path(d, 'none', f'stroke="{EDGE}" stroke-width="{w + 0.9}"') + path(d, 'none', f'stroke="{color}" stroke-width="{w}"')
            + path(d, 'none', f'stroke="{shade(color, 0.3)}" stroke-width="{w * 0.3}" opacity="0.8"'))


def lashing(x, y, n=4, w=2.6):
    """Kožené ovázání."""
    return ''.join(thin(f'M{x - w / 2:.1f} {y + i * 1.1:.1f} l{w} 0.8', '#d9bd8a', 0.55) for i in range(n))


def axe(s, x, y):
    """Kamenná sekera: broušená hlava přivázaná řemenem."""
    return (haft(f'M{x - 1.2} {y + 7} Q{x - 0.2} {y - 3} {x + 2.2} {y - 17.5}')
            + form(s, f'M{x + 1.4} {y - 16.6} L{x - 1.6} {y - 15.2} L{x - 1.3} {y - 12.6} L{x + 1.2} {y - 11.8} Z', '#77776f')
            + form(s, f'M{x + 1.6} {y - 17} L{x + 5.6} {y - 18.2} Q{x + 10.2} {y - 16} {x + 9.4} {y - 9.6} Q{x + 6.4} {y - 12.2} {x + 1.2} {y - 11.6} Z', '#9b9c94')
            + thin(f'M{x + 8.4} {y - 16.2} Q{x + 9.4} {y - 13} {x + 9} {y - 10.6}', '#e6e6dc', 0.8)
            + thin(f'M{x + 3.4} {y - 15.6} l2.6 -0.6 M{x + 4} {y - 13.4} l2 0.2', '#66665f', 0.45)
            + lashing(x + 1.5, y - 16.4, 5, 3.0) + lashing(x - 0.6, y - 1.6, 4, 2.4))


def mallet(s, x, y):
    """Dřevěná palice se dvěma obručemi."""
    head = (form(s, 'M-5.6 -3.4 Q0 -4.6 5.6 -3.4 Q7 0 5.6 3.4 Q0 4.6 -5.6 3.4 Q-7 0 -5.6 -3.4 Z', '#9a6c3c')
            + dot(-5.7, 0, 1.3, 3.3, '#c99a62', 0.45) + thin('M-5.7 -1.6 q0.8 1.6 0 3.2', '#7a5230', 0.4)
            + ''.join(form(s, f'M{a} -4 L{a + 1.4} -4.05 L{a + 1.4} 4.05 L{a} 4 Z', '#5d5f60', 0.35) for a in (-3.6, 2.4))
            + thin('M-1.6 -1.8 q1.8 0.8 3.4 0 M-1.4 1.8 q1.6 -0.6 3 0', '#6e4a2a', 0.45))
    return (haft(f'M{x - 0.8} {y + 6} L{x + 1.8} {y - 12}') + f'<g transform="translate({x + 2.1} {y - 14.5}) rotate(9)">{head}</g>'
            + lashing(x - 0.4, y - 1.4, 3, 2.4))


def spade(s, x, y):
    """Dřevěný rýč s okovanou hranou."""
    return (haft(f'M{x} {y - 15} L{x} {y + 11}') + haft(f'M{x - 3} {y - 15.4} L{x + 3} {y - 15.4}', 1.6)
            + form(s, f'M{x - 3.6} {y + 9} Q{x} {y + 8} {x + 3.6} {y + 9} L{x + 3.4} {y + 19} Q{x} {y + 23} {x - 3.4} {y + 19} Z', '#9a6c3c')
            + form(s, f'M{x - 3.45} {y + 17} L{x + 3.45} {y + 17} L{x + 3.4} {y + 19} Q{x} {y + 23} {x - 3.4} {y + 19} Z', '#6f7274', 0.4)
            + thin(f'M{x} {y + 10} L{x} {y + 16}', '#6e4a2a', 0.45))


def basket(s, x, y):
    """Pletený košík s bobulemi."""
    body = (haft(f'M{x - 5.2} {y + 4} Q{x - 4.6} {y - 2.4} {x} {y - 0.8} Q{x + 4.6} {y - 2.4} {x + 5.2} {y + 4}', 0.9, '#7a5a30')
            + ''.join(dot(x + a, y + b, 1.5, 1.5, '#8e2b33', 0.35) + dot(x + a - 0.4, y + b - 0.5, 0.45, 0.4, '#e08890')
                      for a, b in ((-3.6, 3), (-0.8, 2.2), (2.2, 2.8), (4.2, 3.6), (0.8, 3.8), (-2, 4)))
            + dot(x - 4.6, y + 3.4, 1.8, 1.0, '#4d7a3a', 0.3)
            + form(s, f'M{x - 6.4} {y + 4} L{x + 6.4} {y + 4} L{x + 4.8} {y + 11.6} Q{x} {y + 13.4} {x - 4.8} {y + 11.6} Z', '#b08a4e'))
    weave = ''.join(thin(f'M{x - 6 + i * 0.5} {y + 6 + i * 2} Q{x} {y + 7.4 + i * 2} {x + 6 - i * 0.5} {y + 6 + i * 2}', '#6f5128', 0.55) for i in range(3))
    weave += ''.join(thin(f'M{x + a} {y + 4.6} L{x + a * 0.8} {y + 11.8}', '#d8b87a', 0.45, 0.8) for a in (-4, -2, 0, 2, 4))
    return body + weave + haft(f'M{x - 6.4} {y + 4.2} L{x + 6.4} {y + 4.2}', 1.1, '#9a7a44')


def bow(s, x, y):
    """Luk z jednoho kusu dřeva s koženým úchopem."""
    return (thin(f'M{x - 1} {y - 19} L{x - 1} {y + 19}', '#e9e2cc', 0.5)
            + haft(f'M{x - 1} {y - 19} Q{x + 5.6} {y - 14} {x + 3.6} {y - 7} Q{x + 1.2} {y - 2} {x + 1.2} {y} Q{x + 1.2} {y + 2} {x + 3.6} {y + 7} Q{x + 5.6} {y + 14} {x - 1} {y + 19}', 1.5)
            + lashing(x + 1.1, y - 2.4, 4, 2.6))


def quiver(s):
    """Toulec na zádech (kreslí se za postavou)."""
    arrows = ''.join(haft(f'M{x} 19 L{x - 3.4} {top}', 0.6, '#a98a5a')
                     + form(s, f'M{x - 3.4} {top} l-1.8 0.6 l0.4 4.4 l1.8 -1.2 Z', '#cfc7b4', 0.35)
                     + form(s, f'M{x - 3.4} {top} l1.8 -0.4 l1.4 4 l-1.6 -0.4 Z', '#a9a292', 0.35)
                     for x, top in ((23, 6), (25.4, 5), (27.6, 7)))
    return (arrows + form(s, 'M19.6 17.6 L27.6 15.4 L34.4 34.6 L28.6 37 Z', '#77502f')
            + thin('M20.6 20 L28.4 17.8 M26.6 32.8 L33.4 30.4', '#d9bd8a', 0.8))


def bow_saw(s, x, y):
    """Rámová pila: dvě ramena, rozpěra, stáčená šňůra a ozubený list."""
    teeth = 'M' + f'{x} {y + 4.4} ' + ' '.join(f'L{x + i * 1.6 + 0.8:.1f} {y + 6 + i * 0.22:.1f} L{x + i * 1.6 + 1.6:.1f} {y + 4.6 + i * 0.22:.1f}' for i in range(10))
    return (thin(f'M{x - 0.6} {y - 6.6} L{x + 16.6} {y - 4.4}', '#d9c9a0', 0.9) + thin(f'M{x - 0.6} {y - 6} L{x + 16.6} {y - 5}', '#a8946c', 0.7)
            + haft(f'M{x - 0.8} {y - 7.6} Q{x + 1.8} {y - 1} {x} {y + 4.4}') + haft(f'M{x + 16.8} {y - 5.6} Q{x + 14.2} {y + 1} {x + 16} {y + 6.6}')
            + haft(f'M{x + 0.8} {y - 1.4} L{x + 15} {y + 0.4}', 1.2, '#6f4c2a')
            + path(f'M{x} {y + 2.8} L{x + 16} {y + 5} L{x + 16} {y + 6.8} L{x} {y + 4.6} Z', '#c3c8cc', f'stroke="{EDGE}" stroke-width="0.35"')
            + thin(teeth, '#4d4a44', 0.4))


def settler(name, fur='#96653a', hair='#3f2714', tool=axe, female=False, beard=True, band='#a2432f', back=None, cloak=None, pose=None):
    """Osadník šikmo shora. tool se drží v pravé ruce, back se kreslí za zády."""
    s = Svg()
    # Póza: natočení nohou a paží ve stupních, "dip" = předklon.
    pose = pose or {}

    def turn(part, angle, cx, cy):
        return f'<g transform="rotate({angle:.1f} {cx} {cy})">{part}</g>' if angle else part

    skin, boot = '#cf9c74', '#5c4028'
    cloth = mix(fur, '#7d6a52', 0.28)
    head_y, hr = 10.5, 3.9
    ry = hr * 1.22
    sy = head_y + ry + 3.2
    wy = sy + 11.5
    hipy = wy + 2.5
    sh, hip = (6.0, 5.4) if female else (7.6, 4.8)
    hem = 47 if female else 41

    low = dot(32, 59.5, 11.5, 2.3, '#000').replace('stroke="none"', 'stroke="none" opacity="0.24"')
    if back:
        low += back(s)
    if cloak:
        low += form(s, f'M{32 - sh} {sy} Q32 {sy - 2.6} {32 + sh} {sy} Q{32 + sh + 4} 34 {32 + sh + 3} 50 Q32 54 {32 - sh - 3} 50 Q{32 - sh - 4} 34 {32 - sh} {sy} Z', mix(cloak, '#6a5c48', 0.25))
    # nohy s ovinkami a botami
    body = low
    for side, key in ((-1, 'll'), (1, 'rl')):
        x0, x1, x2 = 32 + side * hip * 0.55, 32 + side * hip * 0.62, 32 + side * hip * 0.68
        knee = hipy + (57 - hipy) * 0.5
        part = limb(s, [(x0, hipy), (x1, knee), (x1 + side * 0.2, knee + 3), (x2, 56.5)], [4.9, 3.2, 3.7, 2.2], skin)
        part += form(s, f'M{x2 - 1.5} 53.5 L{x2 + 1.5} 53.5 L{x2 + 1.7 + side * 0.5} 58 Q{x2 + side * 2.6} 60 {x2 + side * 0.6} 60.2 L{x2 - 1.9 + side * 0.4} 59.8 Q{x2 - 2} 57 {x2 - 1.5} 53.5 Z', boot)
        part += ''.join(thin(f'M{x1 - 1.7} {yy} L{x1 + 1.7} {yy + 1.2}', '#d2bd98', 0.55, 0.85) for yy in (knee + 4, knee + 6.3, knee + 8.6))
        body += turn(part, pose.get(key, 0) * 0.6, round(x0, 2), round(hipy, 2))
    upper = len(body)
    if female:
        body += form(s, f'M{32 - hr - 0.6} {head_y - 1} Q{32 - hr - 2.2} {head_y + 9} {32 - hr - 0.8} {sy + 6} L{32 + hr + 0.8} {sy + 6} Q{32 + hr + 2.2} {head_y + 9} {32 + hr + 0.6} {head_y - 1} Z', hair)

    # paže (pod trupem, ať ramena sedí); ruce a nástroj přijdou až nad trup
    held = ''
    for side, key in ((-1, 'la'), (1, 'ra')):
        shx = 32 + side * (sh - 0.9)
        busy = tool is not None and side == 1
        if busy:
            pts = [(shx, sy + 1.6), (shx + 3.0, sy + 8.4), (shx + 5.4, sy + 13.4)]
        else:
            pts = [(shx, sy + 1.6), (shx + side * 1.7, sy + 9.4), (shx + side * 1.9, sy + 17)]
        angle = pose.get(key, 0)
        px, py = round(shx, 2), round(sy + 1.6, 2)
        body += turn(limb(s, pts, [3.9, 2.8, 1.9], skin), angle, px, py)
        hx, hy = pts[2]
        gear = tool(s, round(hx, 2), round(hy + 0.8, 2)) if busy else ''
        held += turn(gear + dot(hx, hy + 1.0, 1.4, 1.75, skin, 0.45), angle, px, py)

    # krk a trup
    body += form(s, f'M30.2 {head_y + hr} L33.8 {head_y + hr} L34.2 {sy} L29.8 {sy} Z', skin)
    hemw = hip + (2.6 if female else 1.0)
    d = f'M29.8 {sy - 1} Q{32 - sh * 0.7} {sy - 1.2} {32 - sh} {sy + 1.2} L{32 - sh + 1.4} {sy + 5} L{32 - hip * 0.82} {wy} L{32 - hemw} {hem} '
    for i in range(1, 7):
        x = 32 - hemw + 2 * hemw * i / 6
        d += f'L{x - hemw / 6:.2f} {hem + (2.2 if i % 2 else 1.2)} L{x:.2f} {hem - 0.3} '
    d += f'L{32 + hip * 0.82} {wy} L{32 + sh - 1.4} {sy + 5} L{32 + sh} {sy + 1.2} Q{32 + sh * 0.7} {sy - 1.2} 34.2 {sy - 1} Q32 {sy + 2.2} 29.8 {sy - 1} Z'
    body += form(s, d, cloth)
    for a, b, c, e in ((-2.5, sy + 4, -3.2, wy - 1), (2.8, sy + 5, 2.2, wy - 1.5), (-2.0, wy + 4, -3.0, hem - 1), (1.4, wy + 4, 1.8, hem - 0.5), (4.0, wy + 4.5, 4.8, hem - 1)):
        body += thin(f'M{32 + a} {b} Q{32 + (a + c) / 2 + 0.5} {(b + e) / 2} {32 + c} {e}', shade(cloth, -0.45), 0.55, 0.7)
    for i in range(46):
        x, y = 32 - hip + (i * 7.3) % (2 * hip), sy + 3 + (i * 5.1) % (hem - sy - 4)
        body += thin(f'M{x:.1f} {y:.1f} l{0.3 if i % 2 else -0.3} 1.3', shade(cloth, -0.5 if i % 3 else 0.3), 0.4, 0.8)
    body += form(s, f'M{32 - sh} {sy + 1.2} Q{32 - sh + 1} {sy - 2} 30.5 {sy - 0.6} L{32 + hip * 0.82} {wy - 1} L{32 + hip * 0.5} {wy} L{32 - sh + 2} {sy + 4.5} Z', shade(cloth, -0.22))
    # opasek a váček
    body += form(s, f'M{32 - hip * 0.86} {wy - 1.2} L{32 + hip * 0.86} {wy - 1.2} L{32 + hip * 0.9} {wy + 1} L{32 - hip * 0.9} {wy + 1} Z', '#5a3d26')
    body += form(s, f'M30.9 {wy - 1.3} L33.1 {wy - 1.3} L33.1 {wy + 1.1} L30.9 {wy + 1.1} Z', '#b8a27a', 0.3)
    body += form(s, f'M{32 + hip * 0.35} {wy + 1} l3 0 q0.8 3.4 -1.4 4.2 q-2.3 -0.3 -1.6 -4.2 Z', '#8a6438', 0.4)
    body += held

    # hlava
    body += form(s, f'M32 {head_y - ry} C{32 + hr * 1.1} {head_y - ry} {32 + hr * 1.15} {head_y} {32 + hr * 0.82} {head_y + ry * 0.55} Q{32 + hr * 0.45} {head_y + ry} 32 {head_y + ry} Q{32 - hr * 0.45} {head_y + ry} {32 - hr * 0.82} {head_y + ry * 0.55} C{32 - hr * 1.15} {head_y} {32 - hr * 1.1} {head_y - ry} 32 {head_y - ry} Z', skin)
    for side in (-1, 1):
        body += dot(32 + side * hr * 1.02, head_y + 0.3, 0.7, 1.2, skin, 0.3)
        x = 32 + side * hr * 0.45
        body += thin(f'M{x - 0.9} {head_y - 0.95} Q{x} {head_y - 1.4} {x + 0.9} {head_y - 0.95}', shade(hair, -0.1), 0.55)
        body += dot(x, head_y + 0.1, 0.55, 0.42, '#2a1c12')
    body += thin(f'M32.1 {head_y + 0.2} L32.5 {head_y + 2} L31.5 {head_y + 2.2}', shade(skin, -0.35), 0.45)
    if beard and not female:
        by = head_y + ry * 0.3
        body += form(s, f'M{32 - hr * 0.95} {head_y + 0.6} Q{32 - hr * 0.8} {by + 0.7} 30.6 {by + 0.5} Q32 {by - 0.3} 33.4 {by + 0.5} Q{32 + hr * 0.8} {by + 0.7} {32 + hr * 0.95} {head_y + 0.6} Q{32 + hr * 0.95} {head_y + ry + 1} 32 {head_y + ry + 1.6} Q{32 - hr * 0.95} {head_y + ry + 1} {32 - hr * 0.95} {head_y + 0.6} Z', hair, 0.35)
        body += thin(f'M31.1 {by + 1.2} L32.9 {by + 1.2}', '#c28a74', 0.55)
    else:
        body += thin(f'M31 {head_y + ry * 0.55} Q32 {head_y + ry * 0.68} 33 {head_y + ry * 0.55}', '#9a4f43', 0.65)
    body += form(s, f'M{32 - hr * 1.12} {head_y + 0.6} C{32 - hr * 1.5} {head_y - ry * 1.5} {32 + hr * 1.5} {head_y - ry * 1.5} {32 + hr * 1.12} {head_y + 0.6} Q{32 + hr * 0.95} {head_y - ry * 0.45} {32 + hr * 0.35} {head_y - ry * 0.6} Q{32 - hr * 0.3} {head_y - ry * 0.35} {32 - hr * 0.95} {head_y - ry * 0.45} Z', hair)
    body += ''.join(thin(f'M{32 - hr * 0.8 + i * hr * 0.4:.1f} {head_y - ry * 0.95} q-0.6 1 -0.9 2', shade(hair, 0.25), 0.35, 0.8) for i in range(5))
    body += thin(f'M{32 - hr * 1.05} {head_y - ry * 0.5} Q32 {head_y - ry * 0.72} {32 + hr * 1.05} {head_y - ry * 0.5}', band, 0.9)
    dip = pose.get('dip', 0)
    if dip:
        body = body[:upper] + f'<g transform="translate(0 {dip}) rotate({dip * 1.6} 32 {hipy})">{body[upper:]}</g>'
    save(name, s, body, px=256, stroke=0.55)


POSES = {'': {}, '_w1': {'ll': 20, 'rl': -20, 'la': -16, 'ra': 14}, '_w2': {'ll': -12, 'rl': 12, 'la': 18, 'ra': -16},
         '_a1': {'ra': -40, 'la': 14}, '_a2': {'ra': 30, 'la': -10, 'dip': 2.5},
         '_am': {'ra': -4, 'la': 2, 'dip': 1}}
for suffix, pose in POSES.items():
    settler('man' + suffix, tool=None, pose=pose)
    settler('worker' + suffix, fur='#4d6b34', band='#c9a06a', pose=pose)
    settler('woman' + suffix, fur='#a46a55', hair='#8a4a1e', tool=None, female=True, beard=False, band='#e0c9a0', pose=pose)
    settler('gatherer' + suffix, fur='#c08a3a', hair='#8a4a1e', tool=basket, female=True, beard=False, band='#3f7a4a', pose=pose)
    settler('hunter' + suffix, fur='#5f6a3a', hair='#2a1c10', tool=bow, beard=True, band='#3f6b3f', back=quiver, pose=pose)
    settler('builder' + suffix, fur='#47688c', tool=mallet, band='#e0b64a', pose=pose)
    settler('builder_woman' + suffix, fur='#47688c', hair='#8a4a1e', tool=mallet, female=True, beard=False, band='#e0b64a', pose=pose)
for suffix, pose in (('', {}), ('_w1', POSES['_w1']), ('_w2', POSES['_w2']), ('_a1', {'ra': -9, 'la': -26, 'dip': 4}), ('_a2', {'ra': 12, 'la': -8, 'dip': 5}), ('_am', {'ra': 2, 'la': -17, 'dip': 4.5})):
    settler('sawyer' + suffix, fur='#4d6b34', tool=bow_saw, band='#c9a06a', pose=pose)
for suffix, pose in POSES.items():
    settler('forester' + suffix, fur='#2f5436', hair='#5a3a1e', tool=spade, band='#8a5a2b', cloak='#3f6b3f', pose={'dip': 5, 'ra': 6} if suffix == '_a2' else ({} if suffix == '_a1' else pose))
# ---------- nosič dřeva z boku (kouká doprava, hra ho zrcadlí podle směru) ----------
def timber(s, x, y, angle=0):
    """Kmen z boku: kůra, na předním konci je vidět řez."""
    body = (form(s, 'M-19 -3.6 L19 -3.6 L19 3.6 L-19 3.6 Q-21 0 -19 -3.6 Z', '#77502f')
            + ''.join(thin(f'M{a} {b} q3 0.7 {c} 0', '#4a2f1c', 0.55) for a, b, c in ((-16, -1.8, 9), (-4, 1.4, 11), (7, -1.2, 8), (-12, 2.0, 6), (9, 1.9, 6)))
            + thin('M-17 -2.6 L17 -2.6', '#a9835a', 0.5, 0.8) + thin('M-7 -3.6 l1 -1.6 l1.6 1.6', '#4a2f1c', 0.7)
            + dot(19, 0, 2.0, 3.6, '#c99a62', 0.5) + thin('M19 -2 a1.1 2 0 1 0 0.1 0 M19 -0.7 a0.4 0.7 0 1 0 0.1 0', '#7a5433', 0.4))
    return f'<g transform="translate({x:.1f} {y:.1f}) rotate({angle})">{body}</g>'


def carrier(name, near, far, lean=0, hip=(31, 33), hands=None):
    """near, far = (koleno, kotník). Bez hands nese na rameni, jinak drží kmen rukama dole."""
    s = Svg()
    skin, boot, cloth, hair, band = '#cf9c74', '#5c4028', mix('#4d6b34', '#7d6a52', 0.28), '#3f2714', '#c9a06a'
    hx, hy = hip
    turn = math.radians(lean)

    def up(x, y):
        """Bod trupu (počítaný od kyčle) po předklonu."""
        return round(hx + x * math.cos(turn) - y * math.sin(turn), 2), round(hy + x * math.sin(turn) + y * math.cos(turn), 2)

    def leg(knee, ankle, color, shoe):
        ax, ay = ankle
        part = limb(s, [(hx, hy), knee, ankle], [5.4, 3.6, 2.3], color)
        part += form(s, f'M{ax - 1.6} {ay - 3} L{ax + 1.4} {ay - 3} L{ax + 2} {ay + 0.8} Q{ax + 5.4} {ay + 1.4} {ax + 5.2} {ay + 3.4} L{ax - 2.2} {ay + 3.4} Q{ax - 2.6} {ay + 0.6} {ax - 1.6} {ay - 3} Z', shoe)
        kx, ky = knee
        for k in (0.3, 0.52, 0.74):
            x, y = kx + (ax - kx) * k, ky + (ay - ky) * k
            part += thin(f'M{x - 1.8:.1f} {y:.1f} l3.6 1', '#d2bd98', 0.55, 0.85)
        return part

    shoulder = up(1, -13)
    neck = up(2, -16.5)
    head = up(3.5, -21)
    body = dot(32, 59.5, 12, 2.3, '#000').replace('stroke="none"', 'stroke="none" opacity="0.24"')
    # vzdálenější ruka a noha jsou ve stínu
    if hands:
        body += limb(s, [(shoulder[0] + 1.5, shoulder[1]), ((shoulder[0] + hands[0]) / 2 + 3, (shoulder[1] + hands[1]) / 2), (hands[0] + 5, hands[1])], [3.6, 2.6, 1.8], shade(skin, -0.2))
    body += leg(*far, shade(skin, -0.2), shade(boot, -0.25))
    body += leg(*near, skin, boot)
    body += limb(s, [up(1.5, -15), neck], [3.6, 3.6], skin)
    d = 'M{} {} '.format(*up(-2, -15))
    d += 'Q{} {} {} {} '.format(*up(-5.4, -10), *up(-3.4, -3))
    d += 'L{} {} '.format(*up(-4.8, 7.5))
    for i in range(1, 6):
        d += 'L{} {} L{} {} '.format(*up(-4.8 + 9.6 * (i - 0.5) / 5, 9.6 if i % 2 else 8.8), *up(-4.8 + 9.6 * i / 5, 7.4))
    d += 'L{} {} '.format(*up(3.8, -2))
    d += 'Q{} {} {} {} '.format(*up(6.6, -9), *up(3.6, -15))
    d += 'Q{} {} {} {} Z'.format(*up(1, -16.4), *up(-2, -15))
    body += form(s, d, cloth)
    for i in range(34):
        x, y = -3.2 + (i * 4.7) % 6.4, -11 + (i * 5.3) % 17
        px, py = up(x, y)
        body += thin(f'M{px} {py} l{0.3 if i % 2 else -0.3} 1.3', shade(cloth, -0.5 if i % 3 else 0.3), 0.4, 0.8)
    body += form(s, 'M{} {} L{} {} L{} {} L{} {} Z'.format(*up(-3.9, -2.6), *up(4.1, -2.6), *up(4.2, -0.2), *up(-4, -0.2)), '#5a3d26')

    if not hands:
        body += timber(s, 33, 17.6, -5)
    # hlava z profilu
    x, y = head
    body += form(s, f'M{x - 0.6} {y - 4.8} Q{x + 3.6} {y - 4.6} {x + 3.8} {y - 1.2} L{x + 5.2} {y + 1.2} L{x + 3.6} {y + 1.8} Q{x + 3.6} {y + 4.6} {x + 0.8} {y + 5} Q{x - 3.6} {y + 3.6} {x - 4} {y} Q{x - 4} {y - 4.4} {x - 0.6} {y - 4.8} Z', skin)
    body += form(s, f'M{x + 0.2} {y + 1.2} Q{x + 2} {y + 2.6} {x + 4} {y + 2.4} Q{x + 4.6} {y + 5.6} {x + 1.6} {y + 6.6} Q{x - 1.6} {y + 6} {x - 1.4} {y + 1} Z', hair, 0.35)
    body += dot(x + 2.3, y - 0.4, 0.5, 0.45, '#2a1c12') + thin(f'M{x + 1.4} {y - 1.6} l2 -0.2', shade(hair, -0.1), 0.55)
    body += form(s, f'M{x - 3.8} {y + 2.6} Q{x - 5.6} {y - 4.4} {x - 0.4} {y - 6} Q{x + 4.2} {y - 6} {x + 4} {y - 2.4} Q{x + 1.6} {y - 3.6} {x} {y - 2} Q{x - 0.4} {y + 0.6} {x - 1.6} {y + 0.6} Q{x - 2} {y + 3} {x - 3.8} {y + 2.6} Z', hair)
    body += dot(x - 0.9, y + 0.6, 0.8, 1.3, skin, 0.3) + thin(f'M{x - 4} {y - 1.6} Q{x} {y - 3.8} {x + 3.9} {y - 2.9}', band, 0.9)
    # bližší ruka
    sx, sy = shoulder
    if hands:
        body += timber(s, hands[0] + 1, hands[1] + 1.5, 0 if hands[1] < 48 else 3)
        pts = [shoulder, ((sx + hands[0]) / 2 - 1.5, (sy + hands[1]) / 2 + 1), (hands[0] - 4, hands[1] - 1.5)]
    else:
        pts = [shoulder, (sx + 6.5, sy + 7.5), (sx + 10.5, 17)]
    body += limb(s, pts, [4.2, 3.0, 2.0], skin)
    body += dot(pts[2][0] + 0.2, pts[2][1] - 0.2, 1.7, 1.8, skin, 0.45)
    body += form(s, f'M{sx - 2.6} {sy - 1.4} Q{sx + 0.4} {sy - 3.4} {sx + 2.8} {sy - 0.6} L{sx + 3.4} {sy + 3} L{sx - 1.4} {sy + 3.8} Z', shade(cloth, -0.22))
    save(name, s, body, px=256, stroke=0.55)


# chůze: došlap jednou nohou, míjení, došlap druhou
carrier('carrier_w1', ((35.5, 45), (39, 56)), ((28.5, 45.5), (23.5, 54.5)), lean=5)
carrier('carrier', ((32.5, 45), (31.5, 56.5)), ((34, 43.5), (28.5, 52.5)), lean=5)
carrier('carrier_w2', ((29, 45.5), (24, 55)), ((35, 45), (38.5, 55.5)), lean=5)
# zvedání a pokládání
carrier('carrier_a1', ((34, 45.5), (31, 56.5)), ((32, 46), (27, 55.5)), lean=14, hip=(31, 34.5), hands=(37, 37))
carrier('carrier_a2', ((38.5, 46), (31.5, 56.5)), ((35.5, 48), (26, 55.5)), lean=48, hip=(28.5, 40), hands=(41, 50))

# převlékání: ohnutý, ruce u pasu, bez nástroje
for name, kw in (('man', {}), ('worker', {'fur': '#4d6b34', 'band': '#c9a06a'}), ('builder', {'fur': '#47688c', 'band': '#e0b64a'}),
                 ('woman', {'fur': '#a46a55', 'hair': '#8a4a1e', 'female': True, 'beard': False, 'band': '#e0c9a0'}),
                 ('gatherer', {'fur': '#c08a3a', 'hair': '#8a4a1e', 'female': True, 'beard': False, 'band': '#3f7a4a'}),
                 ('builder_woman', {'fur': '#47688c', 'hair': '#8a4a1e', 'female': True, 'beard': False, 'band': '#e0b64a'})):
    settler(name + '_ch', tool=None, pose={'dip': 6, 'la': -30, 'ra': 30}, **kw)
settler('gatherer_a1', fur='#c08a3a', hair='#8a4a1e', tool=basket, female=True, beard=False, band='#3f7a4a', pose={'la': -38, 'ra': -18, 'dip': 6})
settler('gatherer_a2', fur='#c08a3a', hair='#8a4a1e', tool=basket, female=True, beard=False, band='#3f7a4a', pose={'la': -12, 'ra': -4, 'dip': 2})


# ---------- sklizeň podle druhu pole ----------
def sickle(s, x, y):
    """Srp: krátká rukojeť a zahnutá čepel."""
    return (haft(f'M{x - 0.6} {y + 4} L{x + 1} {y - 3}', 1.7)
            + form(s, f'M{x + 0.6} {y - 2.4} Q{x + 4} {y - 12} {x + 11} {y - 8} Q{x + 13} {y - 4} {x + 9} {y + 1} Q{x + 10.6} {y - 6} {x + 6} {y - 7} Q{x + 3} {y - 7} {x + 1.8} {y - 2} Z', '#b9bfc2', 0.4))


def bucket(s, x, y):
    """Dřevěné vědro s krmením."""
    return (thin(f'M{x - 5} {y + 5} Q{x} {y - 4} {x + 5} {y + 5}', '#4d4a44', 0.9)
            + form(s, f'M{x - 5.4} {y + 4.6} L{x + 5.4} {y + 4.6} L{x + 4.2} {y + 13} L{x - 4.2} {y + 13} Z', '#8a5a2b')
            + dot(x, y + 4.6, 5.4, 1.6, '#c9b06a', 0.45)
            + thin(f'M{x - 5} {y + 7.4} L{x + 5} {y + 7.4} M{x - 4.6} {y + 10.8} L{x + 4.6} {y + 10.8}', '#4d4a44', 0.9))


def cob(s, x, y):
    return (form(s, f'M{x} {y - 6} Q{x + 3.6} {y - 2} {x + 1.6} {y + 4} L{x - 1.6} {y + 4} Q{x - 3.6} {y - 2} {x} {y - 6} Z', '#f0c93e', 0.4)
            + form(s, f'M{x - 1.6} {y + 4} Q{x - 5} {y} {x - 2.6} {y - 3} Q{x - 1.6} {y + 1} {x + 0.4} {y + 4} Z', '#6ea53c', 0.35))


def pouch(s, x, y):
    """Váček se zrním."""
    return (form(s, f'M{x - 2.4} {y + 3} Q{x - 6} {y + 9} {x} {y + 11} Q{x + 6} {y + 9} {x + 2.4} {y + 3} Z', '#b08a4e')
            + thin(f'M{x - 2.8} {y + 3.4} L{x + 2.8} {y + 3.4}', '#5a3a20', 0.9))


woman_look = {'fur': '#c08a3a', 'hair': '#8a4a1e', 'female': True, 'beard': False, 'band': '#3f7a4a'}
ground_basket = lambda s: basket(s, 49, 46.5)
corn_basket = lambda s: ground_basket(s).replace('#8e2b33', '#f0c93e').replace('#e08890', '#fff0a0')
for name, tool, back, pose in (
        ('picker_a1', None, ground_basket, {'la': 152, 'ra': -112}), ('picker_a2', None, ground_basket, {'la': 112, 'ra': -152}),
        ('reaper_a1', sickle, None, {'ra': -55, 'la': -20, 'dip': 4}), ('reaper_a2', sickle, None, {'ra': 22, 'la': -42, 'dip': 6}),
        ('cobber_a1', None, corn_basket, {'la': 98, 'ra': -102}), ('cobber_a2', cob, corn_basket, {'la': -20, 'ra': -34, 'dip': 4}),
        ('feeder_a1', bucket, None, {'ra': -18, 'la': -16, 'dip': 1}), ('feeder_a2', bucket, None, {'ra': -72, 'la': -30, 'dip': 4}),
        ('sower_a1', pouch, None, {'la': -34, 'dip': 1}), ('sower_a2', pouch, None, {'la': 104})):
    settler(name, tool=tool, back=back, pose=pose, **woman_look)


# Síť (pohled shora): dva chlapi napínají prázdnou síť, kameny vyletí až při hodu.
def puller(s, x, y, tunic, hair, angle):
    return (f'<g transform="translate({x} {y}) rotate({angle}) scale(0.5) translate(-32 -32)">'
            + man(s, tunic, '', hair=hair, hands=((47, 24), (47, 40)), fur=True) + '</g>')


def net_art(name, back, front, stones=()):
    """back a front = jak daleko je prohnutý zadní a přední okraj sítě."""
    s = Svg()
    at = lambda bend, v: (1 - v) ** 2 * 42 + 2 * (1 - v) * v * bend + v ** 2 * 42
    body = path(f'M42 16 Q{back} 32 42 48 Q{front} 32 42 16 Z', '#d9c595', 'fill-opacity="0.55" stroke="none"')
    for x, y, r in stones:
        body += ell(x, y, r, r, s.grad(STONE), 'stroke-width="1.4"')
    # Oka sítě se kreslí až přes kameny, ať je vidět, že leží uvnitř.
    for k in (0.2, 0.4, 0.6, 0.8):
        body += line(f'M42 16 Q{back + (front - back) * k} 32 42 48', 0.9, '#5e4320')
    for v in (0.14, 0.26, 0.38, 0.5, 0.62, 0.74, 0.86):
        body += line(f'M{at(back, v):.1f} {16 + 32 * v:.1f} L{at(front, v):.1f} {16 + 32 * v:.1f}', 0.9, '#5e4320')
    body += rod(f'M42 16 Q{back} 32 42 48', '#e0c9a0', 1.6) + rod(f'M42 16 Q{front} 32 42 48', '#e0c9a0', 1.6)
    save(name, s, body + puller(s, 42, 10, '#4f7a9a', '#c98a2e', 90) + puller(s, 42, 54, '#5f7f4a', '#3b2414', -90), px=192)


net_art('net', 2, 26)
net_art('net_load', -30, 30, ((15, 32, 6.5), (22, 25, 5), (22, 39.5, 5.4), (27.5, 32, 4.6)))
net_art('net_throw', 74, 52)

s = Svg()
c = '#b57b46'
save('deer', s, shadow(31, 56, 24, 4)
     + rod('M20 40 L18 54', shade(c, -0.3), 3) + rod('M38 41 L40 54', shade(c, -0.3), 3) + rod('M24 41 L25 55', c, 3) + rod('M43 40 L45 55', c, 3)
     + path('M12 33 L8 29 L14 29 Z', '#f0e2c4') + path('M11 37 Q12 26 27 29 Q38 28 45 32 Q48 44 35 45 Q13 47 11 37 Z', s.grad(c))
     + ''.join(ell(x, y, 1.3, 1, '#f0e2c4', 'stroke="none"') for x, y in ((20, 33), (26, 35), (32, 33), (23, 39)))
     + path('M37 33 Q42 24 43 17 L51 19 Q49 30 46 37 Z', s.grad(c))
     + path('M41 14 Q46 10 52 15 L60 20 Q60 24 55 23 L46 22 Q40 20 41 14 Z', s.grad(c))
     + path('M42 14 L36 10 L43 10 Z', s.grad(c)) + line('M46 12 Q42 7 43 1 M44 7 L39 4 M49 12 Q52 6 57 3 M52 7 L59 8', 2.0, '#7a5a34')
     + ell(50, 17, 1.2, 1.2, O) + ell(59.5, 21, 1.6, 1.4, O), px=192, stroke=1.4)


def leaves(s, color, blobs):
    # Nejdřív obrys celé koruny, pak výplně bez obrysu, ať koruna drží pohromadě.
    out = ''.join(ell(x, y, r + 1.1, r + 1.1, O, 'stroke="none"') for x, y, r in blobs)
    return out + ''.join(ell(x, y, r, r, s.grad(color), 'stroke="none"') for x, y, r in blobs)


s = Svg()
tree_body = (path('M28 59 Q31 52 30 38 L35 38 Q34 52 38 59 Q33 57 28 59 Z', s.grad('#7a5433'))
     + leaves(s, '#3d7a35', ((20, 31, 11), (44, 31, 11), (32, 36, 11), (23, 19, 12), (41, 19, 12), (32, 13, 11), (32, 26, 13)))
     + line('M20 24 q4 -4 8 -1 M36 17 q4 -3 8 1 M27 35 q5 3 9 0 M40 30 q3 3 7 1', 1.1, '#25522a'))
save('tree', s, shadow(34, 58, 19, 5) + tree_body, px=320, stroke=1.0)
save('tree_down', s, tree_body, px=320, stroke=1.0)
s = Svg()
tree2_body = (path('M29 59 L30 48 L35 48 L36 59 Z', s.grad('#6b4a2f'))
     + ''.join(path(f'M32 {t} Q{32+w*0.45} {b-6} {32+w} {b} Q{32} {b+6} {32-w} {b} Q{32-w*0.45} {b-6} 32 {t} Z', s.grad(c))
               for t, b, w, c in ((22, 49, 19, '#24573a'), (12, 37, 16, '#2a6340'), (2, 25, 12, '#317046'))))
save('tree2', s, shadow(34, 58, 16, 4.5) + tree2_body, px=320, stroke=1.0)
save('tree2_down', s, tree2_body, px=320, stroke=1.0)
s = Svg()
save('rock', s, shadow(33, 52, 28, 6)
     + path('M5 49 L11 34 L23 24 L34 30 L36 50 Q20 55 5 49 Z', s.grad('#9b9c96')) + path('M28 50 L32 34 L44 27 L56 36 L60 49 Q44 55 28 50 Z', s.grad('#8b8d88'))
     + line('M11 34 L22 37 L34 30 M32 34 L45 39 L56 36', 1.0, '#d4d4cc') + ell(17, 47, 5, 2.2, '#5f8a3a', 'stroke="none"'), px=192, stroke=1.4)
s = Svg()
save('berry', s, shadow(32, 52, 25, 5)
     + leaves(s, '#4b8c3c', ((18, 43, 10), (32, 36, 13), (47, 42, 11), (32, 46, 10)))
     + ''.join(ell(x, y, 2.8, 2.8, s.grad('#c8323c')) for x, y in ((17, 41), (27, 33), (39, 36), (31, 45), (47, 43), (23, 48), (40, 49))), px=192, stroke=1.0)


# pole a zvířata: nastroje/art_pole.py


def logs(s, spots):
    return ''.join(ell(x, y, 4, 4, s.grad('#c99a5c')) + ell(x, y, 1.8, 1.8, 'none', f'stroke="{DARK}" stroke-width="0.8"') for x, y in spots)


s = Svg()
body = shadow(33, 57, 31, 5)
body += path('M8 33 L44 33 L44 54 L8 54 Z', '#4a3422') + ''.join(rod(f'M{x} 32 L{x} 55', WOOD, 3) for x in (9, 43))
body += path('M14 45 L38 45 L38 49 L14 49 Z', s.grad(WOOD)) + rod('M17 49 L15 55 M35 49 L37 55', DARK, 2)
body += ell(26, 43, 7.5, 7.5, s.grad('#c4c6c0')) + ell(26, 43, 1.8, 1.8, O)
body += path('M1 35 L15 12 L40 12 L53 35 Z', s.grad('#9a6b3c')) + line('M8 24 L47 24 M15 12 L13 35 M27 12 L27 35 M40 12 L42 35', 0.9, '#5a3a20')
body += logs(s, ((51, 52), (58, 52), (54.5, 46)))
save('sawmill', s, body, px=384, stroke=1.2)
s = Svg()
body = shadow(33, 57, 31, 5)
body += path('M9 31 L55 31 L55 56 L9 56 Z', s.grad('#b98d55')) + line('M9 37 L55 37 M9 43 L55 43 M9 49 L55 49', 0.8, '#7a5530')
body += path('M42 14 L49 14 L49 24 L42 24 Z', s.grad('#9b9c96'))
body += path('M2 33 L32 7 L62 33 L56 34 L32 14 L8 34 Z', '#6a3820') + path('M8 33 L32 13 L56 33 Z', s.grad('#a5552f'))
body += line('M19 25 L45 25 M25 20 L39 20 M13 30 L51 30', 0.9, '#6a3820')
body += path('M26 56 L26 42 Q32 37 38 42 L38 56 Z', '#4a3020') + ell(35, 49, 1, 1, '#d6a04c', 'stroke="none"')
body += path('M13 40 h9 v8 h-9 Z M43 40 h9 v8 h-9 Z', '#3a281a') + line('M17.5 40 v8 M13 44 h9 M47.5 40 v8 M43 44 h9', 0.9, '#d8b878')
save('house', s, body, px=384, stroke=1.2)

# Radnice: vysoký dřevěný dům s věží a praporem.
s = Svg()
body = shadow(33, 59, 31, 4.5)
body += path('M7 52 L57 52 L59 60 L5 60 Z', s.grad(STONE)) + line('M8 56 L56 56 M18 52 v4 M32 56 v4 M46 52 v4', 0.7, '#6f6f68')
body += path('M10 33 L54 33 L54 52 L10 52 Z', s.grad('#b98d55')) + line('M10 42 L54 42 M11 33 L20 42 M53 33 L44 42 M11 52 L20 42 M53 52 L44 42', 1.2, '#5e3d22')
body += path('M4 34 L17 21 L47 21 L60 34 Z', s.grad('#a5552f')) + line('M13 26 L51 26 M9 30 L55 30', 0.8, '#6a3820')
body += path('M25 12 L39 12 L39 33 L25 33 Z', s.grad('#c49a62')) + line('M25 22 L39 22', 1.0, '#5e3d22')
body += path('M21 13 L32 3 L43 13 Z', s.grad('#8a3f24'))
body += line('M32 3 L32 0.8', 1.0, DARK) + path('M32.4 0.6 L44 2.2 L32.4 5 Z', '#c8323c', 'stroke-width="0.8"')
body += ell(32, 17.5, 3.4, 3.4, '#f0e2c4') + line('M32 15.5 L32 17.5 L33.8 18.4', 0.7, DARK)
body += ''.join(path(f'M{x} {y} q2.5 -3 5 0 v5 h-5 Z', '#3a281a', 'stroke-width="0.8"') for x, y in ((29.5, 26), (13.5, 36), (45.5, 36), (13.5, 45), (45.5, 45)))
body += path('M26 52 L26 43 Q32 36 38 43 L38 52 Z', '#4a3020') + line('M32 40 L32 52', 0.8, '#d8b878')
save('townhall', s, body, px=512, stroke=1.1)

# ---------- ikona aplikace: stejný styl jako Grafář a Receptář ----------
def make_icons():
    import cairosvg
    bg, cream, mint = '#1C211E', '#F3EEE4', '#8FC4A6'
    r = lambda x, y, w, h, c, rx=0: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{c}"/>'
    p = lambda d, c: f'<path d="{d}" fill="{c}"/>'
    tower = (p('M128 196 L256 108 L384 196 Z', cream) + r(166, 196, 22, 68, cream) + r(324, 196, 22, 68, cream) + r(245, 196, 22, 68, cream)
             + r(138, 258, 236, 36, cream, 12) + p('M178 294 L334 294 L366 432 L324 432 L313 380 L199 380 L188 432 L146 432 Z', cream)
             + p('M206 310 L306 310 L312 362 L200 362 Z', bg) + p('M208 316 L220 308 L310 356 L300 366 Z', cream)
             + p('M304 316 L292 308 L202 356 L212 366 Z', cream) + r(138, 266, 236, 20, mint, 6))
    tower = f'<g transform="translate(0 -14)">{tower}</g>'
    def png(name, body, view, px):
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}">{body}</svg>'
        cairosvg.svg2png(bytestring=svg.encode(), write_to=f'art/{name}.png', output_width=px, output_height=px)
    # Adaptivní ikona: telefon ukáže jen prostřední 2/3 plochy.
    png('ikona_popredi', tower, '-128 -128 768 768', 432)
    png('ikona_pozadi', r(0, 0, 512, 512, bg), '0 0 512 512', 432)
    png('ikona', r(0, 0, 512, 512, bg, 112) + tower, '0 0 512 512', 192)


make_icons()

# ---------- obří trebuchet shora (míří doprava) ----------
def bar(x1, y1, x2, y2, w, c='#a86f38'):
    "Trám se světlou hranou."
    return rod(f'M{x1} {y1} L{x2} {y2}', c, w) + line(f'M{x1} {y1} L{x2} {y2}', w * 0.22, shade(c, 0.3))


def taper(pts, c):
    return path('M' + ' L'.join(f'{x} {y}' for x, y in pts) + ' Z', c)


def save_big(name, s, body):
    pathlib.Path(f'art/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="768" height="768" viewBox="0 0 128 128"><defs>{"".join(s.defs.values())}</defs>'
        f'<g stroke="{O}" stroke-width="1.1" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>')


def big_stones(s, spots):
    return ''.join(boulder(s, x, y, r) for x, y, r in spots)


def small_man(s, x, y, angle, tunic, **kw):
    return f'<g transform="translate({x} {y}) rotate({angle}) scale(0.34) translate(-32 -32)" stroke-width="3">{man(s, tunic, **kw)}</g>'


def giant_trebuchet(name, thrown):
    "Jednoduchý velký trebuchet: rám, dva kozlíky, dlouhé rameno, závaží a prak."
    s = Svg()
    wood, dark_wood = '#a86f38', '#7a4e28'
    body = bar(30, 38, 114, 38, 8, dark_wood) + bar(30, 90, 114, 90, 8, dark_wood)
    for x in (34, 110):
        body += bar(x, 38, x, 90, 6, dark_wood)
    cw_x = 50 if thrown else 90
    body += (path(f'M{cw_x} 47 L{cw_x + 28} 47 L{cw_x + 28} 81 L{cw_x} 81 Z', s.grad('#7a5030'))
             + ''.join(bar(cw_x + x, 46, cw_x + x, 82, 3.4, '#66625a') for x in (5, 23)))
    for base_y, top_y in ((38, 50), (90, 78)):
        body += bar(50, base_y, 78, top_y, 7.5, wood) + bar(106, base_y, 78, top_y, 7.5, wood)
    body += bar(78, 45, 78, 83, 6.5, '#8a8a84')
    for y in (47, 81):
        body += ell(78, y, 5.5, 5.5, s.grad('#8a5a2b'))
    if thrown:
        body += taper(((58, 59), (78, 58), (124, 61.5), (124, 66.5), (78, 70), (58, 69)), s.grad('#c08446'))
        body += line('M124 64 Q130 42 108 27 M124 64 Q116 44 107 31', 2.0, '#e8d5a8') + ell(107, 27, 7, 5.5, s.grad('#7a5230'))
    else:
        body += taper(((4, 62), (78, 57), (106, 58), (106, 70), (78, 71), (4, 66)), s.grad('#c08446'))
        body += line('M5 64 Q4 92 18 102 M5 64 Q22 84 32 99', 2.0, '#e8d5a8') + ell(24, 101, 12, 10, s.grad('#7a5230')) + boulder(s, 24, 100, 9)
    body += ell(100 if not thrown else 62, 64, 3.6, 3.6, '#55524c')
    save_big(name, s, body)

    # Stín se kreslí zvlášť, ve hře je posunutý pořád stejným směrem, takže je vidět výška.
    flat = lambda d, w: f'<path d="{d}" fill="none" stroke="#000" stroke-width="{w}" stroke-linecap="round"/>'
    sh = flat('M32 36 L116 36', 9) + flat('M32 92 L116 92', 9)
    sh += flat('M42 36 L76 50 L112 36', 6) + flat('M42 92 L76 78 L112 92', 6) + flat('M78 46 L78 82', 7)
    sh += f'<rect x="{cw_x}" y="47" width="28" height="34" rx="2" fill="#000"/>'
    sh += flat('M80 64 L124 64' if thrown else 'M6 64 L104 64', 7)
    pathlib.Path(f'art/{name}_shadow.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="0 0 128 128"><g opacity="0.26">{sh}</g></svg>')


giant_trebuchet('trebuchet', False)
giant_trebuchet('trebuchet_throw', True)

# ---------- vrcholné jednotky: rytíř, mušketýr, kanón, rakety ----------
STEEL, IRON, RED, WHITE, GOLD = '#b9bec4', '#55524c', '#b8303a', '#f2ead6', '#d9a93f'


def shine(x1, y1, x2, y2, w=1.0, c='#ffffff'):
    return f'<path d="M{x1} {y1} L{x2} {y2}" stroke="{c}" stroke-width="{w}" fill="none" opacity="0.7"/>'


def shadow_file(name, shapes):
    pathlib.Path(f'art/{name}_shadow.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="0 0 128 128"><g opacity="0.26" fill="#000">{shapes}</g></svg>')


def flash(x, y, r):
    "Záblesk z hlavně: hvězda ze dvou barev."
    def star(k, c):
        pts = []
        for i in range(14):
            a = i * math.pi / 7
            rr = r * k * (1.0 if i % 2 == 0 else 0.45) * (1.5 if i == 0 else 1.0)
            pts.append(f'{x + math.cos(a) * rr:.1f} {y + math.sin(a) * rr:.1f}')
        return path('M' + ' L'.join(pts) + ' Z', c, 'stroke="none"')
    return star(1.0, '#f08a24') + star(0.62, '#ffd34d') + ell(x, y, r * 0.22, r * 0.22, '#fff8dc', 'stroke="none"')


def knight():
    "Jednoduchý rytíř shora: kůň v červené pokrývce, jezdec ve zbroji a kopí."
    s = Svg()
    horse, mane = '#6e4a32', '#241710'
    body = path('M32 60 Q16 54 8 62 Q18 66 14 72 Q24 70 34 68 Z', s.grad(mane))
    body += path('M24 64 Q24 45 42 45 L66 46 Q90 48 92 64 Q90 80 66 82 L42 83 Q24 83 24 64 Z', s.grad(RED))
    body += path('M86 56 Q98 56 106 59 Q118 60 119 64 Q118 68 106 69 Q98 72 86 72 Z', s.grad(horse))
    body += path('M86 61 Q96 59 103 63 L103 65 Q96 69 86 67 Z', s.grad(mane))
    body += path('M101 57 L98 51 L107 57 Z', s.grad(horse)) + path('M101 71 L98 77 L107 71 Z', s.grad(horse))
    body += rod('M40 83 L114 80', '#a86f38', 4.2) + path('M111 75 L126 80 L111 85 Z', s.grad(STEEL))
    body += path('M50 52 Q62 47 70 56 Q73 64 70 72 Q62 81 50 76 Q45 64 50 52 Z', s.grad(STEEL))
    body += ell(58, 50, 7, 6, s.grad(STEEL)) + ell(58, 78, 7, 6, s.grad(STEEL))
    body += ell(62, 64, 11.5, 11, s.grad(STEEL)) + line('M71 57 L71 71', 2.8, '#1d1a17')
    body += path('M58 62 Q46 55 32 59 Q42 63 36 68 Q50 68 60 66 Z', s.grad(RED))
    save_big('knight', s, body)
    shadow_file('knight', '<ellipse cx="62" cy="64" rx="44" ry="20"/><ellipse cx="104" cy="64" rx="18" ry="8"/>')


def musketeer(name, fired):
    s = Svg()
    X = Y = 32   # postava 64×64 uprostřed plátna 128
    back = -5 if fired else 0   # zpětný ráz
    gun = (rod(f'M{58 + back} 66 L{73 + back} 68', '#7a4a28', 6.5) + rod(f'M{72 + back} 68 L{92 + back} 67', '#8a5a2b', 4.6)
           + rod(f'M{78 + back} 67 L{112 + back} 66', '#4b4a48', 2.8) + shine(82 + back, 65, 110 + back, 64.2, 0.8)
           + ''.join(line(f'M{x + back} 64 L{x + back} 70', 1.6, GOLD) for x in (80, 90)) + line(f'M{72 + back} 70 q4 5 7 0', 1.4, IRON))
    rest = rod(f'M{98 + back} 66 L{92 + back} 86', '#7a5433', 1.8) + line(f'M{95 + back} 62 Q{98 + back} 68 {102 + back} 63', 1.8, IRON)
    coat = man(s, '#2f4a6e', '', hands=((48, 33), (42, 39)))
    body = f'<g transform="translate({X + back} {Y})" stroke-width="2">{coat}</g>' + rest + gun
    body += f'<g transform="translate({X + back} {Y})" stroke-width="2">' + ell(48, 33, 3.6, 3.6, SKIN) + ell(42, 39, 3.6, 3.6, SKIN)
    # bandalír s patronami
    body += rod('M27 17 Q34 34 36 48', '#8a5a34', 3.4) + ''.join(rod(f'M{x} {y} l4.5 -1.5', '#c99a5c', 2.6) for x, y in ((28.5, 22), (31, 29), (33.5, 36), (35, 43)))
    # klobouk se širokou krempou a perem
    body += ell(30, 32, 12.5, 11.5, s.grad('#4a3322')) + ell(29, 32, 6.6, 6.2, s.grad('#5e422c')) + ell(29, 32, 6.6, 6.2, 'none', f'stroke="{RED}" stroke-width="2"')
    body += path('M28 26 Q18 18 7 22 Q15 23 12 26 Q20 25 19 30 Q23 26 29 29 Z', s.grad(RED)) + line('M27 27 Q20 22 12 23', 0.9, WHITE)
    body += '</g>'
    if fired:
        body += flash(112, 66, 10)
    save_big(name, s, body)
    shadow_file(name, f'<ellipse cx="{62 + back}" cy="64" rx="17" ry="19"/><rect x="{70 + back}" y="64" width="40" height="4"/>')


def wheel_top(s, x, y):
    "Velké kolo dělové lafety při pohledu shora."
    body = path(f'M{x - 20} {y - 3} Q{x - 20} {y - 6} {x - 17} {y - 6} L{x + 17} {y - 6} Q{x + 20} {y - 6} {x + 20} {y - 3} L{x + 20} {y + 3} Q{x + 20} {y + 6} {x + 17} {y + 6} L{x - 17} {y + 6} Q{x - 20} {y + 6} {x - 20} {y + 3} Z', s.grad('#8a5a2b'))
    body += ''.join(line(f'M{x + d} {y - 6} L{x + d} {y + 6}', 1.4, '#4a3020') for d in (-13, -6, 6, 13))
    body += line(f'M{x - 18} {y} L{x + 18} {y}', 2.2, IRON) + ell(x, y, 4, 4, s.grad(IRON)) + ell(x, y, 1.4, 1.4, GOLD, 'stroke="none"')
    return body


def cannon(name, fired):
    "Jen kanón: hlaveň, lafeta a dvě kola."
    s = Svg()
    r = -11 if fired else 0
    bronze = '#b98a3e'
    body = f'<g transform="translate({r} 0)">'
    body += path('M22 56 L76 46 L88 48 L88 54 L30 66 Z', s.grad('#96622f')) + path('M22 72 L76 82 L88 80 L88 74 L30 62 Z', s.grad('#96622f'))
    body += path('M18 57 L32 55 L34 73 L18 71 Z', s.grad('#7a4e28'))
    body += rod('M70 36 L70 92', '#66625a', 4.5) + wheel_top(s, 70, 36) + wheel_top(s, 70, 92)
    body += path('M40 54 Q34 56 34 64 Q34 72 40 74 L70 73 L108 70 L108 58 L70 55 Z', s.grad(bronze))
    body += ell(32, 64, 4, 4, s.grad(bronze))
    body += path('M106 56 L116 54.5 L116 73.5 L106 72 Z', s.grad(bronze)) + ell(116, 64, 2.6, 7, '#1d1a17')
    body += shine(42, 59, 104, 61, 2.0, '#ffe8b0')
    body += '</g>'
    if fired:
        body += flash(113, 64, 10)
    save_big(name, s, body)
    shadow_file(name, f'<rect x="{50 + r}" y="30" width="40" height="68" rx="6"/><rect x="{20 + r}" y="54" width="96" height="20" rx="10"/>')


def straw_man(s, x, y, angle, tunic, hands=((44, 25), (44, 39))):
    "Čínský voják s kuželovým slaměným kloboukem."
    hat = ell(30, 32, 13.5, 13.5, s.grad('#d8b56a'))
    hat += ''.join(line(f'M30 32 L{30 + math.cos(a) * 13:.1f} {32 + math.sin(a) * 13:.1f}', 0.8, '#8a6a2e') for a in (i * math.pi / 6 for i in range(12)))
    hat += ell(30, 32, 7, 7, 'none', 'stroke="#8a6a2e" stroke-width="0.8"') + ell(30, 32, 2.6, 2.6, RED)
    return f'<g transform="translate({x} {y}) rotate({angle}) scale(0.4) translate(-32 -32)" stroke-width="2.6">{man(s, tunic, "", hands=hands)}{hat}</g>'


def lin(s, key, stops):
    s.defs[key] = f'<linearGradient id="{key}" x1="0" y1="0" x2="1" y2="0">' + ''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + '</linearGradient>'
    return f'url(#{key})'


def poly_s(pts, fill, extra=''):
    return path('M' + ' L'.join(f'{x:.1f} {y:.1f}' for x, y in pts) + ' Z', fill, extra)


def seg(x1, y1, x2, y2, w=1.0, c=O, extra=''):
    return f'<path d="M{x1:.1f} {y1:.1f} L{x2:.1f} {y2:.1f}" fill="none" stroke="{c}" stroke-width="{w}" {extra}/>'


def nail(x, y, c=GOLD, r=1.1):
    return ell(x, y, r, r, c, 'stroke-width="0.6"')


def edge_wheel(s, cy, out, cx=60, ln=52, th=9):
    "Kolo přesně shora: rovný úzký pás, konce tmavnou, takže působí kulatě."
    wood = '#8a5a2b'
    f = lin(s, 'wheel', ((0, shade(wood, -.55)), (.28, wood), (.5, shade(wood, .3)), (.72, wood), (1, shade(wood, -.55))))
    x0, x1, y0, y1 = cx - ln / 2, cx + ln / 2, cy - th / 2, cy + th / 2
    b = path(f'M{x0 + 5} {y0} L{x1 - 5} {y0} Q{x1} {y0} {x1} {cy} Q{x1} {y1} {x1 - 5} {y1} L{x0 + 5} {y1} Q{x0} {y1} {x0} {cy} Q{x0} {y0} {x0 + 5} {y0} Z', f, 'stroke-width="1.4"')
    b += seg(x0 + 2, cy, x1 - 2, cy, th * .34, '#6b6862')
    for k in (-.86, -.66, -.38, 0, .38, .66, .86):
        x = cx + k * ln / 2
        b += seg(x, y0 + .6, x, y0 + th * .3, 0.8) + seg(x, y1 - th * .3, x, y1 - .6, 0.8) + nail(x, cy, '#d8d4c8', .75)
    hy = cy + out * (th / 2 + 2.6)
    return b + ell(cx, hy, 6.5, 3.6, s.grad('#4a3020'), 'stroke-width="1.1"') + ell(cx, hy + out * 1.2, 2.6, 1.8, s.grad(GOLD), 'stroke-width="0.7"')


def fire_back(x, y):
    rnd = random.Random(3)
    b = ''
    for _ in range(11):
        q = rnd.uniform(3.5, 9)
        b += ell(x - rnd.uniform(2, 24), y + rnd.uniform(-20, 20), q, q, '#e2ddd0', 'stroke="none" opacity="0.6"')
    return b + flash(x, y - 8, 8) + flash(x, y + 9, 7)


def rockets(name, fired):
    "Raketový vůz: jednoduchý otevřený rošt, rakety leží celé v drážkách."
    s = Svg()
    wood, dark = '#8a5a2b', '#4f3018'
    ys = [42.5 + i * 7.2 for i in range(7)]
    # oje, náprava a kola
    b = bar(3, 36, 92, 40, 4.4, wood) + bar(3, 92, 92, 88, 4.4, wood) + bar(9, 35, 9, 43, 3.4, dark) + bar(9, 85, 9, 93, 3.4, dark)
    b += bar(60, 26, 60, 102, 4.5, dark) + edge_wheel(s, 27, -1) + edge_wheel(s, 101, 1)
    b += poly_s([(30, 38), (94, 36), (94, 92), (30, 90)], s.grad('#6a4526'))
    for y in ys:
        b += seg(31, y, 93, y, 4.6, '#3a2413') + (seg(36, y, 70, y, 3.4, '#1d120a', 'opacity="0.75"') if fired else '')
    if not fired:
        for i, y in enumerate(ys):
            x1 = 116 + (i % 2) * 5
            b += rod(f'M14 {y} L{x1 - 26} {y}', '#d2a86a', 1.2) + poly_s([(12, y - 3), (22, y), (12, y + 3)], '#b8303a', 'stroke-width="0.7"')
            b += rod(f'M{x1 - 34} {y} L{x1 - 7} {y}', '#c33b2f', 4.0) + seg(x1 - 28, y - 2.4, x1 - 28, y + 2.4, 1.4, GOLD) + seg(x1 - 13, y - 2.4, x1 - 13, y + 2.4, 1.4, GOLD)
            b += poly_s([(x1 - 7, y - 3.4), (x1 + 3, y), (x1 - 7, y + 3.4)], STEEL, 'stroke-width="0.9"')
    for x in (40, 80):
        b += bar(x, 36, x, 92, 4.6, wood) + ''.join(nail(x, y, GOLD, .9) for y in (39, 64, 89))
    b += bar(30, 37, 94, 35, 4, dark) + bar(30, 91, 94, 93, 4, dark)
    if fired:
        b += fire_back(36, 64)
    save_big(name, s, b)
    shadow_file(name, '<rect x="30" y="35" width="66" height="58" rx="6"/><rect x="34" y="19" width="52" height="13" rx="6"/><rect x="34" y="96" width="52" height="13" rx="6"/><rect x="6" y="38" width="28" height="52" opacity="0.45"/>')


knight()
for suffix, fired in (('', False), ('_throw', True)):
    musketeer('musket' + suffix, fired)
    cannon('cannon' + suffix, fired)
    rockets('rockets' + suffix, fired)


# Les: pařez, padlý kmen, poleno, větve, stromek a hájovna.
def ring_end(s, x, y, rx, ry):
    return ell(x, y, rx, ry, s.grad('#d6a96a'), 'stroke-width="1.2"') + ell(x, y, rx * 0.55, ry * 0.55, 'none', 'stroke="#7a5433" stroke-width="0.9"') + ell(x, y, 1, 1, '#7a5433', 'stroke="none"')


s = Svg()
save('stump', s, shadow(32, 52, 17, 4) + path('M21 40 L18 54 Q25 51 27 55 Q32 52 38 55 Q40 51 46 54 L43 40 Z', s.grad('#7a5433'))
     + ring_end(s, 32, 40, 11, 5), px=192, stroke=1.4)
s = Svg()
save('log', s, shadow(32, 42, 27, 5) + path('M10 23 L54 23 L54 41 L10 41 Z', s.grad('#8a5a2b'))
     + line('M16 28 L30 28 M36 33 L50 33 M20 37 L32 37', 1.0, '#5e3d22') + ring_end(s, 10, 32, 5, 9) + ring_end(s, 54, 32, 5, 9), px=192, stroke=1.4)


def leafy_stick(x1, y1, x2, y2, c='#3d7a35'):
    return (rod(f'M{x1} {y1} L{x2} {y2}', '#6b4a2f', 2.0)
            + ''.join(ell(x1 + (x2 - x1) * t + d, y1 + (y2 - y1) * t - d, 4.2, 2.8, c, 'stroke-width="0.8"') for t, d in ((0.55, 3), (0.8, -3), (1.0, 0))))


s = Svg()
save('branches', s, shadow(32, 46, 27, 7) + leafy_stick(8, 46, 46, 30) + leafy_stick(56, 46, 18, 32, '#4b8c3c') + leafy_stick(14, 40, 54, 38) + leafy_stick(48, 50, 24, 36, '#2a6340'), px=192, stroke=1.2)
s = Svg()
trunk = path('M6 56 L92 59 L92 69 L6 73 Z', s.grad('#8a5a2b')) + line('M14 61 L40 62 M48 67 L80 66 M20 68 L34 68', 1.0, '#5e3d22') + ring_end(s, 7, 64.5, 4, 8.5)
trunk += leafy_stick(60, 60, 76, 44) + leafy_stick(66, 68, 80, 84)
trunk += leaves(s, '#3d7a35', ((94, 54, 12), (94, 74, 12), (106, 64, 13), (116, 56, 9), (116, 73, 9), (84, 64, 8)))
save_big('trunk', s, trunk)
s = Svg()
save('sapling', s, shadow(32, 54, 12, 3) + rod('M32 55 L32 34', '#7a5433', 1.6)
     + leaves(s, '#5a9a3f', ((26, 34, 6), (38, 34, 6), (32, 27, 7), (32, 38, 5))), px=192, stroke=1.2)
s = Svg()
body = shadow(33, 57, 31, 5)
body += path('M9 32 L48 32 L48 56 L9 56 Z', s.grad('#8a5f38')) + ''.join(line(f'M9 {y} L48 {y}', 1.4, '#5e3d22') for y in (38, 44, 50))
body += path('M2 34 L28 8 L55 34 L49 35 L28 15 L8 35 Z', '#1f3d26') + path('M8 34 L28 15 L49 34 Z', s.grad('#3f6b3f'))
body += line('M20 25 L37 25 M14 31 L43 31', 0.9, '#1f3d26')
body += path('M22 56 L22 43 Q28 38 34 43 L34 56 Z', '#4a3020') + ell(31, 50, 1, 1, '#d6a04c', 'stroke="none"')
body += line('M28 37 Q22 36 22 30 M22 33 L18 31 M28 37 Q34 36 34 30 M34 33 L38 31', 1.6, '#e8d5a8')
body += path('M38 42 h7 v7 h-7 Z', '#3a281a') + line('M41.5 42 v7 M38 45.5 h7', 0.8, '#d8b878')
body += rod('M57 55 L57 38', '#7a5433', 1.6) + leaves(s, '#5a9a3f', ((53, 39, 5), (60, 39, 5), (57, 33, 6)))
body += path('M50 50 L63 50 L61 58 L52 58 Z', s.grad('#9a6b3c'))
save('lodge', s, body, px=384, stroke=1.2)


# ---------- ikonky surovin ----------
s = Svg()
save('ico_food', s, rod('M40 40 L53 53', '#f2ead6', 5) + ell(52, 58, 5, 5, '#f2ead6') + ell(58, 52, 5, 5, '#f2ead6')
     + path('M8 22 Q9 6 27 6 Q46 8 48 30 Q48 46 34 46 Q10 42 8 22 Z', s.grad('#c4673a'))
     + line('M17 18 Q22 12 30 13', 3, '#f0b487'), px=96, stroke=2.6)
s = Svg()
save('ico_wood', s, ''.join(ell(x, y, 15, 15, s.grad('#8a5a2b')) + ell(x, y, 10.5, 10.5, s.grad('#e0b477'), 'stroke="none"')
                            + ell(x, y, 5.5, 5.5, 'none', 'stroke="#7a5433" stroke-width="2"') + ell(x, y, 1.8, 1.8, '#7a5433', 'stroke="none"')
                            for x, y in ((18, 45), (46, 45), (32, 20))), px=96, stroke=2.4)
s = Svg()
save('ico_branch', s, rod('M8 56 L48 16', '#8a5a2b', 4.5) + rod('M22 42 L20 20', '#8a5a2b', 3) + rod('M34 30 L54 36', '#8a5a2b', 3)
     + ''.join(ell(x, y, 8, 6, s.grad('#5a9a3f')) for x, y in ((20, 15), (51, 13), (54, 40), (12, 32))), px=96, stroke=2.4)


# ---------- ikonky příkazů ----------
s = Svg()
s = Svg()
save('ico_hammer', s, f'<g transform="translate(32 32) rotate(38) scale(2.7) translate(-1.2 6)">{mallet(s, 0, 0)}</g>', px=96, stroke=0.6)
s = Svg()
s = Svg()
save('ico_axe', s, f'<g transform="translate(32 32) rotate(38) scale(2.6) translate(-3.2 6)">{axe(s, 0, 0)}</g>', px=96, stroke=0.6)
s = Svg()
s = Svg()
save('ico_basket', s, f'<g transform="translate(32 32) scale(4.0) translate(0 -5.5)">{basket(s, 0, 0)}</g>', px=96, stroke=0.6)
# dlaň = stát; nejdřív tmavý obrys všech částí, pak výplň, ať ruka drží pohromadě
s = Svg()
fingers = ((22, 17), (29.5, 10), (37, 11.5), (44.5, 18))
palm = 'M18.5 32 L48 32 L47.5 45 Q45.5 57 34 58 Q25 58 20.5 49 Z'
hand = lambda color, extra: ''.join(line(f'M{x} 36 L{x} {y}', 6.4 + extra, color) for x, y in fingers) + line('M24 46 L12.5 33', 7.0 + extra, color)
save('ico_hand', s, hand(O, 3.4) + path(palm, O, f'stroke="{O}" stroke-width="3.4"') + hand('#e3b18a', 0)
     + path(palm, '#e3b18a', 'stroke="none"') + line('M25.8 18 L25.8 34 M33.3 15 L33.3 33 M40.8 18 L40.8 34', 1.3, '#9a6a48')
     + line('M25 43 Q33 40 42 42 M27 49 Q33 46 39 48', 1.2, '#b7835e'), px=96, stroke=0)
s = Svg()
save('ico_ok', s, rod('M13 35 L26 48 L52 18', '#f2ead6', 7), px=96, stroke=2.6)
s = Svg()
save('ico_cancel', s, rod('M18 18 L46 46', '#f2ead6', 7) + rod('M46 18 L18 46', '#f2ead6', 7), px=96, stroke=2.6)
s = Svg()
save('ico_back', s, rod('M24 22 L40 22 Q52 24 52 36 Q52 48 38 48 L26 48', '#f2ead6', 6) + path('M28 9 L10 22 L28 35 Z', '#f2ead6'), px=96, stroke=2.6)
s = Svg()
save('ico_stop', s, path('M22 6 L42 6 L58 22 L58 42 L42 58 L22 58 L6 42 L6 22 Z', s.grad('#c8323c')) + path('M18 27 L46 27 L46 37 L18 37 Z', '#f2ead6'), px=96, stroke=2.6)
