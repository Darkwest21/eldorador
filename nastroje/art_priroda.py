# Keře, kameny, skály, ruda, hory a kaktusy: tři podoby od každého (jméno, jméno_b, jméno_c).
# K tomu ostnatý jedovatý keř a ozdoby na zem.
import math
import random
import pathlib

exec(pathlib.Path('nastroje/art_stromy.py').read_text().split('OAK, BARK = ')[0])
STATE = 2  # plody na keři: 2 plný, 1 obraný napůl, 0 prázdný

def sh(cx=33, cy=54, rx=27, ry=6): return ell(cx, cy, rx, ry, '#000', 'opacity="0.28" stroke="none"')
def grass(pts, c='#5d8c34'): return ''.join(line(f'M{x} {y} l-2 -5 M{x} {y} l.3 -6.5 M{x} {y} l2.4 -4.5', 1.2, c) for x, y in pts)

def bush(v, berry, green):
    def make(s):
        def fruit(pts, r=2.6):
            pts = pts if STATE == 2 else pts[::2] if STATE == 1 else []
            return ''.join(ell(x, y, r, r, s.grad(berry), 'stroke-width=".8"') + ell(x-r*.35, y-r*.35, r*.28, r*.28, '#ffffff', 'stroke="none" opacity="0.7"') for x, y in pts)
        cl = [(19, 43, 12, 10), (46, 43, 12, 10), (32, 35, 14, 12), (32, 47, 13, 8)]
        if v == 'A':
            f = [(21, 39), (25, 45), (35, 30), (40, 34), (30, 41), (45, 41), (48, 46), (34, 50)]
            return sh(32, 54, 26, 5) + crown(s, green, cl) + fruit(f)
        if v == 'B':
            twigs = ''.join(rod(f'M32 55 Q{(32+x)/2} {y+9} {x} {y}', '#7a5433', 1.6) for x, y in ((13, 38), (51, 37), (24, 24), (41, 25)))
            small = [(15, 37, 9, 7), (49, 36, 9, 7), (24, 25, 10, 8), (41, 25, 9.5, 8), (32, 42, 10, 8)]
            f = [(x+dx, y+dy) for x, y, _, _ in small for dx, dy in ((-3, 3), (1, 5), (4, 2))]
            return sh(32, 55, 24, 4.5) + twigs + crown(s, green, small, 1, True) + fruit(f, 2.1)
        f = [(x+dx, y+dy) for x, y in ((21, 40), (37, 31), (44, 45), (29, 48)) for dx, dy in ((0, 0), (4, 1.5), (1.5, 4.5))]
        flowers = ''.join(ell(x, y, 1.5, 1.5, '#f6f1e2', 'stroke-width=".6"') + ell(x, y, .55, .55, '#e8b43c', 'stroke="none"') for x, y in ((16, 46), (33, 26), (49, 36), (40, 40)))
        return sh(32, 55, 28, 5) + crown(s, green, cl, 2) + fruit(f, 2.2) + flowers + grass(((9, 55), (15, 57), (52, 56), (57, 54)))
    return make

def boulder(s, pts, color, crack=True):
    """Kámen z plošek: světlá horní, tmavá pravá."""
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys); w, h = x1-x0, y1-y0
    d = 'M' + ' L'.join(f'{x} {y}' for x, y in pts) + ' Z'
    top = min(pts, key=lambda p: p[1])
    out = path(d, s.grad(color))
    out += path(f'M{x0+w*.2} {y0+h*.32} L{top[0]} {top[1]+1.2} L{x0+w*.72} {y0+h*.28} L{x0+w*.5} {y0+h*.46} Z', shade(color, .22), 'stroke="none"')
    out += path(f'M{x0+w*.72} {y0+h*.28} L{x1-1.5} {y1-h*.2} L{x0+w*.66} {y1-1.5} L{x0+w*.5} {y0+h*.46} Z', shade(color, -.24), 'stroke="none"')
    if crack: out += line(f'M{x0+w*.5} {y0+h*.46} l-{w*.08} {h*.2} l{w*.05} {h*.22} M{x0+w*.2} {y0+h*.32} l{w*.1} {h*.16}', .9, shade(color, -.45))
    return out

