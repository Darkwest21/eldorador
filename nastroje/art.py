# Všechny obrázky v jednom stylu: tmavý obrys, měkké stínování.
# Kreslí do složky kresby/, do hry je skládá nastroje/listy.py (všechno najednou: nastroje/kresby.sh).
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
    pathlib.Path(f'kresby/{name}.svg').write_text(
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


def turned(part, angle, cx=29, cy=40):
    return f'<g transform="rotate({angle} {cx} {cy})">{part}</g>'


def around(x, y, angle, cx=29, cy=40):
    c, k = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    return round(cx + (x - cx) * c - (y - cy) * k, 1), round(cy + (x - cx) * k + (y - cy) * c, 1)


def fighter(name, tunic, make, hands=((44, 23), (44, 41)), thrust=False, **kw):
    """Bojovník zblízka: klid, tři snímky nápřahu (_a) a tři úderu (_b)."""
    s = Svg()
    save(name, s, man(s, tunic, make(s), hands=hands, **kw))
    left, (bx, by) = hands
    for i, k in enumerate((-4, -8, -11, 11, 16, 7) if thrust else (24, 52, 70, -10, -48, -26)):
        s = Svg()
        weapon = make(s)
        if thrust:
            hand, weapon = (bx + k, by - k * 0.27), f'<g transform="translate({k} {-k * 0.27:.1f})">{weapon}</g>'
        else:
            hand, weapon = around(bx, by, k), turned(weapon, k)
        save(f'{name}_{"a" if i < 3 else "b"}{i % 3}', s, man(s, tunic, weapon, hands=(left, hand), **kw))


def shooter(name, tunic, poses, **kw):
    """Střelec: poses = přípona -> (zbraň, ruce)."""
    for suffix, (make, hands) in poses.items():
        s = Svg()
        save(name + suffix, s, man(s, tunic, make(s), hands=hands, **kw))


fighter('club', '#a86a3a', lambda s: path('M41 41 L58 20 Q63 16 63 23 Q63 30 56 31 L46 45 Z', s.grad('#96622f')) + ell(58, 24, 1.3, 1.3, DARK), fur=True, hair='#3b2414')
fighter('axe', '#8f6a44', lambda s: rod('M38 46 L55 22', WOOD, 3.5) + stone_head(s, [(48, 18), (59, 13), (62, 27), (55, 28)]), fur=True, hair='#2e2018')
fighter('spear', '#9a4f3a', lambda s: rod('M1 52 L57 35', WOOD, 3) + stone_head(s, [(53, 31), (65, 32), (56, 40)]), hat='cap', hands=((42, 24), (40, 40)), thrust=True,
        extra=ell(40, 16, 9, 9, '#b98d55') + ell(40, 16, 5.5, 5.5, '#9a4f3a') + ell(40, 16, 2.2, 2.2, '#d8d0c0'))
def dagger_blade(s, x, y):
    """Krátká dýka od ruky dopředu: čepel, záštita, hlavice."""
    return (blade(s, BRONZE, [(x + 2, y - 3.6), (x + 10, y - 2), (x + 15, y), (x + 10, y + 2), (x + 2, y + 3.6)])
            + line(f'M{x + 3} {y} L{x + 10} {y}', 0.9, shade(BRONZE, -0.4)) + rod(f'M{x + 1.5} {y - 5} L{x + 1.5} {y + 5}', DARK, 2.2)
            + ell(x - 3, y, 2, 2, BRONZE))


def two_daggers():
    """Dvě dýky: nápřah oběma, údery se střídají."""
    for suffix, (up, down) in zip(('', '_a0', '_a1', '_a2', '_b0', '_b1', '_b2'),
                                  ((0, 0), (-4, -4), (-7, -7), (-9, -9), (5, -4), (3, 5), (-4, 5))):
        s = Svg()
        weapon = dagger_blade(s, 42 + up, 23) + dagger_blade(s, 42 + down, 41)
        save('dagger' + suffix, s, man(s, '#8a3434', weapon, hat='cap', hands=((41 + up, 23), (41 + down, 41))))


def great_sword():
    """Obouruční meč: klid, tři snímky nápřahu a tři úderu; u každého úhel, místo jílce a délka čepele."""
    steel = '#c3c9ce'
    for suffix, (angle, x, y, long) in zip(('', '_a0', '_a1', '_a2', '_b0', '_b1', '_b2'),
                                           ((50, 44, 30, 29), (72, 43, 31, 29), (100, 40, 32, 29), (125, 38, 33, 29),
                                            (10, 34, 32, 29), (-35, 37, 34, 29), (-12, 34, 33, 29))):
        s = Svg()
        tip = x + long
        sword = (blade(s, steel, [(x + 2, y - 5), (tip - 6, y - 5), (tip, y), (tip - 6, y + 5), (x + 2, y + 5)])
                 + line(f'M{x + 4} {y} L{tip - 7} {y}', 0.9, shade(steel, -0.4)) + rod(f'M{x + 1} {y - 10} L{x + 1} {y + 10}', DARK, 2.8)
                 + rod(f'M{x - 8} {y} L{x} {y}', DARK, 2.6) + ell(x - 9.5, y, 2.4, 2.4, steel))
        back = around(x - 7, y, angle, x, y)
        save('sword' + suffix, s, man(s, '#7a2a30', turned(sword, angle, x, y), hat='helmet', hands=(back, (x, y))))


two_daggers()
great_sword()


def held_stone(dx, dy):
    return lambda s: stone_head(s, [(43 + dx, 36 + dy), (50 + dx, 34 + dy), (54 + dx, 40 + dy), (50 + dx, 47 + dy), (43 + dx, 45 + dy)])


nothing = lambda s: ''
shooter('stone', '#4f7a9a', {'': (held_stone(0, 0), ((43, 22), (45, 43))), '_a0': (held_stone(-10, 11), ((44, 22), (35, 54))), '_a1': (held_stone(-20, 14), ((45, 21), (25, 57))),
                             '_throw': (nothing, ((38, 18), (57, 36)))}, hair='#c98a2e')


def whirl(angle):
    """Prak se točí kolem ruky."""
    x, y = around(41, 57, angle, 45, 41)
    a, b = around(56, 56, angle, 45, 41), around(60, 50, angle, 45, 41)
    pts = [around(px, py, angle, 45, 41) for px, py in ((36, 55), (43, 54), (45, 60), (38, 62))]
    return lambda s: line(f'M45 41 Q{a[0]} {a[1]} {x} {y} M45 41 Q{b[0]} {b[1]} {x} {y}', 1.6, '#e0c9a0') + stone_head(s, pts)


shooter('sling', '#5f7f4a', {'': (whirl(0), ((43, 22), (45, 41))), **{f'_a{i}': (whirl(-90 * (i + 1)), ((43, 22), (45, 41))) for i in range(4)},
                             '_throw': (lambda s: line('M52 39 Q58 38 64 34 M52 39 Q58 42 63 41', 1.6, '#e0c9a0'), ((40, 19), (52, 39)))}, hair='#7a3d1e')


def javelin(k):
    return lambda s: (f'<g transform="translate({k} 0)">' + rod('M12 46 L58 44', WOOD, 2.6) + stone_head(s, [(56, 40), (64, 44), (56, 48)])
                      + rod('M24 48 L44 46', HIDE, 3.5) + poly([(12, 42), (17, 46), (12, 50)], '#d8d0c0') + '</g>')


shooter('atlatl', '#8a6a3a', {'': (javelin(0), ((42, 22), (38, 46))), '_a0': (javelin(-7), ((44, 21), (31, 47))), '_a1': (javelin(-13), ((46, 20), (25, 48))),
                              '_throw': (lambda s: rod('M50 42 L64 34', HIDE, 3.5), ((36, 17), (52, 41)))}, hat='cap',
        extra=''.join(rod(f'M{x} 8 L{x + 20} 58', WOOD, 1.8) + poly([(x - 3, 9), (x - 2, 1), (x + 3, 7)], STONE) for x in (8, 14, 20)))

QUIVER = path('M8 40 L24 48 L21 54 L6 46 Z', '#7a4a28') + line('M7 45 L3 43 M8 48 L4 47', 1.6, '#d8d0c0')


def bow_drawn(pull, arrow=True):
    """pull = kam je natažená tětiva (x)."""
    return lambda s: (rod('M40 10 Q62 32 40 54', '#8a5a2b', 3.2) + line(f'M40 10 L{pull} 33 L40 54', 1.0, '#eee6d0')
                      + (line(f'M{pull} 33 L{pull + 28} 32', 2.0, WOOD) + poly([(pull + 26, 29), (pull + 32, 32), (pull + 26, 35)], STONE) if arrow else ''))


shooter('bow', '#3f6b3f', {'': (bow_drawn(32), ((50, 31), (34, 35))), '_a0': (bow_drawn(40), ((50, 31), (41, 35))), '_a1': (bow_drawn(36), ((50, 31), (37, 35))),
                           '_throw': (bow_drawn(40.5, False), ((50, 31), (27, 40)))}, hair='#c9672a', extra=QUIVER)


def crossbow_drawn(pull, bolt=True):
    return lambda s: (path('M30 29 L58 29 L58 36 L30 36 Z', s.grad('#8a5a2b')) + rod('M48 12 Q62 32 48 53', '#5b5b58', 3.6)
                      + line(f'M48 12 L{pull} 32 L48 53', 1.2, '#eee6d0') + (poly([(57, 29), (64, 32), (57, 35)], STONE) if bolt else ''))


shooter('crossbow', '#6a4f7a', {'': (crossbow_drawn(38), ((48, 26), (36, 38))), '_a0': (crossbow_drawn(45, False), ((48, 26), (44, 35))), '_a1': (crossbow_drawn(40, False), ((48, 26), (40, 35))),
                                '_throw': (crossbow_drawn(49, False), ((48, 26), (36, 38)))}, hat='helmet')

# zvířata na bojišti: nastroje/art_zvirata.py

# ---------- past a tábor shora ----------
def pale(s, x, y, k=1.0):
    """Zaostřený kůl zaražený šikmo do země, hrot míří vlevo proti nepřátelům. (x, y) je pata."""
    def p(pts, fill, extra=''):
        return path('M' + ' L'.join(f'{x + dx * k:.1f} {y + dy * k:.1f}' for dx, dy in pts) + ' Z', fill, extra)
    out = p([(-2, 3), (-30, 9), (-26, 13), (2, 8)], '#000000', 'stroke="none" opacity="0.25"')
    out += ell(x, y + 3 * k, 11 * k, 6 * k, s.grad('#6b4a2f'))
    # kmen a ořezaný hrot
    out += p([(-20, -24), (-12, -28), (7, -1), (6, 4), (-1, 6), (-5, 3)], s.grad(WOOD))
    out += p([(-31, -38), (-20, -24), (-16, -27), (-12, -28)], '#f0d9ac')
    out += line(f'M{x - 27 * k:.1f} {y - 34 * k:.1f} L{x - 16 * k:.1f} {y - 27 * k:.1f}', 1.0, '#b98d55')
    out += line(f'M{x - 14 * k:.1f} {y - 19 * k:.1f} L{x - 3 * k:.1f} {y - 3 * k:.1f} M{x - 9 * k:.1f} {y - 21 * k:.1f} L{x} {y - 9 * k:.1f}', 1.0, DARK)
    out += ell(x - 3 * k, y + 5 * k, 8 * k, 2.6 * k, s.grad('#8a6a44'), 'stroke-width="1.2"')
    return out

s = Svg()
BLOOD, GORE = '#b0150d', '#6e0c08'


def drips(seed, x, y, spread_x, spread_y, n, big=2.4):
    """Kaluž a cákance krve."""
    r = random.Random(seed)
    out = ell(x, y, spread_x * 0.8, spread_y * 0.6, GORE, 'stroke="none" opacity="0.92"')
    out += ell(x - spread_x * 0.2, y - 0.6, spread_x * 0.45, spread_y * 0.3, BLOOD, 'stroke="none"')
    for _ in range(n):
        out += ell(round(x + r.uniform(-spread_x, spread_x), 1), round(y + r.uniform(-spread_y, spread_y), 1),
                   round(r.uniform(0.8, big), 1), round(r.uniform(0.7, big * 0.8), 1), r.choice((BLOOD, GORE)), 'stroke="none"')
    return out


def sharp(s, x, y, tx, ty, w, blood=0.0):
    """Ořezaný kůl od paty (x, y) ke špičce (tx, ty); blood = jak velký kus od špičky je od krve (0 až 1)."""
    a = math.atan2(ty - y, tx - x)
    d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))

    def at(back, side):
        return (round(tx - d[0] * back + n[0] * side, 1), round(ty - d[1] * back + n[1] * side, 1))

    length = math.hypot(tx - x, ty - y)
    cut = min(w * 1.8, length * 0.6)
    out = poly([(round(x + n[0] * w / 2, 1), round(y + n[1] * w / 2, 1)), at(cut, w / 2), at(cut, -w / 2),
                (round(x - n[0] * w / 2, 1), round(y - n[1] * w / 2, 1))], s.grad(WOOD))
    out += poly([at(cut, w / 2), at(0, 0), at(cut, -w / 2), at(cut * 0.78, -w * 0.12)], '#f5dfae')
    # léta dřeva a kůra
    out += line(f'M{at(cut + 2, w * 0.2)[0]} {at(cut + 2, w * 0.2)[1]} L{at(length - 3, w * 0.2)[0]} {at(length - 3, w * 0.2)[1]}', w * 0.1, DARK)
    out += line(f'M{at(cut + 5, -w * 0.22)[0]} {at(cut + 5, -w * 0.22)[1]} L{at(length * 0.7, -w * 0.22)[0]} {at(length * 0.7, -w * 0.22)[1]}', w * 0.08, '#c9985c')
    if blood:
        end = cut * (0.55 + 0.45 * blood) + length * 0.3 * blood
        edge = min(end, cut)
        half = w / 2 * edge / cut
        pts = [at(0, 0), at(edge, half)]
        if end > cut:
            pts += [at(end * 0.95, w * 0.42), at(end * 0.72, w * 0.18), at(end, w * 0.02), at(end * 0.78, -w * 0.2), at(end * 0.92, -w * 0.45)]
        else:
            pts += [at(edge * 1.25, w * 0.08)]
        pts += [at(edge, -half)]
        out += path('M' + ' L'.join(f'{px} {py}' for px, py in pts) + ' Z', BLOOD, f'stroke="{O}" stroke-width="0.8"')
        out += line(f'M{at(2, 0.3)[0]} {at(2, 0.3)[1]} L{at(edge * 0.8, half * 0.45)[0]} {at(edge * 0.8, half * 0.45)[1]}', 1.0, '#ff6a52')
        # kapky stékající po dřevě
        for back, side, size in ((end + 2.5, -w * 0.2, 1.7), (end * 0.9 + 6, w * 0.28, 1.3)):
            if blood > 0.4 and back < length - 2:
                px, py = at(back, side)
                out += ell(px, py, size, size * 1.25, BLOOD, 'stroke="none"')
    return out


