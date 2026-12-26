"""Pole (5 druhů) a zvířata do výběhů. Spouštět z kořene projektu: python3 nastroje/art_pole.py"""
import pathlib
import random

X0, Y0, X1, Y1 = 14, 26, 114, 100


E = '#33251a'

def shade(c, k):
    r, g, b = (int(c[i:i+2], 16) for i in (1, 3, 5)); t = 255 if k > 0 else 0
    return '#%02x%02x%02x' % tuple(round(v + (t - v) * abs(k)) for v in (r, g, b))

class S:
    def __init__(s): s.defs = {}
    def g(s, c):
        k = 'g' + c[1:]
        s.defs[k] = (f'<radialGradient id="{k}" cx="0.4" cy="0.3" r="0.75"><stop offset="0" stop-color="{shade(c,.25)}"/>'
                     f'<stop offset="0.6" stop-color="{c}"/><stop offset="1" stop-color="{shade(c,-.3)}"/></radialGradient>')
        return f'url(#{k})'

def P(d, fill, w=0.8, stroke=E): return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'

def L(d, c, w=1.0, o=1.0): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'

def El(x, y, rx, ry, fill, w=0.8, o=1.0):
    st = f'stroke="{E}" stroke-width="{w}"' if w else 'stroke="none"'
    return f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx}" ry="{ry}" fill="{fill}" opacity="{o}" {st}/>'

def rod(d, c, w): return L(d, E, w + 1.4) + L(d, c, w) + L(d, shade(c, .3), w * .3, .8)

def mirror(x): return x + f'<g transform="translate(128 0) scale(-1 1)">{x}</g>'

def ground(s, color, inner=True):
    random.seed(3)
    out = El(64, 104, 58, 5, '#000', 0, .2) + P(f'M{X0} {Y0} L{X1} {Y0} L{X1} {Y1} L{X0} {Y1} Z', s.g(color), 1.0)
    half = ''.join(El(random.uniform(X0+3, 62), random.uniform(Y0+3, Y1-3), 1.6, .9, shade(color, -.25), 0, .8) for _ in range(34))
    return out + mirror(half)

def tree(s, x, y):
    out = El(x, y+9, 11, 3, '#000', 0, .22) + rod(f'M{x} {y+9} L{x} {y}', '#7a5433', 3)
    out += El(x-6, y-2, 7, 6.5, s.g('#3f7a35')) + El(x+6, y-2, 7, 6.5, s.g('#3f7a35')) + El(x, y-8, 9.5, 8.5, s.g('#4a8a3c'))
    for a, b in ((-7, -1), (-2, -10), (4, -5), (7, 0), (0, -1), (-4, -5), (3, -12)):
        out += El(x+a, y+b, 1.7, 1.7, '#c3352f', .4) + El(x+a-.5, y+b-.5, .5, .4, '#ffb0a0', 0)
    return out

def basket(s, x, y):
    return ''.join(El(x+a, y-2+abs(a)*.2, 1.8, 1.8, '#c3352f', .4) for a in (-3, 0, 3)) + P(f'M{x-6} {y-1} L{x+6} {y-1} L{x+4} {y+6} L{x-4} {y+6} Z', s.g('#b08a4e')) + L(f'M{x-5} {y+2} L{x+5} {y+2}', '#6f5128', .8)

def wheat_plant(x, y, h):
    out = L(f'M{x} {y} q-0.6 {-h/2} 0 {-h}', '#b58f2e', 1.0)
    for i in range(3):
        yy = y - h + i*2.1
        out += El(x-1.1, yy+1, .9, 1.7, '#eccb55', .3) + El(x+1.1, yy+1, .9, 1.7, '#eccb55', .3)
    return out + El(x, y-h-1, .9, 1.9, '#f4da75', .3)

