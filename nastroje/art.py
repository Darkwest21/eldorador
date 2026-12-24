# Všechny obrázky v jednom stylu: tmavý obrys, měkké stínování.
# Bojiště: pohled shora, postavy koukají doprava (hra je otáčí za cílem).
# EM: pohled šikmo shora, stín je součástí obrázku.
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
def legs(s, color, pts):
    return ''.join(ell(x, y, 4, 3, shade(color, -0.25)) for x, y in pts)


s = Svg()
c = '#8d9097'
save('wolf', s, path('M17 28 Q4 25 2 32 Q6 37 18 36 Z', s.grad('#767980'))
     + legs(s, c, ((20, 21), (20, 43), (40, 21), (40, 43)))
     + path('M14 32 Q15 21 29 23 Q37 19 45 24 Q50 32 45 40 Q37 45 29 41 Q15 43 14 32 Z', s.grad(c))
     + line('M18 32 Q30 29 42 32', 3.0, shade(c, -0.3))
     + path('M42 24 L45 16 L51 25 Z', s.grad(c)) + path('M42 40 L45 48 L51 39 Z', s.grad(c))
     + path('M42 26 Q52 23 55 28 L63 30 Q65 32 63 34 L55 36 Q52 41 42 38 Q39 32 42 26 Z', s.grad(c))
     + ell(54, 28.5, 1.4, 1.4, '#ffd34d', 'stroke="none"') + ell(54, 35.5, 1.4, 1.4, '#ffd34d', 'stroke="none"') + ell(62.5, 32, 2, 2, O))
s = Svg()
c = '#80563b'
save('boar', s, line('M10 32 Q2 30 4 24', 2.5)
     + legs(s, c, ((18, 17), (18, 47), (40, 18), (40, 46)))
     + path('M8 32 Q9 17 27 17 Q42 16 47 24 Q52 32 47 40 Q42 48 27 47 Q9 47 8 32 Z', s.grad(c))
     + path('M12 32 L18 28 L20 31 L25 27 L28 31 L34 27 L36 31 L42 29 L44 32 L42 35 L36 33 L34 37 L28 33 L25 37 L20 33 L18 36 Z', '#3f2a1c')
     + path('M42 23 L43 14 L50 22 Z', s.grad(c)) + path('M42 41 L43 50 L50 42 Z', s.grad(c))
     + path('M43 23 Q55 22 61 28 L61 36 Q55 42 43 41 Q39 32 43 23 Z', s.grad('#73492f'))
     + ell(60, 32, 3.5, 5, '#d79a86') + ell(61, 30, 0.9, 1.1, O) + ell(61, 34, 0.9, 1.1, O)
     + line('M52 24 Q62 18 63 25', 2.6, '#f4ecd8') + line('M52 40 Q62 46 63 39', 2.6, '#f4ecd8')
     + ell(51, 27, 1.5, 1.5, O) + ell(51, 37, 1.5, 1.5, O))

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
s = Svg()
wheels = ''.join(path(f'M{x} {y} h14 q3 0 3 3 v3 q0 3 -3 3 h-14 q-3 0 -3 -3 v-3 q0 -3 3 -3 Z', s.grad(DARK)) for x, y in ((11, 4), (43, 4), (11, 51), (43, 51)))
save('catapult', s, wheels + path('M6 12 L60 12 L60 19 L6 19 Z M6 45 L60 45 L60 52 L6 52 Z', s.grad(WOOD)) + path('M12 16 L20 16 L20 48 L12 48 Z M46 16 L54 16 L54 48 L46 48 Z', s.grad('#96622f'))
     + rod('M36 18 L36 46', '#c9a06a', 4) + rod('M50 32 L20 32', DARK, 5) + ell(16, 32, 10, 10, s.grad(DARK)) + ell(16, 32, 7, 7, s.grad(STONE))
     + crew(s, '#4a5a7a', 40, 34, k=0.42, hat='cap'), px=192)

# Trakční trebuchet: lidé vpředu tahají za lana krátkého konce, vzadu je prak s kamenem.
s = Svg()
body = path('M10 14 L48 14 L48 20 L10 20 Z M10 44 L48 44 L48 50 L10 50 Z', s.grad(WOOD)) + path('M12 18 L18 18 L18 46 L12 46 Z M42 18 L47 18 L47 46 L42 46 Z', s.grad('#96622f'))
body += path('M26 11 L36 11 L36 23 L26 23 Z M26 41 L36 41 L36 53 L26 53 Z', s.grad(DARK)) + rod('M31 17 L31 47', '#8a8a84', 2.5)
body += line('M45 32 L57 18 M45 32 L57 46', 1.4, '#e0c9a0')
body += rod('M9 32 L45 32', '#b0773c', 5) + line('M9 32 Q2 26 6 24 M9 32 Q2 38 6 40', 1.4, '#e0c9a0') + ell(7, 32, 7.5, 7.5, s.grad(STONE))