def stump(s, x, y, tx, ty, w, blood=0.0):
    """Kůl s hlínou u paty a stínem."""
    out = ell(x, y + 2, w * 0.95, w * 0.5, s.grad('#6b4a2f'))
    out += sharp(s, x, y, tx, ty, w, blood)
    out += ell(x - 1, y + 3, w * 0.62, w * 0.22, s.grad('#8a6a44'), 'stroke-width="1.2"')
    return out


def rope(x, y, tx, ty, w, where, turns=3):
    """Provaz omotaný kolem kůlu; where = kde mezi patou (0) a špičkou (1)."""
    a = math.atan2(ty - y, tx - x)
    d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    out = ''
    for i in range(turns):
        cx = x + (tx - x) * where + d[0] * i * w * 0.2
        cy = y + (ty - y) * where + d[1] * i * w * 0.2
        out += rod(f'M{cx + n[0] * w * 0.56:.1f} {cy + n[1] * w * 0.56:.1f} L{cx - n[0] * w * 0.56 + d[0] * w * 0.12:.1f} {cy - n[1] * w * 0.56 + d[1] * w * 0.12:.1f}', '#d9c79a', w * 0.11)
    return out


def barbs(x, y, tx, ty, w):
    """Zpětné háky vyřezané po stranách kůlu, od krve."""
    a = math.atan2(ty - y, tx - x)
    d, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    out = ''
    for where, side in ((0.42, 1), (0.54, -1), (0.62, 1)):
        px, py = x + (tx - x) * where, y + (ty - y) * where

        def at(along, off):
            return (round(px + d[0] * along + n[0] * off * side, 1), round(py + d[1] * along + n[1] * off * side, 1))

        out += poly([at(-w * 0.08, w * 0.46), at(-w * 0.45, w * 1.02), at(w * 0.34, w * 0.46)], BLOOD)
    return out


def pebbles(s, spots):
    return ''.join(ell(x, y, r, r * 0.75, s.grad('#a7a7a0'), 'stroke-width="1.1"') for x, y, r in spots)


def old_skull(s, x, y):
    out = ell(x, y, 5.2, 4.6, s.grad('#e9e0c6'), 'stroke-width="1.2"')
    out += path(f'M{x - 3} {y + 3} L{x + 3} {y + 3} L{x + 2} {y + 6.4} L{x - 2} {y + 6.4} Z', '#d8ceb0', 'stroke-width="0.9"')
    out += ell(x - 2.1, y - 0.4, 1.4, 1.6, '#2e1d10', 'stroke="none"') + ell(x + 2.3, y - 0.4, 1.4, 1.6, '#2e1d10', 'stroke="none"')
    return out


def one_stake(level):
    """Kůl jednoho stupně: 1 čistý, 2 s provazem a napůl od krve, 3 s ostny, lebkou a celý od krve."""
    s = Svg()
    x, y, tx, ty, w = 45, 49, 9, 6, 15
    body = ell(30, 52, 21, 8, '#000000', 'stroke="none" opacity="0.3"')
    if level == 2:
        body += drips(5, 22, 52, 14, 6, 8, 2.6)
    if level == 3:
        body += drips(7, 24, 51, 22, 10, 18, 3.2) + drips(9, 49, 27, 9, 9, 7, 2.4)
    body += stump(s, x, y, tx, ty, w, (0, 0.45, 1.0)[level - 1])
    if level >= 2:
        body += rope(x, y, tx, ty, w, 0.2) + pebbles(s, ((57, 52, 4), (35, 58, 3.2), (59, 43, 2.6)))
    if level == 3:
        # pořád jeden kůl: přibyly zpětné háky, lebka a kost
        body += barbs(x, y, tx, ty, w)
        body += rod('M45 59 L57 55', '#e9e0c6', 1.6) + ell(45, 59, 1.8, 1.8, '#e9e0c6', 'stroke-width="0.8"') + ell(57.5, 54.8, 1.8, 1.8, '#e9e0c6', 'stroke-width="0.8"')
        body += old_skull(s, 13, 51) + drips(13, 36, 58, 6, 3, 4, 1.8)
    return s, body


def three_stakes(level):
    """Vyvinuté kůly: tři vedle sebe; 1 bez krve, 2 napůl, 3 celé od krve."""
    s = Svg()
    body = ell(31, 52, 28, 9, '#000000', 'stroke="none" opacity="0.3"')
    if level == 2:
        body += drips(15, 20, 53, 14, 6, 8, 2.4)
    if level == 3:
        body += drips(17, 24, 51, 24, 10, 20, 3.0) + drips(19, 50, 24, 10, 9, 7, 2.2)
    blood = (0, 0.45, 1.0)[level - 1]
    # vedle sebe s mezerou, hroty nakloněné proti nepřátelům
    for x, y, tx, ty in ((21, 50, 9, 17), (38, 57, 25, 8), (55, 50, 42, 17)):
        body += stump(s, x, y, tx, ty, 9, blood)
        if level >= 2:
            body += rope(x, y, tx, ty, 9, 0.2)
    if level >= 2:
        body += pebbles(s, ((28, 55, 3), (48, 58, 2.8), (60, 34, 2.4)))
    if level == 3:
        body += old_skull(s, 8.5, 52) + drips(21, 20, 60, 8, 3, 4, 1.8)
    return s, body


for level, suffix in ((1, ''), (2, '_2'), (3, '_3')):
    save('stake' + suffix, *one_stake(level))
    save('stakes' + suffix, *three_stakes(level))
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

# ---------- stroje shora ----------
def crew(s, tunic, x, y, k=0.55, **kw):
    return f'<g transform="translate({x} {y}) scale({k})">{man(s, tunic, **kw)}</g>'


def string(x1, y1, pull, y2, w=1.2):
    return line(f'M{x1} {y1} L{pull} 32 L{x1} {y2}', w, '#eee6d0')


# přípona, o kolik je povolená tětiva a jestli je založená šipka
for suffix, loose, bolt in (('', 0.0, True), ('_a0', 0.6, False), ('_a1', 0.15, False), ('_throw', 1.0, False)):
    s = Svg()
    save('gastraphetes' + suffix, s, man(s, '#6a5a3a', path('M32 29 L60 29 L60 35 L32 35 Z', s.grad(WOOD)) + path('M30 24 L35 24 L35 40 L30 40 Z', s.grad(DARK))
         + rod('M46 4 Q66 32 46 60', '#8a5a2b', 4.5) + string(46, 4, 38 + 9 * loose, 60) + (poly([(56, 27), (64, 32), (56, 37)], STONE) if bolt else ''), hat='cap', hands=((47, 25), (44 - 4 * loose, 39))), px=192)
    s = Svg()
    save('oxybeles' + suffix, s, rod('M38 32 L22 12 M38 32 L22 52 M38 32 L60 32', DARK, 3)
         + path('M14 28 L58 28 L58 36 L14 36 Z', s.grad(WOOD)) + rod('M42 3 Q66 32 42 61', '#8a5a2b', 4.5) + string(42, 3, 22 + 21 * loose, 61)
         + (poly([(55, 28), (64, 32), (55, 36)], BRONZE) if bolt else '') + ell(17, 32, 4, 4, DARK) + crew(s, '#4a6a6a', -4 - 2 * loose, 15, hair='#7a3d1e'), px=192)
    s = Svg()
    bend = 8 * loose
    save('balista' + suffix, s, path('M8 27 L58 27 L58 37 L8 37 Z', s.grad(WOOD)) + path('M36 8 L48 8 L48 26 L36 26 Z', s.grad(HIDE)) + path('M36 38 L48 38 L48 56 L36 56 Z', s.grad(HIDE))
         + ell(42, 17, 4, 6, s.grad('#8a5a2b')) + ell(42, 47, 4, 6, s.grad('#8a5a2b')) + line('M38 12 L46 12 M38 22 L46 22 M38 42 L46 42 M38 52 L46 52', 1.6)
         + rod(f'M42 16 Q{30 + bend} 12 {24 + bend} 2', DARK, 4) + rod(f'M42 48 Q{30 + bend} 52 {24 + bend} 62', DARK, 4) + string(24 + bend, 2, 16 + 17 * loose, 62, 1.4)
         + (path('M16 30.5 L62 30.5 L62 33.5 L16 33.5 Z', '#8a8a84') + poly([(56, 27), (64, 32), (56, 37)], STONE) if bolt else '') + crew(s, '#7a4a3a', -6 - 2 * loose, 14, hat='helmet'), px=192)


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


def basket(s, x, y, full=True):
    """Pletený košík s bobulemi (nebo prázdný)."""
    body = (haft(f'M{x - 5.2} {y + 4} Q{x - 4.6} {y - 2.4} {x} {y - 0.8} Q{x + 4.6} {y - 2.4} {x + 5.2} {y + 4}', 0.9, '#7a5a30')
            + (''.join(dot(x + a, y + b, 1.5, 1.5, '#8e2b33', 0.35) + dot(x + a - 0.4, y + b - 0.5, 0.45, 0.4, '#e08890')
                       for a, b in ((-3.6, 3), (-0.8, 2.2), (2.2, 2.8), (4.2, 3.6), (0.8, 3.8), (-2, 4)))
               + dot(x - 4.6, y + 3.4, 1.8, 1.0, '#4d7a3a', 0.3) if full else dot(x, y + 4, 6.2, 1.7, '#4a3420', 0.3))
            + form(s, f'M{x - 6.4} {y + 4} L{x + 6.4} {y + 4} L{x + 4.8} {y + 11.6} Q{x} {y + 13.4} {x - 4.8} {y + 11.6} Z', '#b08a4e'))
    weave = ''.join(thin(f'M{x - 6 + i * 0.5} {y + 6 + i * 2} Q{x} {y + 7.4 + i * 2} {x + 6 - i * 0.5} {y + 6 + i * 2}', '#6f5128', 0.55) for i in range(3))
    weave += ''.join(thin(f'M{x + a} {y + 4.6} L{x + a * 0.8} {y + 11.8}', '#d8b87a', 0.45, 0.8) for a in (-4, -2, 0, 2, 4))
    return body + weave + haft(f'M{x - 6.4} {y + 4.2} L{x + 6.4} {y + 4.2}', 1.1, '#9a7a44')


def bow_saw(s, x, y):
    """Rámová pila: dvě ramena, rozpěra, stáčená šňůra a ozubený list."""
    teeth = 'M' + f'{x} {y + 4.4} ' + ' '.join(f'L{x + i * 1.6 + 0.8:.1f} {y + 6 + i * 0.22:.1f} L{x + i * 1.6 + 1.6:.1f} {y + 4.6 + i * 0.22:.1f}' for i in range(10))
    return (thin(f'M{x - 0.6} {y - 6.6} L{x + 16.6} {y - 4.4}', '#d9c9a0', 0.9) + thin(f'M{x - 0.6} {y - 6} L{x + 16.6} {y - 5}', '#a8946c', 0.7)
            + haft(f'M{x - 0.8} {y - 7.6} Q{x + 1.8} {y - 1} {x} {y + 4.4}') + haft(f'M{x + 16.8} {y - 5.6} Q{x + 14.2} {y + 1} {x + 16} {y + 6.6}')
            + haft(f'M{x + 0.8} {y - 1.4} L{x + 15} {y + 0.4}', 1.2, '#6f4c2a')
            + path(f'M{x} {y + 2.8} L{x + 16} {y + 5} L{x + 16} {y + 6.8} L{x} {y + 4.6} Z', '#c3c8cc', f'stroke="{EDGE}" stroke-width="0.35"')
            + thin(teeth, '#4d4a44', 0.4))