def poly_(x, y, w, h):
    return [(x, y+h), (x+w*.08, y+h*.45), (x+w*.32, y+h*.08), (x+w*.62, y), (x+w*.9, y+h*.3), (x+w, y+h*.85), (x+w*.7, y+h*1.04), (x+w*.25, y+h*1.04)]

def moss(cx, cy, rx, ry, c='#6d8f3a'): return path(bumpy(cx, cy, rx, ry, 9, .25), c, 'stroke="none"')

def rock_(v, color, mossy='#6d8f3a', strata=False):
    def make(s):
        lay = lambda x, y, w: ''.join(line(f'M{x} {y+k} q{w/2} {2.4} {w} {-.6}', 1.3, shade(color, -.3 if i % 2 else .25)) for i, k in enumerate((0, 6, 11)))
        if v == 'A':
            out = sh() + boulder(s, poly_(8, 18, 48, 34), color)
            return out + (lay(14, 33, 34) if strata else moss(24, 27, 8, 4, mossy))
        if v == 'B':
            out = sh(33, 54, 29, 6) + boulder(s, poly_(22, 14, 34, 36), color) + boulder(s, poly_(4, 32, 28, 22), shade(color, -.08))
            out += boulder(s, poly_(33, 41, 18, 13), shade(color, .1), False) + ell(12, 56, 3.5, 2.3, s.grad(color), 'stroke-width=".9"')
            return out + (lay(28, 27, 24) if strata else moss(36, 20, 6, 3, mossy))
        out = sh(33, 55, 29, 6) + boulder(s, poly_(7, 16, 50, 37), color)
        out += line('M20 34 l6 5 l-2 7 M44 27 l-3 8 l5 6', 1.1, shade(color, -.5))
        if strata: out += lay(12, 29, 40) + lay(14, 40, 36)
        else: out += moss(22, 25, 9, 4.5, mossy) + moss(40, 21, 6, 3, shade(mossy, .12)) + moss(46, 46, 6, 4, shade(mossy, -.12))
        return out + boulder(s, poly_(2, 46, 15, 9), shade(color, -.1), False) + grass(((12, 57), (50, 56), (56, 53), (26, 58)), '#b0a050' if strata else '#5d8c34')
    return make

def pebbles(v):
    def make(s):
        c = '#a7a7a0'
        sets = {'A': ((14, 34, 18, 13), (32, 30, 19, 16), (24, 44, 15, 10)), 'B': ((10, 36, 14, 10), (26, 29, 15, 13), (42, 35, 13, 11), (20, 46, 12, 8), (35, 45, 13, 9)),
                'C': ((13, 32, 20, 15), (33, 34, 19, 14), (23, 45, 16, 10))}[v]
        out = sh(32, 50, 25, 6) + ''.join(boulder(s, poly_(*q), shade(c, (-.08, .08, 0)[i % 3]), v != 'B') for i, q in enumerate(sets))
        if v == 'C': out += moss(22, 36, 5, 2.6) + grass(((10, 52), (52, 50), (44, 56)))
        return out
    return make

def ore(v):
    def make(s):
        rockc, o = '#7c7670', '#e89638'
        gem = lambda x, y, r: path(f'M{x} {y-r} L{x+r*.8} {y-r*.2} L{x+r*.4} {y+r} L{x-r*.6} {y+r*.8} L{x-r*.9} {y-r*.1} Z', s.grad(o), 'stroke-width=".9"') + line(f'M{x-r*.3} {y-r*.4} l{r*.3} -{r*.3}', 1.2, '#ffe1a8')
        if v == 'A': return sh() + boulder(s, poly_(8, 18, 48, 34), rockc) + ''.join(gem(*q) for q in ((21, 37, 6), (35, 29, 7), (45, 43, 5), (29, 46, 4)))
        if v == 'B':
            veins = line('M12 44 l9 -7 l6 3 l8 -12 l8 4 l9 -6', 4.6, shade(o, -.45)) + line('M12 44 l9 -7 l6 3 l8 -12 l8 4 l9 -6', 2.4, o)
            return sh() + boulder(s, poly_(6, 16, 52, 38), rockc, False) + veins + gem(30, 46, 4) + gem(49, 40, 3.5)
        cry = ''.join(path(f'M{x-3.4} {y} L{x-2.6+dx*.5} {y-h*.7} L{x+dx} {y-h} L{x+3+dx*.5} {y-h*.68} L{x+3.4} {y} Z', s.grad(o), 'stroke-width="1"') + line(f'M{x-1} {y-2} l{dx*.6} -{h*.6}', 1.0, '#ffe1a8') for x, y, h, dx in ((24, 30, 17, -6), (33, 27, 22, 1), (42, 31, 15, 6)))
        return sh() + cry + boulder(s, poly_(9, 26, 47, 27), rockc) + gem(22, 40, 4) + gem(43, 44, 4.5) + grass(((8, 55), (55, 54)))
    return make