def sheaf(s, x, y):
    out = El(x, y+8, 8, 2.4, '#000', 0, .22)
    for dx in (-5, -3, -1, 1, 3, 5):
        out += L(f'M{x+dx*.7} {y+7} L{x+dx*.25} {y} L{x+dx*1.1} {y-9}', '#c9a53c', 1.6)
        out += El(x+dx*1.15, y-10, 1.2, 2.4, '#efd165', .3)
    return out + L(f'M{x-3} {y+1} L{x+3} {y+1}', '#8a5a2b', 2)

def corn_plant(s, x, y):
    out = El(x, y, 4, 1.4, '#000', 0, .2) + rod(f'M{x} {y} L{x} {y-19}', '#5f8f34', 1.4)
    for dy, d in ((-5, -1), (-8, 1), (-12, -1), (-14, 1)):
        out += P(f'M{x} {y+dy} q{d*7} -5 {d*9} 2 q{-d*5} -3 {-d*9} 1 Z', s.g('#6ea53c'), .5)
    out += El(x+2.2, y-10, 1.9, 4, s.g('#f0c93e'), .5) + L(f'M{x+1} {y-8} q3 -1 2.6 -6', '#7fae45', 1)
    return out + L(f'M{x} {y-19} l-2 -4 M{x} {y-19} l0 -5 M{x} {y-19} l2 -4', '#d9c47a', .9)

def pig(s, x, y, k=1.0):
    pink = '#e0a193'
    body = El(0, 9, 13, 3, '#000', 0, .22) + ''.join(rod(f'M{a} 3 L{a} 8', '#c98678', 2.6) for a in (-7, -3, 3, 7))
    body += L('M-11 -2 q-5 -1 -3 -5 q2 -2 3 0', '#c98678', 1.3) + El(-1, 0, 11.5, 8, s.g(pink)) + El(9, -3, 6.5, 6, s.g(pink))
    body += P('M5 -7 L5.5 -13 L10 -8.5 Z', s.g(pink), .6) + P('M10 -8.5 L15 -12 L14 -5 Z', s.g(pink), .6)
    body += El(14.5, -1.5, 2.8, 3.2, '#d07f70', .6) + El(14.6, -2.6, .6, .8, E, 0) + El(14.6, -.4, .6, .8, E, 0) + El(10, -4.5, .9, .9, E, 0)
    return f'<g transform="translate({x} {y}) scale({k})">{body}</g>'

def hen(s, x, y, color='#f1e6d2', k=1.0):
    body = El(0, 7, 7, 2, '#000', 0, .22) + L('M-2 4 L-2 8 M2 4 L2 8', '#d8942a', 1.1)
    body += P('M-7 -4 Q-10 -10 -5 -9 L-2 -4 Q4 -6 5 -9 Q9 -11 9 -7 Q11 0 5 4 Q-4 7 -7 -4 Z', s.g(color), .7)
    body += L('M-3 -1 q4 4 7 0', shade(color, -.3), 1) + P('M5 -10 q1 -3 2 -1 q2 -2 2 1 Z', '#c3352f', .4) + P('M9 -8 L12.5 -6.5 L9 -5.5 Z', '#e0a02a', .4) + El(7.3, -7.6, .7, .7, E, 0)
    return f'<g transform="translate({x} {y}) scale({k})">{body}</g>'

def nest(s, x, y):
    return El(x, y+2, 9, 4.5, s.g('#c9a23f')) + ''.join(El(x+a, y+b, 2.2, 2.8, '#f8f0de', .5) for a, b in ((-3, 0), (2, -1), (0, 2))) + L(f'M{x-8} {y+3} q8 4 16 0', '#8a6a24', 1)

def trough(s, x, y):
    return P(f'M{x-13} {y} L{x+13} {y} L{x+10} {y+7} L{x-10} {y+7} Z', s.g('#8a5a2b')) + P(f'M{x-11} {y+1} L{x+11} {y+1} L{x+9} {y+3.5} L{x-9} {y+3.5} Z', '#c9b06a', 0)