# ---------- čím se profese liší: pokrývka hlavy, zástěra, toulec ----------
def hat_front(s, kind, hr, ry, cy):
    x = 32
    top = cy - ry
    if kind == 'fur':
        out = form(s, f'M{x - hr * 1.35} {cy - ry * 0.35} Q{x - hr * 1.5} {top - 3.6} {x} {top - 3.4} Q{x + hr * 1.5} {top - 3.6} {x + hr * 1.35} {cy - ry * 0.35} Q{x} {cy - ry * 0.75} {x - hr * 1.35} {cy - ry * 0.35} Z', '#8a6a48')
        out += form(s, f'M{x - hr * 1.45} {cy - ry * 0.6} Q{x} {cy - ry * 1.05} {x + hr * 1.45} {cy - ry * 0.6} L{x + hr * 1.3} {cy - ry * 0.2} Q{x} {cy - ry * 0.65} {x - hr * 1.3} {cy - ry * 0.2} Z', '#d9c6a0', 0.45)
        return out + ''.join(thin(f'M{x - 3.6 + i * 1.8:.1f} {top - 1.8} l0.5 -1.3', '#5a3f28', 0.45) for i in range(5))
    if kind == 'leather':
        out = form(s, f'M{x - hr * 1.3} {cy - ry * 0.2} Q{x - hr * 1.4} {top - 2.8} {x} {top - 3} Q{x + hr * 1.4} {top - 2.8} {x + hr * 1.3} {cy - ry * 0.2} L{x - hr * 1.3} {cy - ry * 0.2} Z', '#6d4b2c')
        out += thin(f'M{x} {top - 2.8} L{x} {cy - ry * 0.3}', '#3d2a18', 0.7)
        out += form(s, f'M{x - hr * 1.5} {cy - ry * 0.35} L{x + hr * 1.5} {cy - ry * 0.35} L{x + hr * 1.35} {cy - ry * 0.05} L{x - hr * 1.35} {cy - ry * 0.05} Z', '#4a3320', 0.4)
        return out + ''.join(dot(x + i * 2.6, cy - ry * 0.55, 0.5, 0.5, '#d8c690', 0.2) for i in (-1, 0, 1))
    if kind == 'straw':
        out = dot(x, cy - ry * 0.55, hr * 2.35, 1.9, '#d9b556', 0.55)
        out += form(s, f'M{x - hr * 1.05} {cy - ry * 0.6} Q{x - hr * 0.9} {top - 3.4} {x} {top - 3.4} Q{x + hr * 0.9} {top - 3.4} {x + hr * 1.05} {cy - ry * 0.6} Z', '#e8c96c', 0.5)
        out += thin(f'M{x - hr} {cy - ry * 0.8} L{x + hr} {cy - ry * 0.8}', '#8a3f2a', 1.0)
        return out + ''.join(thin(f'M{x + a} {cy - ry * 0.4} l{a * 0.14:.2f} 0.9', '#a8832f', 0.4) for a in (-7, -5, 5, 7))
    if kind == 'hood':
        out = form(s, f'M{x - hr * 1.55} {cy + ry * 0.9} Q{x - hr * 1.9} {top - 3} {x} {top - 3.2} Q{x + hr * 1.9} {top - 3} {x + hr * 1.55} {cy + ry * 0.9} L{x + hr * 1.05} {cy + ry * 0.6} Q{x + hr * 1.35} {top + 0.6} {x} {top + 0.8} Q{x - hr * 1.35} {top + 0.6} {x - hr * 1.05} {cy + ry * 0.6} Z', '#73512f')
        for side in (-1, 1):
            out += form(s, f'M{x + side * 2.4} {top - 2.4} L{x + side * 5.4} {top - 5} L{x + side * 5} {top - 0.8} Z', '#73512f', 0.45)
            out += dot(x + side * 4.3, top - 2.6, 0.7, 1.1, '#c9a47a', 0.2)
        return out
    if kind == 'kerchief':
        out = form(s, f'M{x - hr * 1.3} {cy + 0.4} Q{x - hr * 1.5} {top - 2.6} {x} {top - 2.8} Q{x + hr * 1.5} {top - 2.6} {x + hr * 1.3} {cy + 0.4} Q{x + hr * 0.9} {cy - ry * 0.7} {x} {cy - ry * 0.68} Q{x - hr * 0.9} {cy - ry * 0.7} {x - hr * 1.3} {cy + 0.4} Z', '#e9e1d0')
        out += form(s, f'M{x + hr * 1.2} {cy - 1} l3.2 2.4 l-2.4 0.6 l1 2.6 l-3 -3.4 Z', '#e9e1d0', 0.4)
        return out + ''.join(dot(x + i * 2.3, top - 0.9 + abs(i) * 0.6, 0.55, 0.55, '#b8433a', 0.1) for i in (-1, 0, 1))
    if kind == 'wreath':
        out = thin(f'M{x - hr * 1.15} {cy - ry * 0.45} Q{x} {cy - ry * 0.95} {x + hr * 1.15} {cy - ry * 0.45}', '#4f7a34', 1.6)
        for i, color in zip(range(-2, 3), ('#f2f0e6', '#e8b23c', '#d9534a', '#e8b23c', '#f2f0e6')):
            out += dot(x + i * hr * 0.55, cy - ry * 0.78 + abs(i) * 0.7, 0.95, 0.95, color, 0.25)
        return out
    return ''


def hat_side(s, kind, x, y):
    if kind == 'fur':
        out = form(s, f'M{x - 4.8} {y - 1.8} Q{x - 6} {y - 9} {x} {y - 8.6} Q{x + 5.6} {y - 9} {x + 4.8} {y - 3} Z', '#8a6a48')
        out += form(s, f'M{x - 5.1} {y - 3} Q{x} {y - 5.8} {x + 5} {y - 4} L{x + 4.8} {y - 2} Q{x} {y - 3.6} {x - 4.9} {y - 1} Z', '#d9c6a0', 0.45)
        return out + ''.join(thin(f'M{x - 3 + i * 1.8:.1f} {y - 6.4} l0.5 -1.3', '#5a3f28', 0.45) for i in range(4))
    if kind == 'leather':
        out = form(s, f'M{x - 4.8} {y - 1} Q{x - 5.6} {y - 8.2} {x} {y - 8.2} Q{x + 5} {y - 8} {x + 4.6} {y - 2.8} Z', '#6d4b2c')
        out += thin(f'M{x - 3.4} {y - 5.6} Q{x} {y - 7.4} {x + 3.6} {y - 5.6}', '#3d2a18', 0.7)
        out += form(s, f'M{x - 5} {y - 2.4} L{x + 6.6} {y - 3.4} L{x + 6.2} {y - 2} L{x - 4.8} {y - 0.6} Z', '#4a3320', 0.4)
        return out + dot(x + 3.2, y - 4.4, 0.55, 0.55, '#d8c690', 0.2)
    if kind == 'straw':
        out = dot(x - 0.2, y - 3.4, 8.8, 1.8, '#d9b556', 0.55)
        out += form(s, f'M{x - 4.2} {y - 3.8} Q{x - 3.8} {y - 9} {x} {y - 9} Q{x + 3.8} {y - 9} {x + 4.2} {y - 3.8} Z', '#e8c96c', 0.5)
        out += thin(f'M{x - 4} {y - 4.6} L{x + 4} {y - 4.6}', '#8a3f2a', 1.0)
        return out + ''.join(thin(f'M{x + a} {y - 2.6} l{a * 0.1:.2f} 0.9', '#a8832f', 0.4) for a in (-7, -5, 5, 7))
    if kind == 'hood':
        out = form(s, f'M{x - 5.6} {y + 5.6} Q{x - 8} {y - 8} {x - 0.4} {y - 8.4} Q{x + 5.6} {y - 8} {x + 5} {y - 2.6} Q{x + 1.6} {y - 4.6} {x - 0.6} {y - 3} Q{x - 2.4} {y + 1} {x - 2} {y + 5.4} Z', '#73512f')
        out += form(s, f'M{x - 2.6} {y - 7.4} L{x - 1.4} {y - 11.4} L{x + 1.6} {y - 8} Z', '#73512f', 0.45)
        return out + dot(x - 0.8, y - 8.8, 0.7, 1.2, '#c9a47a', 0.2)
    if kind == 'kerchief':
        out = form(s, f'M{x - 4.6} {y + 2} Q{x - 6.4} {y - 7.4} {x} {y - 7.6} Q{x + 4.8} {y - 7.4} {x + 4.4} {y - 3} Q{x + 0.6} {y - 4.6} {x - 1.4} {y - 2.6} Q{x - 2} {y} {x - 4.6} {y + 2} Z', '#e9e1d0')
        out += form(s, f'M{x - 4.6} {y - 0.4} l-3 3 l2.4 0 l-0.6 3 l3 -4.2 Z', '#e9e1d0', 0.4)
        return out + ''.join(dot(x + a, y + b, 0.55, 0.55, '#b8433a', 0.1) for a, b in ((-3, -3.6), (-0.2, -5.6), (2.6, -5)))
    if kind == 'wreath':
        out = thin(f'M{x - 4} {y - 3} Q{x} {y - 6.4} {x + 4.2} {y - 3.8}', '#4f7a34', 1.6)
        for a, b, color in ((-3.6, -3.4, '#f2f0e6'), (-1.6, -5, '#e8b23c'), (0.6, -5.6, '#d9534a'), (2.8, -4.8, '#f2f0e6')):
            out += dot(x + a, y + b, 0.95, 0.95, color, 0.25)
        return out
    return ''


def settler(name, fur='#96653a', hair='#3f2714', tool=axe, female=False, beard=True, band='#a2432f', back=None, cloak=None, pose=None,
            hat=None, apron=None, quiver=False):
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
    if quiver:
        low += form(s, f'M{32 + sh - 1} {sy - 3} L{32 + sh + 3.4} {sy - 1} L{32 + sh - 1.6} {wy + 2} L{32 + sh - 5} {wy} Z', '#7a4f2a', 0.45)
        low += ''.join(thin(f'M{32 + sh + a} {sy - 2 + a * 0.3} l1.8 -5', '#4a3520', 0.8) + dot(32 + sh + a + 2, sy - 7.4 + a * 0.3, 0.9, 1.4, '#e9e1d0', 0.2) for a in (-0.4, 1.2, 2.8))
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
    if apron:
        body += form(s, f'M{32 - 2.6} {sy + 4} L{32 + 2.6} {sy + 4} L{32 + hip * 0.66} {wy} L{32 + hip * 0.82} {hem - 1.4} Q32 {hem + 1} {32 - hip * 0.82} {hem - 1.4} L{32 - hip * 0.66} {wy} Z', apron, 0.5)
        body += thin(f'M{32 - 2.6} {sy + 4} L30.4 {sy - 0.6} M{32 + 2.6} {sy + 4} L33.6 {sy - 0.6}', shade(apron, -0.35), 0.7)
        body += thin(f'M{32 - hip * 0.7} {wy + 0.2} L{32 + hip * 0.7} {wy + 0.2}', shade(apron, -0.45), 1.2)
        body += thin(f'M{32 - 2.4} {wy + 3} h4.8 v3 h-4.8 Z', shade(apron, -0.3), 0.6)
    if quiver:
        body += thin(f'M{32 - sh + 1} {sy + 1} L{32 + hip * 0.8} {wy - 2}', '#5a3d26', 1.4)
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
    if hat:
        body += hat_front(s, hat, hr, ry, head_y)
    else:
        body += thin(f'M{32 - hr * 1.05} {head_y - ry * 0.5} Q32 {head_y - ry * 0.72} {32 + hr * 1.05} {head_y - ry * 0.5}', band, 0.9)
    dip = pose.get('dip', 0)
    if dip:
        body = body[:upper] + f'<g transform="translate(0 {dip}) rotate({dip * 1.6} 32 {hipy})">{body[upper:]}</g>'
    save(name, s, body, px=256, stroke=0.55)


def timber(s, x, y, angle=0):
    """Kmen z boku: kůra, na předním konci je vidět řez."""
    body = (form(s, 'M-19 -4.4 L19 -4.4 L19 4 L-19 4 Q-21.2 -0.2 -19 -4.4 Z', '#7c5230')
            + ''.join(thin(f'M{a} {b} q3 0.7 {c} 0', '#4a2f1c', 0.55) for a, b, c in ((-16, -1.8, 9), (-4, 1.4, 11), (7, -1.2, 8), (-12, 2.0, 6), (9, 1.9, 6)))
            + thin('M-17 -3.3 L17 -3.3', '#a9835a', 0.5, 0.8) + thin('M-7 -4.4 l1 -1.6 l1.6 1.6', '#4a2f1c', 0.7)
            + dot(19, -0.2, 2.3, 4.2, '#d2a469', 0.5) + thin('M19 -2.6 a1.3 2.4 0 1 0 0.1 0 M19 -1 a0.5 0.8 0 1 0 0.1 0', '#7a5433', 0.4))
    return f'<g transform="translate({x:.1f} {y:.1f}) rotate({angle})">{body}</g>'


# ---------- postavy z boku: kostra s klouby (koukají doprava, hra je zrcadlí podle směru) ----------
# Klouby se dopočítají z toho, kde jsou chodidla a ruce, takže stačí popsat pohyb v čase 0-1.
THIGH, SHIN, UPPER, FORE = 12.6, 11.8, 8.4, 8.6
GROUND = 57.0


def joint(a, t, l1, l2, side):
    """Koleno nebo loket mezi body a (kyčel, rameno) a t (kotník, ruka)."""
    dx, dy = t[0] - a[0], t[1] - a[1]
    d = max(min(math.hypot(dx, dy), l1 + l2 - 0.05), abs(l1 - l2) + 0.05)
    k = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))
    angle = math.atan2(dy, dx) + side * math.acos(k)
    return a[0] + math.cos(angle) * l1, a[1] + math.sin(angle) * l1


def reach(a, t, far):
    """Ruka nedosáhne dál, než je dlouhá paže."""
    d = math.hypot(t[0] - a[0], t[1] - a[1])
    return t if d <= far else (a[0] + (t[0] - a[0]) * far / d, a[1] + (t[1] - a[1]) * far / d)


def spin(x, y, angle):
    c, k = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    return x * c - y * k, x * k + y * c


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def between(keys, t):
    """Plynulý pohyb mezi klíčovými pózami [(čas, {co: hodnota nebo bod}), ...], poslední navazuje na první."""
    keys = keys + [(1.0, keys[0][1])] if keys[-1][0] < 1.0 else keys
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if t0 <= t <= t1:
            k = ease((t - t0) / (t1 - t0))
            mixed = {}
            for name in a:
                x, y = a[name], b.get(name, a[name])
                mixed[name] = tuple(p + (q - p) * k for p, q in zip(x, y)) if isinstance(x, tuple) else x + (y - x) * k
            return mixed
    return dict(keys[-1][1])