def mountain(v):
    def make(s):
        c = '#8a877e'
        def peak(l, r, tx, ty, base=56, col=None, snow=True):
            col = col or c
            out = path(f'M{l} {base} L{l+(tx-l)*.45} {base-(base-ty)*.52} L{l+(tx-l)*.62} {base-(base-ty)*.5} L{tx} {ty} L{tx+(r-tx)*.35} {ty+(base-ty)*.38} L{tx+(r-tx)*.55} {ty+(base-ty)*.36} L{r} {base} Q{(l+r)/2} {base+5} {l} {base} Z', s.grad(col))
            out += path(f'M{tx} {ty} L{tx+(r-tx)*.35} {ty+(base-ty)*.38} L{tx+(r-tx)*.55} {ty+(base-ty)*.36} L{r-1} {base-1} L{tx+(r-tx)*.15} {base} L{tx+1} {ty+(base-ty)*.5} L{tx-2} {ty+(base-ty)*.25} Z', shade(col, -.25), 'stroke="none"')
            if snow:
                h = (base-ty)*.3; wl = (tx-l)*.26; wr = (r-tx)*.27
                out += path(f'M{tx} {ty} L{tx+wr} {ty+h} L{tx+wr*.45} {ty+h*.78} L{tx+wr*.1} {ty+h*1.15} L{tx-wl*.35} {ty+h*.8} L{tx-wl*.6} {ty+h*1.05} L{tx-wl} {ty+h*.92} Z', '#f2f5f7', 'stroke-width=".8"')
            return out
        if v == 'A': return sh(33, 56, 31, 6) + peak(2, 62, 32, 6) + line('M22 40 l-5 13 M42 38 l6 14', 1.0, '#64625c')
        if v == 'B': return sh(33, 56, 32, 6) + peak(22, 63, 45, 10, 52, shade(c, -.1)) + peak(1, 50, 23, 8) 
        pines = ''.join(path(f'M{x} {y-11} L{x+4} {y} Q{x} {y+2} {x-4} {y} Z', s.grad('#2f5a3f'), 'stroke-width=".8"') for x, y in ((8, 56), (14, 59), (49, 59), (56, 56), (42, 60)))
        return sh(33, 57, 32, 6) + peak(28, 63, 47, 18, 54, shade(c, -.12)) + peak(1, 36, 17, 20, 54, shade(c, -.06)) + peak(8, 56, 31, 4) + line('M24 36 l-4 16 M40 34 l5 18 M31 26 l-1 14', 1.0, '#64625c') + pines
    return make