def cow(s, graze=False):
    """Strakatá kráva z boku, kouká doprava. graze = hlava u země."""
    white, spot, dark = '#efe8da', '#4a3426', '#b9ab97'
    out = El(0, 16, 21, 3.5, '#000', 0, .22)
    out += rod('M-13 4 L-14 15', dark, 3.4) + rod('M7 4 L6 15', dark, 3.4)
    out += L('M-18 -5 q-7 3 -5 13', E, 2.6) + L('M-18 -5 q-7 3 -5 13', white, 1.2) + El(-23, 9, 2, 2.8, spot, .5)
    out += P('M-19 -3 Q-18 -11 -6 -10 Q6 -11 14 -7 Q18 1 12 7 Q2 10 -8 8 Q-19 9 -19 -3 Z', s.g(white))
    out += P('M-15 -8 Q-8 -10 -5 -5 Q-7 1 -13 0 Q-18 -2 -15 -8 Z', spot, 0) + P('M2 -9 Q10 -9 11 -3 Q8 2 3 0 Q-1 -4 2 -9 Z', spot, 0) + P('M-4 5 Q0 2 4 5 Q2 9 -3 8 Z', spot, 0)
    out += El(-6, 9, 4.6, 3, '#e8a79a', .6) + L('M-8 11 v2 M-5 11.6 v2', '#c98678', 1.4)
    out += rod('M-8 6 L-8 16', white, 3.6) + rod('M12 4 L13 16', white, 3.6) + El(-8, 16, 2.2, 1.4, spot, .4) + El(13, 16, 2.2, 1.4, spot, .4)
    head = P('M-3 -6 Q4 -9 8 -3 L10 5 Q8 9 3 8 Q-3 6 -3 -6 Z', s.g(white)) + P('M-3 -6 Q1 -8 3 -5 Q2 0 -2 0 Z', spot, 0)
    head += El(7, 6, 4.4, 3.4, '#e8a79a', .7) + El(5.6, 6, .7, .8, E, 0) + El(8.8, 6, .7, .8, E, 0) + El(2.5, -1.5, 1, 1.1, E, 0)
    head += P('M-3 -5 L-9 -6 L-5 -1 Z', s.g(white), .6) + L('M-1 -8 q-2 -4 1 -6 M4 -7.6 q3 -3 1 -6', '#e8dcb8', 1.8)
    if graze:
        return out + P('M10 -7 Q17 -3 19 6 L13 9 Q10 2 7 -2 Z', s.g(white), .7) + f'<g transform="translate(17 8) rotate(18)">{head}</g>'
    return out + P('M9 -7 Q15 -10 19 -10 L20 -2 Q15 -1 12 3 Z', s.g(white), .7) + f'<g transform="translate(18 -8)">{head}</g>'

def hay(s, x, y):
    return El(x, y + 4, 11, 3, '#000', 0, .2) + P(f'M{x-10} {y+4} Q{x-8} {y-8} {x} {y-7} Q{x+9} {y-8} {x+10} {y+4} Z', s.g('#d9b14a')) + L(f'M{x-6} {y+2} l3 -6 M{x-1} {y+3} v-8 M{x+4} {y+2} l2 -6', '#8a6a24', .8)

def cows(s):
    return hay(s, 24, 36) + hay(s, 33, 33) + trough(s, 100, 33)

def fence_rail(s):
    post = lambda x, y: rod(f'M{x} {y+2} L{x} {y-9}', '#9a6b3c', 3.2)
    back = rod(f'M{X0} {Y0-6} L{X1} {Y0-6}', '#8a5a2b', 1.8) + ''.join(post(x, Y0) for x in (X0, 39, 64, 89, X1))
    sides = mirror(rod(f'M{X0} {Y0-6} L{X0} {Y1-6}', '#8a5a2b', 1.8) + ''.join(post(X0, y) for y in (51, 76)))
    front = mirror(rod(f'M{X0} {Y1-6} L52 {Y1-6}', '#8a5a2b', 1.8) + rod(f'M{X0} {Y1-2} L52 {Y1-2}', '#8a5a2b', 1.4) + post(X0, Y1) + post(33, Y1) + rod(f'M52 {Y1+2} L52 {Y1-14}', '#7a5433', 4))
    return back + sides, front