def _draw_body(name, look, hip=(31, 33), lean=4, feet=((27, 57), (36, 57)), hands=((33, 36), (35, 36)), tool=None, angle=0,
           mirror=False, grip=None, load=None, nod=0, toes=(0, 0), under=None):
    """feet, hands = (bližší, vzdálenější). grip = kde na nástroji drží druhá ruka. load = kmen (x, y, úhel)."""
    s = Svg()
    female = look.get('female', False)
    skin, boot, hair, band = '#cf9c74', '#5c4028', look.get('hair', '#3f2714'), look.get('band', '#a2432f')
    cloth = mix(look.get('fur', '#96653a'), '#7d6a52', 0.28)
    hx, hy = hip
    turn = math.radians(lean)

    def up(x, y):
        """Bod trupu (počítaný od kyčle) po předklonu."""
        return round(hx + x * math.cos(turn) - y * math.sin(turn), 2), round(hy + x * math.sin(turn) + y * math.cos(turn), 2)

    def leg(foot, color, shoe, toe):
        ax, ay = reach((hx, hy), foot, THIGH + SHIN - 0.3)
        kx, ky = joint((hx, hy), (ax, ay), THIGH, SHIN, -1)
        part = limb(s, [(hx, hy), (kx, ky), (ax, ay)], [5.2, 3.6, 2.3], color)
        for k in (0.34, 0.56, 0.78):
            x, y = kx + (ax - kx) * k, ky + (ay - ky) * k
            part += thin(f'M{x - 1.8:.1f} {y:.1f} l3.6 1', '#d2bd98', 0.55, 0.85)
        shoe_path = form(s, f'M{ax - 1.6:.2f} {ay - 3:.2f} L{ax + 1.4:.2f} {ay - 3:.2f} L{ax + 2:.2f} {ay + 0.4:.2f} Q{ax + 5.2:.2f} {ay + 0.9:.2f} {ax + 5:.2f} {ay + 2.7:.2f} L{ax - 2.2:.2f} {ay + 2.7:.2f} Q{ax - 2.6:.2f} {ay + 0.4:.2f} {ax - 1.6:.2f} {ay - 3:.2f} Z', shoe)
        return part + (f'<g transform="rotate({toe:.1f} {ax:.2f} {ay:.2f})">{shoe_path}</g>' if toe else shoe_path), ((kx, ky), (ax, ay))

    def arm(shoulder, hand, color, widths, dark):
        hand = reach(shoulder, hand, UPPER + FORE - 0.3)
        elbow = joint(shoulder, hand, UPPER, FORE, 1)
        return limb(s, [shoulder, elbow, hand], widths, color) + dot(hand[0], hand[1], 1.6, 1.75, color, 0.45), hand

    shoulder = up(1.0 if not female else 0.6, -13)
    far_shoulder = (shoulder[0] + 1.6, shoulder[1] + 0.1)
    near, far = hands
    if grip is not None and tool is not None:
        dx, dy = spin(grip[0] * (-1 if mirror else 1), grip[1], angle)
        far = (near[0] + dx, near[1] + dy)
    body = dot(32, 59.6, 12, 2.3, '#000').replace('stroke="none"', 'stroke="none" opacity="0.24"')
    if look.get('quiver'):
        body += form(s, 'M{} {} L{} {} L{} {} L{} {} Z'.format(*up(-7, -17), *up(-3.2, -18), *up(0, -3), *up(-4, -2)), '#7a4f2a', 0.45)
        for a in (-6.4, -4.8, -3.6):
            body += thin('M{} {} L{} {}'.format(*up(a, -17), *up(a - 1.6, -22)), '#4a3520', 0.8) + dot(*up(a - 1.8, -22.4), 0.9, 1.4, '#e9e1d0', 0.2)
    if under:
        body += under(s)
    if look.get('cloak'):
        a, b, c, d = up(-2, -15), up(-7.5, -4), (hx - 8.5 - lean * 0.05, hy + 14), (hx - 1, hy + 15)
        body += form(s, f'M{a[0]} {a[1]} Q{b[0]} {b[1]} {c[0]:.1f} {c[1]:.1f} Q{(c[0] + d[0]) / 2:.1f} {c[1] + 3:.1f} {d[0]:.1f} {d[1]:.1f} L{up(2, -10)[0]} {up(2, -10)[1]} Z', mix(look['cloak'], '#6a5c48', 0.25))
    back_arm, _ = arm(far_shoulder, far, shade(skin, -0.2), [3.6, 2.6, 1.8], True)
    body += back_arm
    part, far_leg = leg(feet[1], shade(skin, -0.2), shade(boot, -0.25), toes[1])
    body += part
    part, near_leg = leg(feet[0], skin, boot, toes[0])
    body += part
    neck = up(2, -16.5)
    if female:
        # Dlouhé vlasy padají za záda.
        h0, h1, h2 = up(1.5, -23), (up(-3.6, -16)[0], up(-3.6, -16)[1]), up(-4.6, -8)
        body += form(s, f'M{h0[0]} {h0[1]} Q{h1[0] - 2} {h0[1] + 2} {h1[0]} {h1[1]} Q{h1[0] - 1.4} {h1[1] + 5} {h2[0]} {h2[1]} L{up(0.6, -7.4)[0]} {up(0.6, -7.4)[1]} L{up(3.4, -17)[0]} {up(3.4, -17)[1]} Z', hair)
    body += limb(s, [up(1.5, -15), neck], [3.6, 3.6], skin)
    # suknice visí od pasu a drží se nohou
    long = 14.5 if female else 8.6
    crouched = max(0.6, min(1.0, (min(near_leg[0][1], far_leg[0][1]) - hy) / THIGH + 0.2))
    drop = hy + long * crouched

    def leg_x(points):
        """Kde je noha v úrovni lemu."""
        (kx, ky), (ax, ay) = points
        if drop <= ky or abs(ay - ky) < 1:
            return hx + (kx - hx) * min((drop - hy) / max(ky - hy, 1), 1.0)
        return kx + (ax - kx) * min((drop - ky) / (ay - ky), 1.0)
    sides = sorted((leg_x(near_leg), leg_x(far_leg)))
    wide = 2.4 if female else 2.9
    left, right = min(hx - 4.6, sides[0] - wide), max(hx + 4.6, sides[1] + wide)
    skirt = f'M{up(-3.8, -2)[0]} {up(-3.8, -2)[1]} Q{hx - 5.2:.2f} {hy + 2:.2f} {left:.2f} {drop:.2f} '
    for i in range(1, 7):
        x = left + (right - left) * i / 6
        skirt += f'L{x - (right - left) / 12:.2f} {drop + (2.0 if i % 2 else 1.2):.2f} L{x:.2f} {drop - 0.3:.2f} '
    knee = max((near_leg[0], far_leg[0]))
    if knee[1] < drop - 1:
        skirt += f'L{max(knee[0] + 2.6, hx + 4.6):.2f} {knee[1]:.2f} '
    skirt += f'Q{hx + 5.2:.2f} {hy + 2:.2f} {up(4.0, -2)[0]} {up(4.0, -2)[1]} Z'
    body += form(s, skirt, cloth)
    slim = 0.86 if female else 1.0
    d = 'M{} {} '.format(*up(-2, -15))
    d += 'Q{} {} {} {} '.format(*up(-5.2 * slim, -10), *up(-3.7, -2))
    d += 'L{} {} L{} {} '.format(*up(-3.9, -0.4), *up(4.1, -0.4))
    d += 'L{} {} '.format(*up(3.8, -2))
    d += 'Q{} {} {} {} '.format(*up(6.6 * (1.04 if female else 1.0), -9), *up(3.6, -15))
    d += 'Q{} {} {} {} Z'.format(*up(1, -16.4), *up(-2, -15))
    body += form(s, d, cloth)
    for i in range(36):
        if i % 3:
            x, y = up(-3.0 + (i * 4.7) % 6.2, -13 + (i * 5.3) % 10)
        else:
            k, f = (i * 0.37) % 1.0, 0.25 + (i * 0.23) % 0.6
            a, b = hx - 4.4 + (left - hx + 4.4) * f + 1.2, hx + 4.4 + (right - hx - 4.4) * f - 1.2
            x, y = a + (b - a) * k, hy + (drop - hy) * f
        body += thin(f'M{x:.1f} {y:.1f} l{0.3 if i % 2 else -0.3} 1.3', shade(cloth, -0.5 if i % 3 else 0.3), 0.4, 0.8)
    body += form(s, 'M{} {} L{} {} L{} {} L{} {} Z'.format(*up(-3.9, -2.6), *up(4.1, -2.6), *up(4.2, -0.2), *up(-4, -0.2)), '#5a3d26')
    body += form(s, 'M{} {} l2.8 0.2 q0.6 3.2 -1.4 3.9 q-2 -0.4 -1.4 -4.1 Z'.format(*up(-1.8, -0.2)), '#8a6438', 0.4)
    if look.get('apron'):
        a, b, c = up(1.4, -11), up(5.2 * slim, -9), up(4.4, -1.4)
        body += form(s, f'M{a[0]} {a[1]} L{b[0]} {b[1]} L{c[0]} {c[1]} L{right - 0.6:.2f} {drop - 0.8:.2f} L{hx + 0.6:.2f} {drop - 0.2:.2f} L{up(0.6, -1.4)[0]} {up(0.6, -1.4)[1]} Z', look['apron'], 0.5)
        body += thin('M{} {} L{} {}'.format(*up(0.4, -2), *up(4.4, -2)), shade(look['apron'], -0.45), 1.2)

    if load:
        body += timber(s, *load)
    # hlava z profilu
    x, y = up(3.5, -21)
    x, y = x + nod * 0.05, y
    head = form(s, f'M{x - 0.6} {y - 4.8} Q{x + 3.6} {y - 4.6} {x + 3.8} {y - 1.2} L{x + (4.7 if female else 5.2)} {y + 1.2} L{x + 3.6} {y + 1.8} Q{x + 3.6} {y + 4.6} {x + 0.8} {y + 5} Q{x - 3.6} {y + 3.6} {x - 4} {y} Q{x - 4} {y - 4.4} {x - 0.6} {y - 4.8} Z', skin)
    if female:
        head += thin(f'M{x + 2.4} {y + 2.9} l1.3 -0.1', '#9a4f43', 0.65)
    elif look.get('beard', True):
        head += form(s, f'M{x + 0.2} {y + 1.2} Q{x + 2} {y + 2.6} {x + 4} {y + 2.4} Q{x + 4.6} {y + 5.6} {x + 1.6} {y + 6.6} Q{x - 1.6} {y + 6} {x - 1.4} {y + 1} Z', hair, 0.35)
    head += dot(x + 2.3, y - 0.4, 0.5, 0.45, '#2a1c12') + thin(f'M{x + 1.4} {y - 1.6} l2 -0.2', shade(hair, -0.1), 0.55)
    if female:
        head += form(s, f'M{x - 3.6} {y + 4.6} Q{x - 5.8} {y - 4.4} {x - 0.4} {y - 6} Q{x + 4.2} {y - 6} {x + 4} {y - 2.6} Q{x + 1.8} {y - 3.6} {x + 0.6} {y - 1.8} Q{x + 0.4} {y + 2.4} {x - 0.6} {y + 5} Q{x - 2} {y + 5.6} {x - 3.6} {y + 4.6} Z', hair)
    else:
        head += form(s, f'M{x - 3.8} {y + 2.6} Q{x - 5.6} {y - 4.4} {x - 0.4} {y - 6} Q{x + 4.2} {y - 6} {x + 4} {y - 2.4} Q{x + 1.6} {y - 3.6} {x} {y - 2} Q{x - 0.4} {y + 0.6} {x - 1.6} {y + 0.6} Q{x - 2} {y + 3} {x - 3.8} {y + 2.6} Z', hair)
        head += dot(x - 0.9, y + 0.6, 0.8, 1.3, skin, 0.3)
    if look.get('hat'):
        head += hat_side(s, look['hat'], x, y)
    else:
        head += thin(f'M{x - 4} {y - 1.6} Q{x} {y - 3.8} {x + 3.9} {y - 2.9}', band, 0.9)
    tilt = lean * 0.45 + nod
    body += f'<g transform="rotate({tilt:.1f} {neck[0]} {neck[1]})">{head}</g>'

    # bližší ruka drží nástroj
    near = reach(shoulder, near, UPPER + FORE - 0.3)
    if tool is not None:
        gear = tool(s, 0, 0)
        body += f'<g transform="translate({near[0]:.2f} {near[1]:.2f}) rotate({angle:.1f}){" scale(-1 1)" if mirror else ""}">{gear}</g>'
        if grip is not None:
            hand = reach(far_shoulder, far, UPPER + FORE - 0.3)
            body += dot(hand[0], hand[1], 1.5, 1.6, shade(skin, -0.12), 0.45)
    front_arm, _ = arm(shoulder, near, skin, [4.2, 3.0, 2.0], False)
    body += front_arm
    sx, sy = shoulder
    body += f'<g transform="rotate({lean * 0.8:.1f} {sx} {sy})">' + form(s, f'M{sx - 2.6} {sy - 1.4} Q{sx + 0.4} {sy - 3.4} {sx + 2.8} {sy - 0.6} L{sx + 3.2} {sy + 2.6} L{sx - 1.6} {sy + 3.4} Z', shade(cloth, -0.22)) + '</g>'
    save(name, s, body, px=256, stroke=0.55)


RECORD = {}


def figure(name, look, **kw):
    RECORD[name] = kw
    _draw_body(name, look, **kw)


def dress(source, new, look, **over):
    """Stejný pohyb v jiných šatech: source0, source1... -> new0, new1..."""
    found = [n for n in RECORD if n.startswith(source) and n[len(source):].isdigit()]
    assert found, source
    for n in found:
        _draw_body(new + n[len(source):], LOOKS[look], **{**RECORD[n], **over})


def gait(t, stride=8.6, lift=2.4, crouch=0.5):
    """Chodidla a kyčle při chůzi: 60 % kroku noha stojí, pak se pokrčí a přejde dopředu."""
    def foot(phase, off):
        phase %= 1.0
        if phase < 0.6:
            k = phase / 0.6
            x, y, toe = stride * (1 - 2 * k), 0.0, -8 * max(0.0, 1 - k * 6) + 34 * max(0.0, (k - 0.72) / 0.28)
            y = -2.6 * max(0.0, (k - 0.72) / 0.28)
        else:
            k = (phase - 0.6) / 0.4
            x = -stride + 2 * stride * ease(k)
            y = -2.6 * (1 - k) - lift * math.sin(math.pi * k)
            toe = 34 * (1 - k) - 8 * k
        return (31 + off + x, GROUND + y), toe
    near, toe_a = foot(t, 0.4)
    far, toe_b = foot(t + 0.5, 1.6)
    # Kyčle klesnou, když jsou nohy od sebe.
    spread = abs(near[0] - far[0]) / 2
    hip_y = GROUND - math.sqrt(max((THIGH + SHIN - 0.55) ** 2 - spread ** 2, 1)) + crouch
    return (31, hip_y), (near, far), (toe_a, toe_b)


def swing_hands(hip, lean, t, reach_x=7.5):
    """Volné ruce se kývou proti nohám."""
    k = math.cos(math.tau * t)
    sx, sy = hip[0] + 1.5, hip[1] - 13
    return ((sx - 1.0 - reach_x * k, sy + 15.4 - 1.6 * abs(k) - 1.0 * max(0, -k)), (sx + 2.2 + reach_x * k, sy + 15.4 - 1.6 * abs(k) - 1.0 * max(0, k)))