def rope_man(x, y, tunic, hair):
    return f'<g transform="translate({x} {y}) rotate(180) scale(0.42) translate(-32 -32)">{man(s, tunic, "", hair=hair, hands=((47, 27), (47, 37)), fur=True)}</g>'


save('trebuchet', s, body + rope_man(57, 17, '#4f7a9a', '#c98a2e') + rope_man(57, 47, '#8a4f3a', '#3b2414'), px=256)

# ---------- EM (šikmo shora) ----------
def shadow(cx, cy, rx, ry):
    return ell(cx, cy, rx, ry, '#000', 'opacity="0.28" stroke="none"')


LEATHER = '#5e3a20'


def axe(s):
    return (rod('M44.5 55 L49.5 14', WOOD, 1.9)
            + path('M47 14 Q52 8 59 13.5 Q60 19 57 22 L49 20.5 L47.5 19 Z', s.grad(STONE)) + line('M58 14 Q56 18 57 21', 0.6, '#e4e4dc')
            + line('M47 15 L52 20 M47.2 19 L51.5 15', 1.2, '#d9c3a0'))


def settler(name, fur='#96653a', hair='#3f2714', tool=axe, female=False, beard=True, band='#a2432f', back=None, cloak=None):
    """Osadník šikmo shora. tool se drží v pravé ruce, back se kreslí za zády."""
    s = Svg()
    skin, leather = '#dfae80', LEATHER
    body = shadow(32, 60, 15, 3.2)
    if back:
        body += back(s)
    if cloak:
        body += path('M24 21 L40 21 Q48 34 47 52 Q32 57 17 52 Q16 34 24 21 Z', s.grad(cloak))
    # vlasy vzadu
    body += path('M26 7 Q19 18 21 33 L28 28 L36 28 L43 33 Q45 18 37 7 Z' if female else 'M26 8 Q22 17 24 23 L30 21 L36 21 L40 22 Q41 15 37 8 Z', s.grad(hair))
    # nohy a boty s ovinkami
    body += path('M25.5 38 L31.5 39 L29.5 48 L29 55 L24 55 L23.5 48 Z', s.grad(skin)) + path('M32.5 39 L38.5 38 L40 47 L41 55 L36 55 L34.5 48 Z', s.grad(skin))
    body += path('M23.6 49 L29.4 49 L29 56 L30 60 L20.5 60 Q20 57 24 55.5 Z', s.grad(leather)) + path('M35 49 L40.3 49 L41 55.5 Q45 57 44.5 60 L35 60 L36 56 Z', s.grad(leather))
    body += line('M23.8 50.5 L29.2 52.5 M29 50.5 L24 54 M35.3 50.5 L40.7 52.5 M40.3 50.5 L35.8 54', 0.8, '#d9c3a0')
    # levá paže
    arm = ('M25 21.5 Q20 23 19.5 29 L17 34 L16.8 41 L19.4 41 L21 35 L24.5 29.5 L27 23.5 Z' if female
           else 'M23.5 21 Q18 22 17.5 28 L15 33 L15.5 41 L18.8 41 L19.8 34 L23 29 L26 23 Z')
    body += path(arm, s.grad(skin)) + path('M15.8 37.5 L19.7 38 L19.5 40.3 L16 40.2 Z', leather, 'stroke-width="0.8"') + ell(17.8, 43, 2.3, 2.7, skin)
    # krk, trup, kožešina
    body += path('M29 16 L35 16 L35 21 L40 22 Q42 25 40 29 L38.5 35 L25.5 35 L24 29 Q22 24 25 21.5 L29 20.5 Z', s.grad(skin))
    if female:
        body += path('M27 21 Q32 25 37 21 L40 23 Q41 27 38 32 L37.5 35 L43 50 L38.5 48.5 L35 51 L31.5 48.5 L27.5 51 L25 48.5 L21 50 L26.5 35 L26 32 Q23 27 24 23 Z', s.grad(fur))
        body += line('M28 40 l-2 6 M32 40 l0 7 M36 40 l2 6', 0.8, '#5a3718')
        body += line('M27 21 Q32 25 37 21', 1.6, '#d9b98c')
    else:
        body += line('M32 24 L32 30 M27 26 Q30 28 32 25.5', 0.7, '#a9744c')
        body += path('M35 20.5 L40.5 21.5 Q43 24 40.5 28 L38.5 35 L42 46 L38.5 44 L36 48 L32.5 44.5 L29 48.5 L26.5 44 L22.5 46 L25.5 35 L24 29 L27 29 Q32 27 35 20.5 Z', s.grad(fur))
        body += line('M27.5 39 l-1 4 M31 40 l0 4 M35 39 l1 4.5 M38 38 l2 4 M36 25 l2 3 M33 30 l1 3', 0.8, '#5a3718')
        body += line('M24.5 29.5 L27 29 Q32 27 35 20.5', 2.0, '#d9b98c')
    # opasek a váček
    body += path('M25.5 34 L38.5 34 L39 37.5 L25 37.5 Z', s.grad(leather)) + ell(32, 35.8, 1.8, 1.8, '#d8c9a8', 'stroke-width="0.8"')
    body += path('M35.5 37.5 L40 37.5 Q42 42 39.5 44 Q36 45 35 42 Z', s.grad('#b08550'))
    # náhrdelník
    body += line('M28.5 20 Q32 26 36.5 20.5', 0.7, leather)
    if female:
        body += ''.join(ell(x, y, 1.1, 1.1, c, 'stroke-width="0.4"') for x, y, c in ((30, 22.6, '#c8323c'), (32.4, 23.4, '#f2ead6'), (34.6, 22.6, '#c8323c')))
    else:
        body += ''.join(path(f'M{x-0.9} {y} L{x+0.9} {y} L{x} {y+2.6} Z', '#f2ead6', 'stroke-width="0.5"') for x, y in ((30, 22.4), (32.3, 23.2), (34.5, 22.3)))
    if tool:
        body += tool(s)
    # pravá paže
    body += path('M40 21 Q45 22 46.5 27 L50 32 L48.5 38 L45 37.5 L45.5 33 L41.5 30 L38.5 25 Z', s.grad(skin))
    body += path('M45.2 34.5 L49.2 35 L48.6 37.6 L45 37.2 Z', leather, 'stroke-width="0.8"') + ell(46.8, 39, 2.6, 2.7, skin)
    # hlava
    body += path('M26.5 9 Q27 4.5 32 4.5 Q37.5 4.5 37.5 10 L37 14 Q35.5 18.5 32 19 Q28.5 18.5 27 14 Z', s.grad(skin))
    if beard:
        body += path('M27 12.5 Q27.5 19.5 32 20.5 Q36.8 19.5 37 12.5 Q35.5 15.5 33.5 15.2 Q32 14.2 30.5 15.2 Q28.5 15.5 27 12.5 Z', s.grad(hair), 'stroke-width="0.8"')
        body += line('M30.8 16.6 L33.2 16.6', 0.7, '#e7b98e')
    else:
        body += line('M30.5 16 Q32 17.2 33.6 16', 0.8, '#8a4434')
    body += line('M28.6 9.6 L30.8 10 M33.4 10 L35.6 9.6', 0.7 if female else 0.9)
    body += ell(29.9, 11.4, 0.75, 0.85, O, 'stroke="none"') + ell(34.3, 11.4, 0.75, 0.85, O, 'stroke="none"') + line('M32 11.5 L31.4 13.6 L32.6 13.8', 0.6, '#a9744c')
    body += path('M25.8 11 Q24 2 32 2.5 Q40 2 38.6 12 Q37.5 6.5 34 7 Q30 8.5 26.8 7.5 Z', s.grad(hair))
    if female:
        body += path('M26.5 10 Q22 20 24.5 30 L27 29 Q25.5 20 28 12 Z', s.grad(hair), 'stroke-width="0.8"') + line('M23.8 26 L27 25.3', 1.4, band)
    body += line('M26.3 8 Q32 6.3 38 8', 1.5, band)
    save(name, s, body, px=256, stroke=1.1)