def sty(s):  # nízký srub s plochou prkennou stříškou
    out = El(34, 53, 21, 3.5, '#000', 0, .25)
    for y in (50, 46, 42):
        out += rod(f'M18 {y} L50 {y}', '#8a6236', 3.6) + El(17, y, 2.1, 2.1, '#d2a86a', .6) + El(51, y, 2.1, 2.1, '#d2a86a', .6)
    out += P('M24 52 L24 44 Q34 39 44 44 L44 52 Z', '#22160d')
    out += P('M13 40 L19 28 L49 28 L55 40 Z', s.g('#6d5a47')) + ''.join(L(f'M{x} 29 L{x + (x-34)*0.22:.1f} 39', '#3e3126', .9) for x in (25, 31, 37, 43))
    return out + P('M13 40 L55 40 L54 43 L14 43 Z', '#4a3b2d', .6)

def coop2(s):  # vysoký červený kurník na nožičkách
    out = El(32, 63, 15, 3, '#000', 0, .25) + ''.join(rod(f'M{x} 50 L{x} 62', '#7a5433', 2.2) for x in (23, 41))
    out += P('M20 33 L44 33 L44 52 L20 52 Z', s.g('#b04434')) + ''.join(L(f'M{x} 34 L{x} 51', '#7d2a20', .7) for x in (26, 32, 38))
    out += L('M20 52 L44 52 M20 33 L20 52 M44 33 L44 52', '#f0e6d0', 1.4) + El(32, 43, 4.2, 4.8, '#22160d', .8) + El(32, 43, 5.3, 5.9, 'none', 0)
    out += L('M27 43 a5 5.6 0 0 1 10 0', '#f0e6d0', 1.1)
    out += P('M15 36 L32 16 L49 36 Q32 30 15 36 Z', s.g('#e3bd55')) + L('M32 19 L23 33 M32 19 L29 32 M32 19 L35 32 M32 19 L41 33', '#a8842c', .8)
    out += L('M32 16 L32 10', E, 1.2) + P('M29 10 Q30 6 33 8 L36 6 L35 11 Q32 13 29 10 Z', '#c3352f', .5)
    out += rod('M34 50 L52 66', '#b08a4e', 3) + L('M37 51 l-2 3 M41 55 l-2 3 M45 59 l-2 3 M49 63 l-2 3', E, .9)
    return out


def write(name, s, body, box=(0, 0, 128, 128), px=384):
    x, y, w, h = box
    pathlib.Path(f'kresby/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{px}" height="{round(px * h / w)}" viewBox="{x} {y} {w} {h}">'
        f'<defs>{"".join(s.defs.values())}</defs>{body}</svg>')


def apples(s, fruit):
    def one(x, y):
        out = tree(s, x, y)
        # sklizený strom je bez jablek
        return out if fruit else out.split('<ellipse cx="%.1f" cy="%.1f" rx="1.7"' % (x - 7, y - 1))[0]
    return mirror(one(31, 45) + one(31, 78) + basket(s, 52, 88) + one(53, 52))


def wheat(s, standing):
    half = ''
    for row, y in enumerate(range(40, 99, 9)):
        half += L(f'M{X0 + 4} {y} L59 {y}', '#6b4a22', 1.6, .7)
        for x in range(20, 59, 5):
            if x < 34 and y > 80:
                continue
            x2 = x + (row % 2) * 2
            half += wheat_plant(x2, y, 11) if standing else L(f'M{x2 - 1} {y} l-.5 -2.5 M{x2 + 1} {y} l.5 -3', '#d8b85a', .9)
    out = half + sheaf(s, 26, 88)
    return mirror(out if standing else out + sheaf(s, 40, 62))