LOOKS = {
    'man': {}, 'woman': {'fur': '#a46a55', 'hair': '#8a4a1e', 'female': True, 'beard': False, 'band': '#e0c9a0'},
    # Dřevorubec: zelená kazajka a kožešinová čepice.
    'worker': {'fur': '#4d6b34', 'band': '#c9a06a', 'hat': 'fur'},
    'sawyer': {'fur': '#4d6b34', 'band': '#c9a06a', 'hat': 'fur'},
    # Stavitel a stavitelka: modrá a kožená zástěra.
    'builder': {'fur': '#47688c', 'band': '#e0b64a', 'apron': '#b98a4e'},
    'builder_woman': {'fur': '#47688c', 'hair': '#8a4a1e', 'female': True, 'beard': False, 'band': '#e0b64a', 'apron': '#b98a4e'},
    # Kameník a horník: šedá a kožená přilba.
    'miner': {'fur': '#77746c', 'band': '#e0b64a', 'hat': 'leather'},
    # Řezbář: rezavá a tmavě červená zástěra.
    'woodcarver': {'fur': '#b0662c', 'hair': '#6a5a4a', 'band': '#e0c9a0', 'apron': '#7a2f28'},
    # Lovec: kožešinová kapuce s ušima a toulec.
    'hunter': {'fur': '#8c6b30', 'hair': '#3f2714', 'hat': 'hood', 'quiver': True},
    # Chovatel: slaměný klobouk.
    'herder': {'fur': '#9a3f34', 'hair': '#5a3a1e', 'hat': 'straw', 'apron': '#d6c59a'},
    'forester': {'fur': '#2f5436', 'hair': '#5a3a1e', 'band': '#8a5a2b', 'cloak': '#3f6b3f'},
    # Sběračka: věnec, rolnice: bílý šátek a zástěra.
    'gatherer': {'fur': '#c08a3a', 'hair': '#8a4a1e', 'female': True, 'beard': False, 'band': '#3f7a4a', 'hat': 'wreath'},
    'farmer': {'fur': '#5f8aa8', 'hair': '#c08a3a', 'female': True, 'beard': False, 'hat': 'kerchief', 'apron': '#e9dcb8'},
}
WALK, CHOP, SAW, DIG, LIFT, HARVEST = 8, 12, 8, 8, 8, 10


def walking(kind, tool=None, how='free', load=None, name=None):
    for i in range(WALK):
        t = i / WALK
        hip, feet, toes = gait(t, *((7.0, 2.0, 0.9) if load else ()))
        near, far = swing_hands(hip, 4, t)
        kw = {}
        k = math.cos(math.tau * t)
        if how == 'hold':
            # Obě ruce před sebou, drží sebranou věc.
            near = (hip[0] + 9.4, hip[1] - 6.6 + 0.3 * k)
            far = (hip[0] + 11.2, hip[1] - 7.4 - 0.3 * k)
        elif how == 'shoulder':
            # Nástroj opřený o rameno, druhá ruka se kýve.
            near = (hip[0] + 8.6 + 0.5 * k, hip[1] - 7.4)
            kw = {'tool': tool, 'angle': -52 + 2 * k, 'mirror': True}
        elif how == 'spade':
            near = (hip[0] + 8.4 + 0.5 * k, hip[1] - 6.6)
            kw = {'tool': tool, 'angle': 132 + 2 * k}
        elif how == 'hang':
            near = (hip[0] + 1.2 - 2.6 * k, hip[1] + 2.6)
            kw = {'tool': tool, 'angle': 4 * k}
        if load:
            # Kmen leží na rameni, ruka ho přidržuje.
            top = hip[1] - 15.6
            kw['load'] = (hip[0] + 2, top, -5 + 0.8 * k)
            near = (hip[0] + 11.4, top - 0.4)
            far = (hip[0] + 4 + 4.4 * k, hip[1] + 1.4)
        figure(f'{name or ("carrier" if load else kind)}_w{i}', LOOKS[kind], hip=hip, lean=5 if load else 4, feet=feet, toes=toes, hands=(near, far), **kw)


def acting(name, kind, count, keys, **fixed):
    """Snímky jedné činnosti. fixed = nástroj a co se nemění."""
    for i in range(count):
        pose = between(keys, i / count)
        feet = (pose.pop('near_foot', (25.5, GROUND)), pose.pop('far_foot', (38, GROUND)))
        hands = (pose.pop('hand'), pose.pop('other', (38, 34)))
        figure(f'{name}_{i}', LOOKS[kind], feet=feet, hands=hands, **pose, **fixed)


def flint_hand(s, x, y):
    """Pazourkový hrot s koženou rukojetí v dlani."""
    return (form(s, f'M{x} {y - 9.6} Q{x + 4.4} {y - 5.6} {x + 3.4} {y - 1.2} L{x - 3} {y - 1.2} Q{x - 3.6} {y - 5.6} {x} {y - 9.6} Z', '#8a857c', 0.45)
            + thin(f'M{x} {y - 9} L{x - 0.4} {y - 4} L{x - 2.8} {y - 2.4} M{x - 0.4} {y - 4} L{x + 3} {y - 2.6}', '#d8d3c9', 0.45)
            + form(s, f'M{x - 3} {y - 1.6} L{x + 3.4} {y - 1.6} Q{x + 3.8} {y + 2.4} {x + 2} {y + 4.6} Q{x} {y + 5.4} {x - 2} {y + 4.4} Q{x - 3.8} {y + 2} {x - 3} {y - 1.6} Z', '#9a5a2e', 0.45)
            + thin(f'M{x - 3} {y + 0.2} l6.4 1.1 M{x - 2.8} {y + 2.2} l5.8 1', '#e3c38c', 0.7))


def stone_hammer(s, x, y):
    """Kamenný mlat: v drážce kamene drží řemen."""
    head = (form(s, 'M-4.8 -2.2 Q-4 -4.2 0 -3.9 Q5.2 -4 5.6 -1.2 Q6 2.8 1.4 3.4 Q-4.6 3.8 -4.8 1 Z', '#a3a29a', 0.45)
            + thin('M0.9 -3.9 Q-1 0 0.3 3.5', '#5a3218', 1.7) + thin('M0.9 -3.8 Q-1 0 0.3 3.4', '#a9602f', 0.95))
    return haft(f'M{x - 0.8} {y + 5} L{x + 1.4} {y - 9}') + f'<g transform="translate({x + 1.5} {y - 10}) rotate(9)">{head}</g>'


def pebble(s, x, y):
    """Otloukač v dlani."""
    return form(s, f'M{x - 2.4} {y - 0.4} Q{x - 1} {y - 3.4} {x + 2} {y - 2.2} Q{x + 3.8} {y + 0.6} {x + 1} {y + 2} Q{x - 2} {y + 2.2} {x - 2.4} {y - 0.4} Z', '#a2a199', 0.45)


# ---------- stojí a převléká se (zepředu) ----------
IN_HAND = {'worker': axe, 'builder': mallet, 'builder_woman': mallet, 'sawyer': bow_saw, 'forester': spade, 'gatherer': basket, 'miner': mallet}
for kind, look in LOOKS.items():
    settler(kind, tool=IN_HAND.get(kind), **look)
    if kind not in ('sawyer', 'forester'):
        settler(kind + '_ch', tool=None, pose={'dip': 6, 'la': -30, 'ra': 30}, **look)


# ---------- chůze ----------
walking('man')
walking('woman')
walking('worker', axe, 'shoulder')
walking('builder', mallet, 'shoulder')
walking('builder_woman', mallet, 'shoulder')
walking('sawyer', bow_saw, 'hang')
walking('forester', spade, 'spade')
walking('gatherer', basket, 'hang')
empty_basket = lambda s, x, y: basket(s, x, y, False)
walking('gatherer', empty_basket, 'hang', name='gatherer_e')
settler('gatherer_e', tool=empty_basket, **LOOKS['gatherer'])
walking('worker', load=True)
walking('builder', load=True, name='builder_log')
walking('man', how='hold', name='hold_man')
walking('woman', how='hold', name='hold_woman')
walking('builder_woman', how='hold', name='hold_builder_woman')

# Lesník s dřevěným kbelíkem: chůze a zalévání.
def pail(s, x, y):
    wood = '#a9743f'
    return (thin(f'M{x - 3.6} {y + 3.4} Q{x} {y - 2.6} {x + 3.6} {y + 3.4}', '#4a3520', 1.0)
            + form(s, f'M{x - 4.6} {y + 3} L{x + 4.6} {y + 3} L{x + 3.6} {y + 11} L{x - 3.6} {y + 11} Z', wood)
            + ''.join(thin(f'M{x + a} {y + 3.4} L{x + a * 0.8} {y + 10.6}', '#6f4c2a', 0.45) for a in (-2.2, 0, 2.2))
            + thin(f'M{x - 4.3} {y + 5} L{x + 4.3} {y + 5} M{x - 3.9} {y + 9} L{x + 3.9} {y + 9}', '#55564f', 0.9))


walking('forester', pail, 'hang', name='forester_b')
for i, (lean, angle) in enumerate(((8, 0), (15, -28), (21, -55), (23, -68))):
    figure(f'water_{i}', LOOKS['forester'], hip=(29, 34), lean=lean, feet=((27, 57), (37, 57)), hands=((43, 34), (41, 36)), tool=pail, angle=angle)

# Přes plot: odraz, ve vzduchu, nohy přes, dopad (muž); žena nohu nahoru, sednout, přehodit, slézt.
VAULT = {
    'man': [((29, 41), 32, ((37, 57), (23, 57)), ((45, 40), (43, 42))), ((32, 32), 38, ((46, 41), (39, 44)), ((43, 45), (22, 24))),
            ((34, 32), 2, ((50, 44), (46, 48)), ((24, 42), (44, 20))), ((31, 41), 26, ((38, 57), (25, 57)), ((45, 36), (21, 34)))],
    'woman': [((29, 35), 14, ((43, 43), (26, 57)), ((45, 34), (43, 36))), ((31, 34), 24, ((46, 40), (27, 49)), ((43, 41), (41, 43))),
              ((33, 35), 8, ((46, 49), (38, 41)), ((28, 40), (42, 40))), ((31, 37), 14, ((41, 57), (29, 50)), ((40, 36), (26, 34)))],
}
for who, keys in VAULT.items():
    for i, (hip, lean, feet, hands) in enumerate(keys):
        figure(f'vault_{who}_{i}', LOOKS[who], hip=hip, lean=lean, feet=feet, hands=hands)

# Lezení oknem: zvedne nohu na parapet a přehoupne se.
for who in ('man', 'woman'):
    for i, near in enumerate(((42, 47), (47, 37))):
        figure(f'climb_{who}_{i}', LOOKS[who], hip=(30, 34), lean=16 + i * 14, feet=(near, (28, 57)), hands=((45, 29), (43, 33)))

# ---------- práce ----------
STANCE = {'near_foot': (24.8, GROUND), 'far_foot': (39.4, GROUND)}
for name, kind, tool in (('chop', 'worker', axe), ('hammer', 'builder', mallet), ('hammer_woman', 'builder_woman', mallet)):
    chop = name == 'chop'
    ready = {'hip': (30, 34.6), 'lean': 6, 'hand': (41, 26.5), 'angle': 30, **STANCE}
    back = {'hip': (28.8, 34.4), 'lean': -10, 'hand': (31.5, 11) if chop else (36.5, 12), 'angle': -66 if chop else -40, **STANCE}
    hit = {'hip': (32, 35.8), 'lean': 18, 'hand': (46, 30.5) if chop else (45, 27.5), 'angle': 84 if chop else 76, **STANCE}
    after = {'hip': (31.8, 35.6), 'lean': 15, 'hand': (45.2, 30.2) if chop else (44, 26), 'angle': 80 if chop else 64, **STANCE}
    acting(name, kind, CHOP, [(0.0, ready), (0.38, back), (0.46, back), (0.56, hit), (0.68, after)], tool=tool, grip=(-0.7, 6.2) if chop else (-0.6, 5.4))
pull = {'hip': (28.6, 36), 'lean': 20, 'hand': (34.5, 35.5), 'other': (43, 41), 'angle': 6, 'near_foot': (23.5, GROUND), 'far_foot': (38, GROUND)}
push = {'hip': (31, 36.4), 'lean': 31, 'hand': (44, 38), 'other': (45, 42), 'angle': 9, 'near_foot': (23.5, GROUND), 'far_foot': (38, GROUND)}
acting('saw', 'sawyer', SAW, [(0.0, pull), (0.5, push)], tool=bow_saw)
up_spade = {'hip': (30, 34.4), 'lean': 3, 'hand': (43.4, 29), 'angle': 6, 'near_foot': (25, GROUND), 'far_foot': (37, GROUND)}
in_spade = {'hip': (31.2, 35.4), 'lean': 12, 'hand': (45, 36.6), 'angle': 5, 'near_foot': (25, GROUND), 'far_foot': (38, GROUND)}
lever = {'hip': (29.5, 35.8), 'lean': 9, 'hand': (39.5, 36), 'angle': -24, 'near_foot': (25, GROUND), 'far_foot': (38, GROUND)}
acting('dig', 'forester', DIG, [(0.0, up_spade), (0.3, in_spade), (0.42, in_spade), (0.7, lever)], tool=spade, grip=(0, -12))

# Kmen: ze země do náruče a na rameno (při skládání se přehraje pozpátku).
LIFT_KEYS = [(0.0, {'hip': (27, 43), 'lean': 42, 'log': (42, 53, 2), 'hand': (38, 51.5), 'other': (47, 51.5)}),
             (0.35, {'hip': (28.4, 38), 'lean': 24, 'log': (42, 42, 0), 'hand': (37.5, 41.5), 'other': (46.5, 41.5)}),
             (0.72, {'hip': (30.4, 34.6), 'lean': 0, 'log': (38, 27, -5), 'hand': (38, 27.5), 'other': (45, 26)}),
             (1.0, {'hip': (31, 33.7), 'lean': 5, 'log': (33, 18.1, -5), 'hand': (42.4, 17.6), 'other': (38, 35)})]
for i in range(LIFT):
    pose = between(LIFT_KEYS, i / (LIFT - 1))
    figure(f'lift_{i}', LOOKS['worker'], hip=pose['hip'], lean=pose['lean'], feet=((26, GROUND), (36.5, GROUND)), hands=(pose['hand'], pose['other']), load=pose['log'])


# Sehnutí pro kámen či větev ze země a narovnání s věcí v rukou.
STOOP_KEYS = [(0.0, {'hip': (31, 33.4), 'lean': 4, 'hand': (37, 36), 'other': (39, 36)}),
              (0.4, {'hip': (27.4, 42.5), 'lean': 44, 'hand': (41, 53.5), 'other': (45, 53.5)}),
              (0.68, {'hip': (27.6, 42), 'lean': 40, 'hand': (41.5, 52), 'other': (45, 52)}),
              (1.0, {'hip': (31, 33.6), 'lean': 3, 'hand': (40.4, 27), 'other': (42, 26.4)})]