def basket(s):
    return (path('M41 40 L55 40 L53 51 Q48 54 43 51 Z', s.grad('#c49a56')) + line('M42 44 L54 44 M42.5 48 L53.5 48 M45 40 L45.5 52 M50.5 40 L50 52', 0.6, '#7a5a28')
            + ''.join(ell(x, y, 2.1, 2.1, s.grad('#c8323c'), 'stroke-width="0.6"') for x, y in ((44, 39), (48, 38), (52, 39), (46, 37), (50.5, 36.5)))
            + line('M42 40 Q48 31 54 40', 1.2, DARK))


def bow(s):
    return rod('M46 10 Q60 34 46 57', '#8a5a2b', 2.0) + line('M46 10 L46 57', 0.6, '#eee6d0')


def quiver(s):
    return (path('M17 17 L24 14 L33 36 L27 39 Z', s.grad('#7a4a28'))
            + ''.join(line(f'M{x} {y} l-3 -8', 0.9, WOOD) + path(f'M{x-4.6} {y-6} l1.2 -4 l1.8 2.6 Z', '#d8d0c0', 'stroke-width="0.5"') for x, y in ((19.5, 16), (22.5, 15))))


def mallet(s):
    return rod('M45.5 52 L49 22', WOOD, 2.0) + path('M41.5 14 L57 16 L56 26 L40.5 24 Z', s.grad('#96622f')) + line('M45 14.5 L44 24.3 M53 15.5 L52 25.5', 0.8, DARK)