# Osm rostlin ve dvou řadách: každá se sklízí zvlášť (stejná místa jako CORN v osada_kresba.gd).
CORN_X, CORN_Y = (36, 57, 78, 99), (58, 91)

def corn_stalk(s, x, y):
    """Obraná rostlina: zůstane suchý stvol bez klasu."""
    out = El(x, y, 4, 1.4, '#000', 0, .2) + rod(f'M{x} {y} L{x} {y-17}', '#a8933f', 1.3)
    for dy, d in ((-5, -1), (-9, 1), (-13, -1)):
        out += P(f'M{x} {y+dy} q{d*5} -1 {d*7} 7 q{-d*4} -5 {-d*7} -4 Z', s.g('#b7a052'), .5)
    return out

def corn(s, standing):
    out = ''
    for y in CORN_Y:
        out += P(f'M{X0 + 6} {y - 2} L{X1 - 6} {y - 2} L{X1 - 6} {y + 3} L{X0 + 6} {y + 3} Z', '#5a3a20', 0)
        for x in CORN_X:
            plant = corn_plant(s, x, y) if standing else corn_stalk(s, x, y)
            out += f'<g transform="translate({x} {y}) scale(1.22) translate({-x} {-y})">{plant}</g>'
    return out

def pigs(s):
    mud = El(92, 84, 16, 8, '#5a3f26', 0, .85) + El(96, 82, 8, 3.5, '#7a5a38', 0, .7)
    return mud + f'<g transform="translate(8 9)">{sty(s)}</g>' + trough(s, 74, 63)


def chickens(s):
    random.seed(5)
    seeds = ''.join(El(random.uniform(62, 90), random.uniform(56, 74), .8, .6, '#efd165', 0) for _ in range(30))
    return seeds + f'<g transform="translate(11 19) scale(.9)">{coop2(s)}</g>' + f'<g transform="translate(97 89) scale(.72)">{nest(s, 0, 0)}</g>'


SOIL = {'apples': '#5f8a3e', 'wheat': '#8a6434', 'corn': '#80592f', 'pigs': '#8a6a45', 'chickens': '#b39a68', 'cows': '#6f9148'}


def field(name, key, content, front=False):
    s = S()
    back, gate = fence_rail(s)
    body = ground(s, SOIL[key]) + back + content(s) + (gate if front else '')
    write(name, s, body)


field('field_apples', 'apples', lambda s: apples(s, True))
field('field_apples_done', 'apples', lambda s: apples(s, False))
field('field_wheat', 'wheat', lambda s: wheat(s, True))
field('field_wheat_done', 'wheat', lambda s: wheat(s, False))
field('field_corn', 'corn', lambda s: corn(s, True))
field('field_corn_done', 'corn', lambda s: corn(s, False))
field('field_pigs', 'pigs', pigs)
field('field_chickens', 'chickens', chickens)
field('field_cows', 'cows', cows)
for name, graze in (('cow', False), ('cow_graze', True)):
    s = S()
    write(name, s, cow(s, graze), box=(-27, -24, 58, 44), px=174)
# obrázek do nabídky staveb, náhledu a rozestavěného pole
field('farm', 'wheat', lambda s: wheat(s, True), front=True)
s = S()
write('field_front', s, fence_rail(s)[1])
s = S()
write('pig', s, pig(s, 0, 0), box=(-20, -18, 40, 32), px=120)
for name, color in (('white', '#f1e6d2'), ('brown', '#a8632e'), ('black', '#4a4038')):
    s = S()
    write('hen_' + name, s, hen(s, 0, 0, color), box=(-13, -16, 28, 26), px=84)
s = S()
write('chick', s, hen(s, 0, 0, '#f4d35e'), box=(-13, -16, 28, 26), px=84)