# Ulomení větve: natáhne se nahoru a škubne.
BREAK_KEYS = [(0.0, {'hip': (31, 33), 'lean': 2, 'hand': (42, 9), 'other': (40, 13)}),
              (0.35, {'hip': (31, 33.2), 'lean': 0, 'hand': (43, 7), 'other': (41, 11)}),
              (0.55, {'hip': (29.6, 35), 'lean': -6, 'hand': (40, 18), 'other': (38, 21)}),
              (0.8, {'hip': (30, 34), 'lean': -2, 'hand': (41, 14), 'other': (39, 17)})]
for who in ('man', 'woman'):
    for label, keys in (('stoop', STOOP_KEYS), ('break', BREAK_KEYS)):
        for i in range(LIFT):
            pose = between(keys, i / (LIFT - 1) if label == 'stoop' else i / LIFT)
            figure(f'{label}_{who}_{i}', LOOKS[who], hip=pose['hip'], lean=pose['lean'], feet=((26, GROUND), (36.5, GROUND)), hands=(pose['hand'], pose['other']))


# Výroba vkleče: otloukání kamenem (knap) a vázání řemínkem (bind).
KNEEL = {'near_foot': (19.5, GROUND - 1.5), 'far_foot': (40, GROUND)}


def kneel(hip, lean, hand, other):
    return {'hip': hip, 'lean': lean, 'hand': hand, 'other': other, **KNEEL}


KNAP_KEYS = [(0.0, kneel((28, 45.5), 20, (41, 44), (43, 50.5))), (0.35, kneel((28, 45.3), 14, (40, 37), (43, 50.5))),
             (0.55, kneel((28.4, 45.8), 26, (43.5, 49), (43, 50.8))), (0.7, kneel((28.2, 45.7), 23, (42.5, 47), (43, 50.5)))]
BIND_KEYS = [(0.0, kneel((28, 45.6), 24, (44.5, 47), (40, 50.5))), (0.25, kneel((28, 45.6), 23, (43, 51.5), (41.5, 46.5))),
             (0.5, kneel((28, 45.6), 22, (39.5, 49), (45, 50))), (0.75, kneel((28, 45.6), 23, (41.5, 45), (43.5, 51.5)))]
for who in ('man', 'woman', 'worker'):
    acting(f'knap_{who}', who, 8, KNAP_KEYS, tool=pebble)
    acting(f'bind_{who}', who, 8, BIND_KEYS)

# Stavitel má vlastní snímky, ať se mu při práci nemění oblečení.
acting('saw_builder', 'builder', SAW, [(0.0, pull), (0.5, push)], tool=bow_saw)
acting('dig_builder', 'builder', DIG, [(0.0, up_spade), (0.3, in_spade), (0.42, in_spade), (0.7, lever)], tool=spade, grip=(0, -12))
for who in ('builder', 'builder_woman'):
    acting(f'knap_{who}', who, 8, KNAP_KEYS, tool=pebble)
    acting(f'bind_{who}', who, 8, BIND_KEYS)
for i in range(LIFT):
    pose = between(LIFT_KEYS, i / (LIFT - 1))
    figure(f'lift_builder_{i}', LOOKS['builder'], hip=pose['hip'], lean=pose['lean'], feet=((26, GROUND), (36.5, GROUND)), hands=(pose['hand'], pose['other']), load=pose['log'])
    pose = between(STOOP_KEYS, i / (LIFT - 1))
    figure(f'stoop_builder_woman_{i}', LOOKS['builder_woman'], hip=pose['hip'], lean=pose['lean'], feet=((26, GROUND), (36.5, GROUND)), hands=(pose['hand'], pose['other']))

# S prvními nástroji: kamenným kladivem staví i kácí.
for name, kind, tool in (('chopflint', 'worker', stone_hammer), ('hammerstone', 'builder', stone_hammer), ('hammerstone_woman', 'builder_woman', stone_hammer)):
    ready = {'hip': (30, 34.6), 'lean': 6, 'hand': (41, 28), 'angle': 20, **STANCE}
    back = {'hip': (29, 34.4), 'lean': -4, 'hand': (37, 18), 'angle': -40, **STANCE}
    hit = {'hip': (31.8, 35.6), 'lean': 17, 'hand': (46.5, 30), 'angle': 76, **STANCE}
    after = {'hip': (31.6, 35.5), 'lean': 14, 'hand': (45.6, 29.4), 'angle': 68, **STANCE}
    acting(name, kind, CHOP, [(0.0, ready), (0.38, back), (0.46, back), (0.56, hit), (0.68, after)], tool=tool)

# Stojí a chodí s prvními nástroji.
for kind, tool, how in (('worker', stone_hammer, 'shoulder'), ('builder', stone_hammer, 'shoulder'), ('builder_woman', stone_hammer, 'shoulder'), ('miner', stone_hammer, 'shoulder')):
    settler(kind + '_p', tool=tool, **LOOKS[kind])
    walking(kind, tool, how, name=kind + '_p')


# ---------- sklizeň podle druhu pole ----------
def sickle(s, x, y):
    """Srp: krátká rukojeť a zahnutá čepel."""
    return (haft(f'M{x - 0.6} {y + 4} L{x + 1} {y - 3}', 1.7)
            + form(s, f'M{x + 0.6} {y - 2.4} Q{x + 4} {y - 12} {x + 11} {y - 8} Q{x + 13} {y - 4} {x + 9} {y + 1} Q{x + 10.6} {y - 6} {x + 6} {y - 7} Q{x + 3} {y - 7} {x + 1.8} {y - 2} Z', '#b9bfc2', 0.4))


def tub(s, x, y):
    """Dížka s krmením, drží se oběma rukama."""
    return (form(s, f'M{x - 1} {y - 4.6} L{x + 9.6} {y - 4.6} L{x + 8.4} {y + 4.4} L{x + 0.2} {y + 4.4} Z', '#8a5a2b')
            + dot(x + 4.3, y - 4.6, 5.3, 1.5, '#c9b06a', 0.45)
            + thin(f'M{x - 0.7} {y - 2} L{x + 9.2} {y - 2} M{x - 0.2} {y + 1.6} L{x + 8.7} {y + 1.6}', '#4d4a44', 0.9))


def cob(s, x, y):
    return (form(s, f'M{x} {y - 6} Q{x + 3.6} {y - 2} {x + 1.6} {y + 4} L{x - 1.6} {y + 4} Q{x - 3.6} {y - 2} {x} {y - 6} Z', '#f0c93e', 0.4)
            + form(s, f'M{x - 1.6} {y + 4} Q{x - 5} {y} {x - 2.6} {y - 3} Q{x - 1.6} {y + 1} {x + 0.4} {y + 4} Z', '#6ea53c', 0.35))


def apple(s, x, y):
    return dot(x + 0.6, y - 1.8, 1.9, 1.9, '#c3352f', 0.4) + dot(x, y - 2.5, 0.5, 0.45, '#ffb0a0')


def on_ground(s):
    return basket(s, 49, 46.5)


def corn_on_ground(s):
    return on_ground(s).replace('#8e2b33', '#f0c93e').replace('#e08890', '#fff0a0')


def gathering(name, keys, carried=None, held=(0.0, 0.0), who='farmer', **fixed):
    """Sklizeň; carried se drží v ruce jen v čase held."""
    for i in range(HARVEST):
        t = i / HARVEST
        pose = between(keys, t)
        kw = dict(fixed)
        if carried is not None and held[0] <= t <= held[1]:
            kw['tool'] = carried
        figure(f'{name}_{i}', LOOKS[who], hip=pose['hip'], lean=pose['lean'], nod=pose.get('nod', 0), angle=pose.get('angle', 0),
               feet=((26, GROUND), (36.5, GROUND)), hands=(pose['hand'], pose['other']), **kw)


UP, DOWN = {'hip': (31, 33.4), 'lean': -3, 'nod': -16}, {'hip': (30, 35.4), 'lean': 27, 'nod': 6}
gathering('picker', [(0.0, {**UP, 'hand': (41, 9), 'other': (39, 13)}), (0.22, {**UP, 'hand': (42, 6), 'other': (38, 12)}), (0.36, {**UP, 'hand': (41, 11), 'other': (38, 14)}),
                     (0.62, {**DOWN, 'hand': (47, 42), 'other': (41, 38)}), (0.74, {**DOWN, 'hand': (47, 43), 'other': (41, 38)})],
          carried=apple, held=(0.25, 0.66), under=on_ground)
# Řezbář bez práce: v houpacím křesle si ořezává klacík.
def rocking_chair(s):
    wood, dark = '#9a6a3c', '#6f4a28'
    return (form(s, 'M13 56.6 Q29 63.6 47 56.4 L47.6 58 Q29 66.4 12.4 58.2 Z', dark, 0.45)
            + limb(s, [(21, 46), (19.5, 60)], [2.4, 2.4], dark) + limb(s, [(36, 46), (38.5, 59.6)], [2.4, 2.4], dark)
            + limb(s, [(22, 47), (16.5, 24)], [3.0, 2.6], wood) + form(s, 'M14 24.5 Q16.4 21.4 19.6 23.4 L18.8 26 L14.8 26.4 Z', dark, 0.4)
            + form(s, 'M19.6 45.6 L38.4 45.6 L38.4 48.4 L20 48.4 Z', wood, 0.45)
            + limb(s, [(18.6, 37.5), (33, 39.5)], [1.8, 1.8], wood) + limb(s, [(33, 39.5), (34.5, 46)], [1.8, 1.8], wood))


def whittle(s, x, y):
    return (limb(s, [(x - 1, y + 1.6), (x + 9, y - 3.4)], [2.4, 1.6], '#b98a52')
            + form(s, f'M{x + 0.5} {y - 1.2} L{x + 4.6} {y - 5.6} L{x + 5.6} {y - 4.4} L{x + 1.8} {y - 0.2} Z', '#c9cac2', 0.3))


for i, hand in enumerate(((39.5, 36.5), (41.5, 37.5), (40.5, 39), (38.5, 37.5))):
    figure(f'rocker_woodcarver_{i}', LOOKS['woodcarver'], hip=(28.5, 43.5), lean=-10, nod=10,
           feet=((43, 55), (39.5, 55.5)), hands=(hand, (hand[0] + 1.5, hand[1] + 1.5)), tool=whittle, under=rocking_chair)


# Sbírání z keře: v podřepu trhá bobule z nízkých větví a dává je do košíku na zemi.
def berry(s, x, y):
    return dot(x + 0.4, y - 1, 1.5, 1.5, '#8e2b33', 0.35) + dot(x + 2, y + 0.2, 1.3, 1.3, '#8e2b33', 0.35) + dot(x, y - 1.4, 0.45, 0.4, '#e08890')


def low_basket(s):
    return basket(s, 50, 45.5)


for i in range(HARVEST):
    t = i / HARVEST
    pose = between([(0.0, kneel((28, 45.4), 16, (46, 40), (41, 44))), (0.18, kneel((28.2, 45.4), 22, (48, 38), (42, 43))),
                    (0.3, kneel((28, 45.4), 14, (43, 39), (43, 42))), (0.46, kneel((28.3, 45.6), 27, (49, 46), (42, 43))),
                    (0.58, kneel((28.2, 45.5), 20, (44, 42), (46, 40))), (0.76, kneel((28, 45.4), 18, (42, 42), (48, 38))),
                    (0.9, kneel((28, 45.5), 23, (45, 44), (48, 47)))], t)
    figure(f'bushpick_{i}', LOOKS['gatherer'], hip=pose['hip'], lean=pose['lean'], feet=(pose['near_foot'], pose['far_foot']),
           hands=(pose['hand'], pose['other']), tool=berry if 0.18 <= t <= 0.46 else None, under=low_basket)


BENT = {'hip': (28.4, 36.4), 'nod': 4}
gathering('reaper', [(0.0, {**BENT, 'lean': 33, 'hand': (48, 41), 'other': (47, 37), 'angle': 34}), (0.45, {**BENT, 'lean': 40, 'hand': (38, 46), 'other': (46, 39), 'angle': -34}),
                     (0.6, {**BENT, 'lean': 40, 'hand': (37.6, 45.6), 'other': (45, 38), 'angle': -34})], tool=sickle)
STEM = {'hip': (31, 33.8), 'lean': 3, 'nod': 0}
gathering('cobber', [(0.0, {**STEM, 'hand': (45, 22), 'other': (43, 25)}), (0.2, {**STEM, 'hand': (45.6, 24), 'other': (43, 26)}), (0.36, {**STEM, 'hand': (41, 28), 'other': (42, 27)}),
                     (0.62, {**DOWN, 'hand': (47, 41.5), 'other': (41, 37)}), (0.74, {**DOWN, 'hand': (47, 43), 'other': (41, 38)})],
          carried=cob, held=(0.12, 0.66), under=corn_on_ground)
gathering('feeder', [(0.0, {'hip': (30.6, 33.8), 'lean': 3, 'nod': 0, 'hand': (35, 32), 'other': (44, 33), 'angle': 0}), (0.4, {'hip': (31.4, 34.6), 'lean': 17, 'nod': 6, 'hand': (41, 32), 'other': (49, 36), 'angle': 58}),
                     (0.68, {'hip': (31.4, 34.6), 'lean': 17, 'nod': 6, 'hand': (41, 31.4), 'other': (49, 36), 'angle': 64})], tool=tub, who='herder')  # ke zvířatům chodí jen muži
gathering('sower', [(0.0, {'hip': (31, 33.6), 'lean': 3, 'nod': 2, 'hand': (35.6, 33), 'other': (37, 32)}), (0.34, {'hip': (31, 33.8), 'lean': 7, 'nod': 4, 'hand': (45, 30), 'other': (37, 32)}),
                    (0.5, {'hip': (31.4, 34), 'lean': 9, 'nod': 6, 'hand': (48.6, 25), 'other': (37, 32)})])


def milk_pail(s):
    """Dížka na mléko na zemi, z ruky do ní stříká."""
    return (form(s, 'M44 45.5 L54 45.5 L52.8 56 L45.2 56 Z', '#8d9296') + dot(49, 45.5, 5.2, 1.6, '#f7f3ea', 0.45)
            + thin('M44.4 49 L53.6 49', '#4d4a44', 0.9))


# Dojení: dřepí u dížky a střídá ruce.
for i in range(HARVEST):
    up = (0, 1.6, 3.4, 1.6, 0, 1.6, 3.4, 1.6)[i % 8]
    figure(f'milker_{i}', LOOKS['herder'], hip=(28.4, 42.5), lean=22, nod=6, feet=((24, GROUND), (38, GROUND)),
           hands=((46.5, 37.5 + up), (50.5, 40.9 - up)), under=milk_pail)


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