def cactus(v):
    def make(s):
        g = '#4f8a46'
        def col_(d, w):  return rod(d, g, w) + line(d, .8, shade(g, -.35))
        def thorns(pts): return ''.join(line(f'M{x} {y} l1.6 -1.2 M{x} {y} l1.6 1.2', .6, '#f3f0d0') for x, y in pts)
        spines = thorns([(28.5, y) for y in range(17, 56, 6)] + [(34, y) for y in range(20, 56, 6)] + [(15.5, 29), (15.5, 35), (48, 23), (48, 29)])
        flower = lambda x, y: ''.join(ell(x+math.cos(a)*2.2, y+math.sin(a)*1.8, 1.8, 1.8, '#e0567a', 'stroke-width=".7"') for a in (0, 1.26, 2.5, 3.77, 5.03)) + ell(x, y, 1.3, 1.3, '#f4d25a', 'stroke="none"')
        main = col_('M32 57 V13', 10) + col_('M28 41 H20 Q17 41 17 37 V26', 6.5) + col_('M36 34 H43 Q47 34 47 30 V19', 6.5) + spines
        if v == 'A': return sh(33, 57, 15, 4) + main + flower(32, 8)
        if v == 'B':
            pads = ''.join(ell(x, y, rx, ry, s.grad('#5f9a4c'), f'transform="rotate({a} {x} {y})"') + ''.join(line(f'M{x+dx} {y+dy} l1 -1.4', .8, '#e9edc4') for dx, dy in ((-3, -3), (3, -1), (0, 4), (-4, 3))) for x, y, rx, ry, a in ((32, 46, 10, 12, 0), (21, 33, 7.5, 10, -28), (43, 31, 8, 11, 24), (44, 14, 5, 7, 8)))
            return sh(32, 57, 20, 4.5) + pads + ''.join(ell(x, y, 2.4, 3, s.grad('#c8426a'), 'stroke-width=".8"') for x, y in ((17, 22), (48, 20), (42, 7)))
        barrel = ell(14, 51, 8, 7, s.grad('#5f9a4c')) + ''.join(line(f'M{14+k} 45 q{k*.6} 6 0 12', .8, '#2f5a2c') for k in (-4, 0, 4)) + flower(14, 43)
        return sh(33, 57, 28, 5) + main + flower(17, 22) + flower(47, 15) + barrel + ell(48, 56, 5, 3, s.grad('#c2a070')) + grass(((42, 58), (55, 57), (24, 59)), '#b0a050')
    return make


THINGS = {'rock': lambda v: rock_(v, '#9b9c96'), 'redrock': lambda v: rock_(v, '#b56a45', strata=True),
          'sandstone': lambda v: rock_(v, '#e0b56a', strata=True), 'pebbles': pebbles, 'ore': ore, 'mountain': mountain, 'cactus': cactus}
for v, suffix in (('A', ''), ('B', '_b'), ('C', '_c')):
    for name, make in THINGS.items():
        s = Svg()
        R.seed(11)
        save(name + suffix, s, make(v)(s), px=384 if name == 'mountain' else 256, stroke=1.0 if name == 'mountain' else 1.3)
    for STATE, name in ((2, 'berry'), (1, 'berry_half'), (0, 'berry_empty')):
        s = Svg()
        R.seed(11)
        save(name + suffix, s, bush(v, '#c8323c', '#4b8c3c')(s), px=256, stroke=1.0)


# ---------- jedovatý keř: trnité šlahouny kolem ----------
def cane(d, pts):
    """Šlahoun s trny: body (x, y, směr ve stupních)."""
    out = rod(d, '#4a2f38', 1.7)
    for x, y, a in pts:
        a = math.radians(a)
        dx, dy = math.cos(a), math.sin(a)
        out += path('M%.1f %.1f L%.1f %.1f L%.1f %.1f Z' % (x - dy * 1.7, y + dx * 1.7, x + dx * 5.4, y + dy * 5.4, x + dy * 1.7, y - dx * 1.7), '#e9ddc4', 'stroke-width=".8"')
    return out


def poison(s):
    rnd = random.Random(4)
    b = sh(32, 56, 25, 4.5)
    b += cane('M30 52 Q14 46 8 28', ((10, 33, 200), (13, 40, 160), (9, 29, 265), (19, 47, 130)))
    b += cane('M34 52 Q52 46 57 27', ((56, 32, -15), (52, 41, 30), (57, 28, -80), (45, 48, 60)))
    b += cane('M31 50 Q24 30 27 15', ((25, 24, 190), (27, 17, 300), (25, 34, 170)))
    b += cane('M34 50 Q44 30 40 17', ((42, 26, -10), (41, 19, 240), (41, 35, 15)))
    for i in range(28):
        x, y = 32 + rnd.uniform(-17, 17), 39 + rnd.uniform(-12, 13)
        a, c = rnd.uniform(0, 360), rnd.choice(['#3f4a3a', '#55385a', '#34423a'])
        # zubatý list se špičkou
        d = f'M{x-9:.1f} {y:.1f} L{x-5:.1f} {y-2.4:.1f} L{x-3.6:.1f} {y-5:.1f} L{x:.1f} {y-3:.1f} L{x+3:.1f} {y-4.4:.1f} L{x+10:.1f} {y:.1f} L{x+3:.1f} {y+4.4:.1f} L{x:.1f} {y+3:.1f} L{x-3.6:.1f} {y+5:.1f} L{x-5:.1f} {y+2.4:.1f} Z'
        b += f'<g transform="rotate({a:.0f} {x:.1f} {y:.1f})">' + path(d, s.grad(c)) + line(f'M{x-7:.1f} {y:.1f} H{x+7:.1f}', .7, '#6f5a78') + '</g>'
    for x, y in ((20, 36), (27, 46), (37, 30), (44, 43), (32, 39), (48, 34), (17, 46), (40, 51), (26, 27)):
        b += ell(x, y, 3.8, 3.8, s.grad('#b23ad6'), 'stroke-width="1"') + ell(x - 1.2, y - 1.3, 1.1, 1.1, '#f4d6ff', 'stroke="none"')
    b += cane('M22 56 Q30 49 46 55', ((27, 52.6, 250), (35, 51.5, 285), (42, 53, 300)))
    return b