def pick(s):
    return (rod('M45.5 54 L49 18', WOOD, 2.0) + path('M37 23 Q48 9 61 24 Q50 16 40 26 Z', s.grad('#d8cfb4'))
            + line('M47 16 L51 21 M51 16.5 L47 20.5', 1.1, LEATHER))


def staff(s):
    return (rod('M47 58 L47 9', '#7a5433', 2.0) + ell(47, 8, 3.6, 3.6, s.grad(STONE))
            + line('M47 11 l-4 7 M47 11 l3 8', 0.7, LEATHER) + path('M41.5 17 l3 0.5 l-2.8 5 Z', '#a2432f', 'stroke-width="0.6"'))


settler('worker')
settler('gatherer', fur='#a8793f', hair='#8a4a1e', tool=basket, female=True, beard=False, band='#3f7a4a')
settler('hunter', fur='#5f6a3a', hair='#2a1c10', tool=bow, beard=True, band='#3f6b3f', back=quiver)
settler('builder', fur='#8a5a46', hair='#a5601e', tool=mallet, band='#c9a06a')
settler('mason', fur='#6f6a62', hair='#5a3a1e', tool=pick, band='#4f6a8a')
settler('elder', fur='#8a7350', hair='#c9c6bd', tool=staff, band='#7a2a30', cloak='#7a3b32')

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
save('tree', s, shadow(34, 58, 19, 5)
     + path('M28 59 Q31 52 30 38 L35 38 Q34 52 38 59 Q33 57 28 59 Z', s.grad('#7a5433'))
     + leaves(s, '#3d7a35', ((20, 31, 11), (44, 31, 11), (32, 36, 11), (23, 19, 12), (41, 19, 12), (32, 13, 11), (32, 26, 13)))
     + line('M20 24 q4 -4 8 -1 M36 17 q4 -3 8 1 M27 35 q5 3 9 0 M40 30 q3 3 7 1', 1.1, '#25522a'), px=320, stroke=1.0)
s = Svg()
save('tree2', s, shadow(34, 58, 16, 4.5)
     + path('M29 59 L30 48 L35 48 L36 59 Z', s.grad('#6b4a2f'))
     + ''.join(path(f'M32 {t} Q{32+w*0.45} {b-6} {32+w} {b} Q{32} {b+6} {32-w} {b} Q{32-w*0.45} {b-6} 32 {t} Z', s.grad(c))
               for t, b, w, c in ((22, 49, 19, '#24573a'), (12, 37, 16, '#2a6340'), (2, 25, 12, '#317046'))), px=320, stroke=1.0)
s = Svg()
save('rock', s, shadow(33, 52, 28, 6)
     + path('M5 49 L11 34 L23 24 L34 30 L36 50 Q20 55 5 49 Z', s.grad('#9b9c96')) + path('M28 50 L32 34 L44 27 L56 36 L60 49 Q44 55 28 50 Z', s.grad('#8b8d88'))
     + line('M11 34 L22 37 L34 30 M32 34 L45 39 L56 36', 1.0, '#d4d4cc') + ell(17, 47, 5, 2.2, '#5f8a3a', 'stroke="none"'), px=192, stroke=1.4)
s = Svg()
save('berry', s, shadow(32, 52, 25, 5)
     + leaves(s, '#4b8c3c', ((18, 43, 10), (32, 36, 13), (47, 42, 11), (32, 46, 10)))
     + ''.join(ell(x, y, 2.8, 2.8, s.grad('#c8323c')) for x, y in ((17, 41), (27, 33), (39, 36), (31, 45), (47, 43), (23, 48), (40, 49))), px=192, stroke=1.0)


s = Svg()
body = path('M8 24 L56 24 Q61 24 61 30 L62 52 Q62 58 56 58 L8 58 Q2 58 2 52 L3 30 Q3 24 8 24 Z', s.grad('#8a5f38'))
body += ''.join(line(f'M6 {y} L58 {y}', 1.6, '#5e3d22') for y in (31, 39, 47, 55))
for row, (y, c) in enumerate(((30, '#e0b64a'), (38, '#e0b64a'), (46, '#6f9a3a'), (54, '#6f9a3a'))):
    for x in range(9, 58, 7):
        body += line(f'M{x} {y} l-2 -6 M{x} {y} l0 -7 M{x} {y} l2 -6', 1.0, c)
        if row < 2:
            body += ell(x, y - 7.5, 1.1, 2.0, '#f0cc62', 'stroke="none"')
body += ''.join(rod(f'M{x} 25 L{x} 17', WOOD, 1.6) for x in (5, 18, 32, 46, 59)) + rod('M5 20 L59 20', WOOD, 1.2)
save('farm', s, body, px=384, stroke=1.2)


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