def deer(name, bow_down, tail=0.0):
    """Jelen z boku; bow_down 0 = kouká, 1 = pase se."""
    s = Svg()
    c = '#b57b46'
    head = (path('M37 33 Q42 24 43 17 L51 19 Q49 30 46 37 Z', s.grad(c))
            + path('M41 14 Q46 10 52 15 L60 20 Q60 24 55 23 L46 22 Q40 20 41 14 Z', s.grad(c))
            + path('M42 14 L36 10 L43 10 Z', s.grad(c)) + line('M46 12 Q42 7 43 1 M44 7 L39 4 M49 12 Q52 6 57 3 M52 7 L59 8', 2.0, '#7a5a34')
            + ell(50, 17, 1.2, 1.2, O) + ell(59.5, 21, 1.6, 1.4, O))
    save(name, s, shadow(31, 56, 24, 4)
         + rod('M20 40 L18 54', shade(c, -0.3), 3) + rod('M38 41 L40 54', shade(c, -0.3), 3) + rod('M24 41 L25 55', c, 3) + rod('M43 40 L45 55', c, 3)
         + f'<g transform="rotate({tail:.1f} 13 32)">' + path('M12 33 L8 29 L14 29 Z', '#f0e2c4') + '</g>'
         + path('M11 37 Q12 26 27 29 Q38 28 45 32 Q48 44 35 45 Q13 47 11 37 Z', s.grad(c))
         + ''.join(ell(x, y, 1.3, 1, '#f0e2c4', 'stroke="none"') for x, y in ((20, 33), (26, 35), (32, 33), (23, 39)))
         + f'<g transform="rotate({86 * bow_down:.1f} 41 34)">{head}</g>', px=192, stroke=1.4)


for i in range(8):
    # 0 = hlava nahoře ... 5 = u země, 6 a 7 = ukusuje trávu
    deer(f'deer_{i}', (0, 0.12, 0.4, 0.72, 0.94, 1.0, 0.95, 0.9)[i], tail=(0, 18, -12, 8, 0, 14, -8, 0)[i])


def leaves(s, color, blobs):
    # Nejdřív obrys celé koruny, pak výplně bez obrysu, ať koruna drží pohromadě.
    out = ''.join(ell(x, y, r + 1.1, r + 1.1, O, 'stroke="none"') for x, y, r in blobs)
    return out + ''.join(ell(x, y, r, r, s.grad(color), 'stroke="none"') for x, y, r in blobs)


# pole a zvířata: nastroje/art_pole.py


def logs(s, spots):
    return ''.join(ell(x, y, 4, 4, s.grad('#c99a5c')) + ell(x, y, 1.8, 1.8, 'none', f'stroke="{DARK}" stroke-width="0.8"') for x, y in spots)


# ---------- srdce s životy tábora (kožené, se švy a záplatami) ----------
def _hearts():
    CX, CY = 132, 132
    def hp(r, x=CX, y=CY):
        return f'M{x} {y+r*.92} C{x-r*1.55} {y-r*.02} {x-r} {y-r*1.18} {x} {y-r*.42} C{x+r} {y-r*1.18} {x+r*1.55} {y-r*.02} {x} {y+r*.92} Z'
    def p(d, fill='none', st=O, w=5, extra=''):
        return f'<path d="{d}" fill="{fill}" stroke="{st}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
    def clip(r, frac, color, x=CX, y=CY):
        top = y + r*.92 - frac * (r*1.75)
        wave = f'M{x-r*1.6} {top} q{r*.4} {-r*.14} {r*.8} 0 t{r*.8} 0 t{r*.8} 0 t{r*.8} 0 V{y+r*1.2} H{x-r*1.6} Z'
        return f'<clipPath id="h"><path d="{hp(r, x, y)}"/></clipPath><g clip-path="url(#h)">' + (p(wave, color, 'none', 0) if frac < 1 else p(hp(r, x, y), color, 'none', 0)) + '</g>'
    def shine(r): return f'<ellipse cx="{CX-r*.5}" cy="{CY-r*.4}" rx="{r*.22}" ry="{r*.14}" fill="#fff" opacity="0.6"/>'
    def num(n, y=CY+12, size=36):
        at = f'<text x="{CX}" y="{y}" font-family="DejaVu Sans" font-weight="bold" text-anchor="middle" font-size="{size}"'
        return f'{at} fill="{O}" stroke="{O}" stroke-width="8" stroke-linejoin="round">{n}</text>{at} fill="#fff">{n}</text>'
    def crack(d): return p(d, st=O, w=5) 
    def bandage(x, y, a):
        return f'<g transform="translate({x} {y}) rotate({a})"><rect x="-30" y="-10" width="60" height="20" rx="8" fill="#e8d6b0" stroke="{O}" stroke-width="4"/><rect x="-9" y="-10" width="18" height="20" fill="#cbb283"/>' + ''.join(f'<circle cx="{i}" cy="{j}" r="1.6" fill="{O}"/>' for i in (-4,4) for j in (-4,4)) + '</g>'
    def drop(x, y, k=1): return p(f'M{x} {y-13*k} Q{x+10*k} {y} {x+7*k} {y+5*k} A{8*k} {8*k} 0 0 1 {x-7*k} {y+5*k} Q{x-10*k} {y} {x} {y-13*k} Z', '#b51f1a', w=3)
    R = 62
    C1 = f'M{CX-6} {CY-28} l12 18 l-14 14 l10 16'
    C2 = f'M{CX+56} {CY-16} l-18 8 l4 14 l-16 8 M{CX-58} {CY-6} l20 4 l2 14'
    
    def B(n, lv):   # kožené srdce se švy, trhá se a záplatuje
        col = ('#c8432f', '#b4402f', '#98392c', '#7a3028')[lv]
        b = p(hp(R), col, w=6) + p(hp(R*.82, y=CY), st='#f0d9a8', w=3, extra='stroke-dasharray="8 8"')
        if lv >= 1: b += p(f'M{CX+22} {CY-36} h30 l-4 28 h-28 Z', '#b98448', w=4) + p(f'M{CX+22} {CY-28} l-7 3 M{CX+52} {CY-26} l7 -2 M{CX+30} {CY-8} l-3 8', st='#f0d9a8', w=3)
        if lv >= 2: b += p(f'M{CX-48} {CY-8} l16 10 l-6 8 l18 14', '#2a120d', w=4) + p(f'M{CX-46} {CY+4} l14 -8 M{CX-38} {CY+18} l14 -8', st='#f0d9a8', w=3)
        if lv >= 3: b += p(f'M{CX-12} {CY+30} l14 12 l-4 22 l-12 -16 Z', '#2a120d', w=4) + bandage(CX-20, CY-30, -35) + drop(CX+30, CY+52)
        return b
    for lv in range(4):
        s = Svg()
        save(f'srdce_{lv}', s, f'<g transform="translate(32 32) scale(0.36) translate(-132 -132)">{B(0, lv)}</g>', px=168, stroke=0)


_hearts()


# Pila: otevřená dílna pod sedlovou střechou, uvnitř kláda na kozách a rámová pila (návrh A).
def thin_rod(d, color, w):
    return (f'<path d="{d}" fill="none" stroke="{O}" stroke-width="{w + 1.7}"/>'
            f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}"/>')