s = Svg()
save('poison', s, poison(s), px=256, stroke=1.0)


# ---------- ozdoby na zem (nedá se s nimi nic dělat) ----------
def deco(name, body_of, px=192, stroke=1.1):
    s = Svg()
    save(name, s, body_of(s), px=px, stroke=stroke)


# Vysoká tráva: šedá, hra ji barví podle krajiny.
deco('deco_tall', lambda s: ''.join(path(f'M{x-2} 56 Q{x+(t-x)*.3} {56-h*.65} {t} {56-h} Q{x+(t-x)*.45+2} {56-h*.5} {x+2} 56 Z', c, 'stroke="none"')
     for x, t, h, c in ((22, 6, 24, '#9a9a9a'), (26, 17, 36, '#cfcfcf'), (30, 27, 44, '#ffffff'), (34, 38, 40, '#b8b8b8'), (38, 49, 34, '#eeeeee'), (42, 59, 22, '#a8a8a8'), (32, 33, 28, '#8c8c8c'))))
deco('deco_reed', lambda s: ''.join(line(f'M{x} 58 Q{x+d*.3} {58-h*.6} {x+d} {58-h}', 1.6, '#6f8c36') for x, d, h in ((24, -8, 30), (28, -2, 42), (33, 3, 38), (37, 9, 28), (30, 8, 20)))
     + ''.join(ell(x, y, 2.6, 7, s.grad('#7a4a26')) for x, y in ((26, 19), (36, 23))))
deco('deco_lily', lambda s: path('M32 32 L50 27 Q52 42 32 43 Q13 42 14 31 Q17 20 32 21 Q44 21 48 25 Z', s.grad('#4f9446'))
     + ''.join(ell(38 + math.cos(a) * 4, 28 + math.sin(a) * 3, 3.4, 2.6, '#f6eef2', 'stroke-width=".7"') for a in (0, 1.26, 2.5, 3.77, 5.03)) + ell(38, 28, 2.4, 2, '#e8b43c', 'stroke="none"'))
deco('deco_log', lambda s: sh(33, 47, 28, 6) + path('M8 30 H50 V46 H8 Q3 38 8 30 Z', s.grad('#6e4c32')) + ell(50, 38, 5.5, 8, s.grad('#c9a272'))
     + ell(50, 38, 2.6, 4, 'none', 'stroke="#8a6238" stroke-width=".9"') + moss(19, 31, 10, 3.4) + moss(36, 30, 6, 2.6, '#7fa044') + line('M12 39 h14 M30 42 h12', .9, '#4a3222')
     + ''.join(path(f'M{x-1.3} 48 h2.6 l-.4 -5 h-1.8 Z', '#e8dfc8') + path(f'M{x-r} 43.5 Q{x} {43.5-r*1.7} {x+r} 43.5 Z', '#b9433a') for x, r in ((16, 4.4), (23, 3.2))))
deco('deco_fern', lambda s: ''.join(rod(f'M32 52 Q{32+d*.5} {52-h} {32+d} {52-h*.55}', '#4f8f36', 1.0)
     + ''.join(leaf(32 + d * k * .85, 52 - h * 1.4 * k * (1 - k * .55), -1.57 + d * .05 + side * 1.1, 4.6, '#6cb044') for k in (.3, .5, .7, .9) for side in (-1, 1))
     for d, h in ((-24, 22), (-13, 32), (2, 38), (16, 30), (25, 20))))