s = Svg()
body = shadow(32, 57, 31, 5) + path('M9 27 h46 v27 h-46 Z', s.grad('#4a3422'))
body += thin_rod('M10 27 V55', WOOD, 3) + thin_rod('M54 27 V55', WOOD, 3)
body += ''.join(thin_rod(f'M{x-4} 56 L{x+2} 46 M{x+4} 56 L{x-2} 46', DARK, 2.2) for x in (19, 43))
# Kláda na kozách.
body += path('M10 38.5 L50 38.5 L50 47.5 L10 47.5 Z', s.grad('#8a5a30')) + ell(50, 43, 2.9, 4.5, '#e0bd85')
body += ell(50, 43, 1.1, 1.8, 'none', f'stroke="{DARK}" stroke-width="0.7"') + line('M13 42 h6 M23 45 h7', 0.7, '#5a3a20')
# Rámová pila: dvě ramena, rozpěra, šňůra a ozubený list.
body += thin_rod('M25 29 v24 M39 29 v24', WOOD, 2) + thin_rod('M25 36.2 h14', WOOD, 1.4) + line('M25 30 h14', 0.9, '#f2ead6')
teeth = ''.join(f'L{39 - i * 2.8:.1f} 50.6 L{37.6 - i * 2.8:.1f} 53.2 ' for i in range(5))
body += path(f'M25 50 L39 50 {teeth}L25 50.6 Z', '#d3d8d8', 'stroke-width="0.8"')
# Štít a střecha.
body += path('M7 31 L32 9 L57 31 Z', s.grad('#c9a06a')) + line('M32 11 V30 M23 23 V30 M41 23 V30', 0.8, '#7a5530')
body += path('M2 30 L32 5 L62 30 L58 33 L32 11 L6 33 Z', s.grad('#a5552f'))
body += ''.join(path(f'M{46 + (i % 2) * 1.5} {57 - i * 3.2} h15 v3.2 h-15 Z', s.grad('#d9ae6e'), 'stroke-width="0.9"') for i in range(3))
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
    pathlib.Path(f'kresby/{name}.svg').write_text(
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
    pathlib.Path(f'kresby/{name}_shadow.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="0 0 128 128"><g opacity="0.26">{sh}</g></svg>')


giant_trebuchet('trebuchet', False)
giant_trebuchet('trebuchet_throw', True)

# ---------- vrcholné jednotky: rytíř, mušketýr, kanón, rakety ----------
STEEL, IRON, RED, WHITE, GOLD = '#b9bec4', '#55524c', '#b8303a', '#f2ead6', '#d9a93f'


def shine(x1, y1, x2, y2, w=1.0, c='#ffffff'):
    return f'<path d="M{x1} {y1} L{x2} {y2}" stroke="{c}" stroke-width="{w}" fill="none" opacity="0.7"/>'


def shadow_file(name, shapes):
    pathlib.Path(f'kresby/{name}_shadow.svg').write_text(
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
save('log', s, shadow(32, 42, 27, 4.4) + path('M10 26 L54 26 L54 41 L10 41 Z', s.grad('#8a5a2b'))
     + line('M16 30 L30 30 M36 34 L50 34 M20 38 L32 38', 1.0, '#5e3d22') + ring_end(s, 10, 33.5, 4.2, 7.5) + ring_end(s, 54, 33.5, 4.2, 7.5), px=192, stroke=1.4)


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
# Dům je o kus užší, ať vedle něj stojí břízky a nic se nepřekrývá.
house = body[len(shadow(33, 57, 31, 5)):]
body = shadow(33, 57, 31, 5) + f'<g transform="translate(0.4 7.9) scale(0.86)">{house}</g>'
body += rod('M54.5 57 L53.5 31', '#e8e4d6', 2.2) + rod('M60 57 L61 38', '#e8e4d6', 1.8)
body += line('M53.8 51 h1.8 M53.2 44 h1.8 M53.9 38 h1.4 M59.4 50 h1.5 M59.9 44 h1.5', 1, '#33332e')
body += leaves(s, '#8cb83e', ((55, 30, 4), (58, 34, 3.6), (54.5, 24, 5.5), (60.5, 37, 4.2), (59.5, 31.5, 3.5)))
# dva malé hříbky: silná světlá noha a hnědý klobouk
for x, y, k in ((51.6, 58, 1.0), (57.3, 59.5, 0.8)):
    body += path(f'M{x - 1.1 * k} {y - 2.6 * k} Q{x - 1.9 * k} {y} {x} {y} Q{x + 1.9 * k} {y} {x + 1.1 * k} {y - 2.6 * k} Z', '#efe3c4', 'stroke-width="0.6"')
    body += path(f'M{x - 2.7 * k} {y - 2.3 * k} Q{x - 2.4 * k} {y - 5.6 * k} {x} {y - 5.6 * k} Q{x + 2.4 * k} {y - 5.6 * k} {x + 2.7 * k} {y - 2.3 * k} Z', s.grad('#8a5229'), 'stroke-width="0.7"')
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
# Prodej jednotky: kožený měšec se zlatem.
s = Svg()
save('ico_sell', s, '<g transform="scale(0.64)">'
     + path('M36 32 C14 48 8 70 20 84 C32 96 68 96 80 84 C92 70 86 48 64 32 Z', '#a9763e')
     + path('M36 32 L28 12 L42 20 L50 8 L58 20 L72 12 L64 32 Z', '#c4935a')
     + line('M34 32 Q50 40 66 32', 6, '#f0c14b')
     + line('M40 56 C36 66 40 76 50 78 M28 66 q2 8 8 12', 3.5)
     + ell(78, 84, 11, 11, '#f0c14b') + ell(88, 68, 8, 8, '#f0c14b') + '</g>', px=104, stroke=3.5)
s = Svg()
save('ico_hammer', s, f'<g transform="translate(32 32) rotate(38) scale(2.7) translate(-1.2 6)">{mallet(s, 0, 0)}</g>', px=96, stroke=0.6)
s = Svg()
s = Svg()
save('ico_axe', s, f'<g transform="translate(32 32) rotate(38) scale(2.6) translate(-3.2 6)">{axe(s, 0, 0)}</g>', px=96, stroke=0.6)
s = Svg()
# klas a prasečí hlava: volba farmy
s = Svg()
ear = rod('M32 60 L32 26', '#c99a2e', 3)
for y in (40, 31, 22):
    ear += path(f'M31 {y} Q17 {y - 3} 18 {y - 17} Q30 {y - 14} 31 {y} Z', s.grad('#efc23c'))
    ear += path(f'M33 {y} Q47 {y - 3} 46 {y - 17} Q34 {y - 14} 33 {y} Z', s.grad('#efc23c'))
ear += path('M32 18 Q24 10 32 2 Q40 10 32 18 Z', s.grad('#efc23c')) + rod('M32 50 Q44 50 48 40', '#c99a2e', 2.4)
save('ico_wheat', s, ear, px=96, stroke=2.2)
s = Svg()
pink = '#e0a193'
head = path('M14 24 L6 6 Q22 7 27 17 Z', s.grad(pink)) + path('M50 24 L58 6 Q42 7 37 17 Z', s.grad(pink))
head += ell(32, 35, 24, 22, s.grad(pink)) + ell(32, 43, 13, 10, s.grad('#ec8f8a'))
head += ''.join(ell(x, 43, 2.6, 4, '#7a3f3a', 'stroke="none"') for x in (27, 37)) + ''.join(ell(x, 28, 3, 3.4, '#2b1c12', 'stroke="none"') + ell(x + 1, 27, 1, 1, '#fff', 'stroke="none"') for x in (22, 42))
save('ico_pig', s, head, px=96, stroke=2.4)

# ---------- každá profese v jiných šatech ----------
def bow(pull, arrow):
    """Luk v natažené ruce; pull = jak daleko je tětiva."""
    def draw(s, x, y):
        wood = thin(f'M{x} {y - 12} Q{x + 8} {y} {x} {y + 12}', O, 3.0) + thin(f'M{x} {y - 12} Q{x + 8} {y} {x} {y + 12}', '#a9743f', 1.6)
        string = thin(f'M{x} {y - 12} L{x - pull} {y} L{x} {y + 12}', '#e9e1d0', 0.7)
        if arrow:
            string += (thin(f'M{x - pull} {y} L{x - pull + 17} {y}', O, 1.8) + thin(f'M{x - pull} {y} L{x - pull + 17} {y}', '#c99a62', 0.9)
                       + form(s, f'M{x - pull + 16} {y - 2} L{x - pull + 21} {y} L{x - pull + 16} {y + 2} Z', '#8a8d8f', 0.4)
                       + thin(f'M{x - pull} {y - 1.8} l3 1.8 l-3 1.8', '#b8433a', 0.9))
        return wood + string
    return draw


def club(s, x, y):
    """Silná větev jako kyj, když nemá sekeru."""
    return (haft(f'M{x - 1.2} {y + 6} L{x + 2} {y - 11}')
            + form(s, f'M{x + 0.2} {y - 9} Q{x - 1.6} {y - 18} {x + 3.4} {y - 19} Q{x + 7.6} {y - 17} {x + 4} {y - 9.6} Z', '#8a5c34', 0.5))


for i, (pull, arrow) in enumerate(((1, True), (4, True), (8, True), (11, True), (13, True), (13, True), (0, False), (0, False))):
    figure(f'shoot_hunter_{i}', LOOKS['hunter'], hip=(30, 33.8), lean=-2, feet=((24, GROUND), (39, GROUND)),
           hands=((46, 23), (46 - max(pull, 1), 23)), grip=(-max(pull, 1), 0), tool=bow(pull, arrow))
dress('chop_', 'chop_hunter_', 'hunter')
dress('chop_', 'club_hunter_', 'hunter', tool=club, grip=None)

# Chůze s prázdnýma rukama.
dress('man_w', 'woodcarver_w', 'woodcarver')
dress('man_w', 'hunter_w', 'hunter')
dress('man_w', 'herder_w', 'herder')
dress('woman_w', 'farmer_w', 'farmer')
# Kameník a horník chodí s palicí na rameni.
dress('builder_w', 'miner_w', 'miner')
dress('builder_p_w', 'miner_p_w', 'miner')
dress('hammer_', 'hammer_miner_', 'miner')
dress('hammerstone_', 'hammerstone_miner_', 'miner')
# Výroba v dílně.
dress('knap_worker_', 'knap_woodcarver_', 'woodcarver')
dress('bind_worker_', 'bind_woodcarver_', 'woodcarver')
# Zasévání na staveništi (dřív ho dělala sběračka i místo stavitele).
dress('sower_', 'sower_builder_', 'builder')
dress('sower_', 'sower_builder_woman_', 'builder_woman')
# Shýbání, lámání větví a nošení v rukou: každý v tom, co má na sobě.
for who in ('worker', 'builder', 'miner', 'woodcarver', 'hunter', 'herder'):
    dress('stoop_man_', f'stoop_{who}_', who)
    dress('break_man_', f'break_{who}_', who)
    dress('hold_man_w', f'hold_{who}_w', who)
for who in ('gatherer', 'farmer'):
    dress('stoop_woman_', f'stoop_{who}_', who)
    dress('break_woman_', f'break_{who}_', who)
    dress('hold_woman_w', f'hold_{who}_w', who)
dress('break_woman_', 'break_builder_woman_', 'builder_woman')
# hold_builder_woman_w a stoop_builder_woman_ už existují.


s = Svg()
save('ico_basket', s, f'<g transform="translate(32 32) scale(4.0) translate(0 -5.5)">{basket(s, 0, 0)}</g>', px=96, stroke=0.6)
s = Svg()
save('ico_basket_empty', s, f'<g transform="translate(32 32) scale(4.0) translate(0 -5.5)">{basket(s, 0, 0, False)}</g>', px=96, stroke=0.6)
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

# Bez práce: chlapík v klobouku opřený o lopatu.
pathlib.Path('kresby/ico_idle.svg').write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="6 4 124 124">'
    '<path d="M88 48 L98 96" fill="none" stroke="#2b1d12" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/><path d="M88 48 L98 96" fill="none" stroke="#a9743f" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/><path d="M81 48 L95 48" fill="none" stroke="#2b1d12" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/><path d="M81 48 L95 48" fill="none" stroke="#a9743f" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/><path d="M87 92 H109 V106 Q108 115 98 118 Q88 115 87 106Z" fill="#b9c0c4" stroke="#2b1d12" stroke-width="3.5" stroke-linejoin="round"/><path d="M46 80 L32 116" fill="none" stroke="#2b1d12" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/><path d="M46 80 L32 116" fill="none" stroke="#7a5a34" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/><path d="M56 80 L54 116" fill="none" stroke="#2b1d12" stroke-width="18" stroke-linecap="round" stroke-linejoin="round"/><path d="M56 80 L54 116" fill="none" stroke="#7a5a34" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/><path d="M32 117 L40 118" fill="none" stroke="#2b1d12" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/><path d="M32 117 L40 118" fill="none" stroke="#3d2a1a" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/><path d="M54 117 L62 118" fill="none" stroke="#2b1d12" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/><path d="M54 117 L62 118" fill="none" stroke="#3d2a1a" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/><path d="M50 78 L66 50" fill="none" stroke="#2b1d12" stroke-width="32" stroke-linecap="round" stroke-linejoin="round"/><path d="M50 78 L66 50" fill="none" stroke="#c8743a" stroke-width="26" stroke-linecap="round" stroke-linejoin="round"/><path d="M66 50 L78 62 L88 48" fill="none" stroke="#2b1d12" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/><path d="M66 50 L78 62 L88 48" fill="none" stroke="#c8743a" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/><circle cx="84" cy="46" r="7.5" fill="#e8b98e" stroke="#2b1d12" stroke-width="3"/><circle cx="93" cy="46" r="7.5" fill="#e8b98e" stroke="#2b1d12" stroke-width="3"/><path d="M84 42 l9 2" stroke="#2b1d12" stroke-width="1.6" stroke-linecap="round"/><path d="M84 46 l9 2" stroke="#2b1d12" stroke-width="1.6" stroke-linecap="round"/><path d="M84 50 l9 2" stroke="#2b1d12" stroke-width="1.6" stroke-linecap="round"/><circle cx="78" cy="28" r="15" fill="#e8b98e" stroke="#2b1d12" stroke-width="3.5"/><path d="M63 27 Q63 8 78 10 Q93 8 93 27 Q85.5 18.25 78 19.75 Q70.5 18.25 63 27Z" fill="#6b4526" stroke="#2b1d12" stroke-width="2.5" stroke-linejoin="round"/><path d="M73 28 h6" stroke="#2b1d12" stroke-width="2.4" stroke-linecap="round"/><path d="M83 28 h6" stroke="#2b1d12" stroke-width="2.4" stroke-linecap="round"/><path d="M74 36 q4 -4 7 -1 q3 -3 7 1" fill="none" stroke="#6b4526" stroke-width="3.4" stroke-linecap="round"/><path d="M66.75 17.5 Q78 -2 89.25 17.5Z" fill="#d9b45a" stroke="#2b1d12" stroke-width="3" stroke-linejoin="round"/><ellipse cx="78" cy="17.799999999999997" rx="22.5" ry="4.050000000000001" fill="#d9b45a" stroke="#2b1d12" stroke-width="3"/>'
    '</svg>')

# Hromada hlíny se zapíchnutou lopatou vedle staveniště.
pathlib.Path('kresby/heap.svg').write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" viewBox="-36 -58 72 72">'
    '<ellipse cx="0" cy="0" rx="30" ry="6" fill="#2b1d12" opacity=".3"/><path d="M-27 0 Q-18 -24 -2 -22 Q17 -21 28 0 Q0 5 -27 0Z" fill="#8a603a" stroke="#2b1d12" stroke-width="2.5"/><circle cx="-14" cy="-8" r="2.4" fill="#a77a4c"/><circle cx="3" cy="-13" r="2.4" fill="#a77a4c"/><circle cx="13" cy="-6" r="2.4" fill="#a77a4c"/><circle cx="-3" cy="-4" r="2.4" fill="#a77a4c"/><path d="M9 -20 L21 -48" fill="none" stroke="#2b1d12" stroke-width="7" stroke-linecap="round"/><path d="M9 -20 L21 -48" fill="none" stroke="#a9743f" stroke-width="4" stroke-linecap="round"/><path d="M16 -51 L26 -46" fill="none" stroke="#2b1d12" stroke-width="7" stroke-linecap="round"/><path d="M16 -51 L26 -46" fill="none" stroke="#a9743f" stroke-width="4" stroke-linecap="round"/><path d="M3 -23 L15 -18 L12 -12 Q6 -12 1 -16Z" fill="#b9c0c4" stroke="#2b1d12" stroke-width="2.2" stroke-linejoin="round"/>'
    '</svg>')


# ---------- ikonky nastavení ----------
LIGHT_INK = '#f5ead0'


def set_icon(name, body):
    s = Svg()
    save(name, s, body, px=96)


def thick(d, w=5.0, color=LIGHT_INK):
    return rod(d, color, w)


set_icon('ico_set_menu', path('M14 30 L14 56 L50 56 L50 30 L32 14 Z', LIGHT_INK) + thick('M7 33 L32 10 L57 33') + path('M26 40 L38 40 L38 56 L26 56 Z', '#6b4a2f'))
set_icon('ico_set_restart', path('M49 20 A21 21 0 1 0 53 36', 'none', f'stroke="{O}" stroke-width="11"') + line('M49 20 A21 21 0 1 0 53 36', 7, LIGHT_INK) + poly([(36, 23), (57, 28), (57, 6)], LIGHT_INK))
set_icon('ico_set_sound', path('M8 24 L19 24 L34 11 L34 53 L19 40 L8 40 Z', LIGHT_INK) + thick('M43 22 Q51 32 43 42', 3.5) + thick('M50 14 Q64 32 50 50', 3.5))
set_icon('ico_set_range', ell(32, 32, 25, 25, 'none', f'stroke="{LIGHT_INK}" stroke-width="4.5" stroke-dasharray="9 7"') + ell(32, 32, 9, 9, LIGHT_INK))
set_icon('ico_set_test', path('M25 8 L39 8 L39 24 L53 50 Q56 57 48 57 L16 57 Q8 57 11 50 L25 24 Z', LIGHT_INK) + path('M19 40 L45 40 L51 52 L13 52 Z', '#8fd65a', 'stroke="none"'))
set_icon('ico_set_tips', ell(32, 25, 18, 18, '#ffd23e') + path('M23 40 L41 40 L39 54 Q32 60 25 54 Z', '#b9bcc2') + line('M24 47 L40 47', 3, O) + line('M26 20 Q29 13 36 13', 3.5, '#fff4bf'))
set_icon('ico_set_gfx', path('M7 11 L57 11 L57 45 L7 45 Z', LIGHT_INK) + path('M12 16 L52 16 L52 40 L12 40 Z', '#5a9a3f') + path('M12 40 L26 24 L36 34 L42 29 L52 40 Z', '#3d6b2e') + path('M24 55 L40 55 L36 45 L28 45 Z', LIGHT_INK))
set_icon('ico_set_speed', poly([(9, 14), (31, 32), (9, 50)], LIGHT_INK) + poly([(33, 14), (55, 32), (33, 50)], LIGHT_INK))
set_icon('ico_close', thick('M16 16 L48 48', 7) + thick('M48 16 L16 48', 7))
set_icon('ico_check', thick('M12 34 L26 48 L53 17', 7, '#8fd65a'))
set_icon('ico_evolve', path('M10 34 L32 14 L54 34 L42 34 L32 26 L22 34 Z', '#8fd65a') + path('M10 52 L32 32 L54 52 L42 52 L32 44 L22 52 Z', '#ffcc45'))

# bahno: tlapa zvířete, za kterou se táhne (návrh D)
s = Svg()
save('ico_paw', s, '<g transform="translate(31 33) scale(0.66)"><ellipse cx="0" cy="36" rx="46" ry="13" fill="#b07c42" stroke="#2a1b0c" stroke-width="3.5"/><ellipse cx="-12" cy="34" rx="17" ry="4" fill="#d8a86a" opacity="0.8"/><path d="M-20,12 Q-16.0,23.0 -26,34 L-10,34 Q-13.5,23.0 -4,12 Z" fill="#b07c42" stroke="#2a1b0c" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/><path d="M1,13 Q6.0,24.5 -1,36 L13,36 Q8.5,24.5 15,13 Z" fill="#b07c42" stroke="#2a1b0c" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/><path d="M22,15 Q27.5,24.0 25,33 L35,33 Q30.0,24.0 32,15 Z" fill="#b07c42" stroke="#2a1b0c" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/><path d="M-20,-48 L8,-48 Q8,-24 14,-10 Q36,-8 38,8 Q38,18 24,18 L-12,16 Q-24,14 -22,0 Q-16,-22 -20,-48 Z" fill="#8a5a34" stroke="#2a1b0c" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round"/><path d="M31,-2 q9,1 11,8 q-7,0 -12,-3 Z" fill="#f0e6cf" stroke="#2a1b0c" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/><path d="M34,7 q9,1 11,8 q-7,0 -12,-3 Z" fill="#f0e6cf" stroke="#2a1b0c" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/><path d="M26,13 q9,1 11,8 q-7,0 -12,-3 Z" fill="#f0e6cf" stroke="#2a1b0c" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/><path d="M-22,4 Q-10,12 0,9 Q10,17 20,12 Q28,20 34,15 Q30,21 18,18 L-12,17 Q-20,16 -22,4 Z" fill="#b07c42" stroke="#2a1b0c" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/><path d="M-14,-36 l6,6 M-4,-28 l5,7 M-12,-16 l6,6 M14,0 l6,4" fill="none" stroke="#c08a58" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/></g>', px=96, stroke=2.4)
