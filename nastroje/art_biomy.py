# Krajiny osady: stromy, skály, stan, keře a zvířata z boku. Stejný styl jako nastroje/art.py.
import pathlib

exec(pathlib.Path('nastroje/art.py').read_text().split('# ---------- postava shora ----------')[0])


def shadow(cx, cy, rx, ry):
    return ell(cx, cy, rx, ry, '#000', 'opacity="0.28" stroke="none"')


def leaves(s, color, blobs):
    out = ''.join(ell(x, y, r + 1.1, r + 1.1, O, 'stroke="none"') for x, y, r in blobs)
    return out + ''.join(ell(x, y, r, r, s.grad(color), 'stroke="none"') for x, y, r in blobs)


# ---------- stromy ----------
def tree(name, make, sh=(34, 58, 17, 4.5)):
    s = Svg()
    body = make(s)
    save(name, s, shadow(*sh) + body, px=320, stroke=1.0)
    save(name + '_down', s, body, px=320, stroke=1.0)


tree('birch', lambda s: path('M29.5 59 L30.5 24 L34 24 L35.5 59 Z', s.grad('#e6e2d2'))
     + line('M30.5 50 h3 M31.5 42 h3 M30.8 33 h2.5', 1.4, '#3a3a34')
     + leaves(s, '#7fb03e', ((27, 24, 8.5), (38, 25, 8), (32.5, 17, 10), (30, 8, 7), (37, 12, 7))))
tree('palm', lambda s: rod('M32 58 Q31 40 37 20', '#96704a', 4.5) + line('M30.5 50 h4 M31 43 h4 M32 36 h4 M34 29 h4', 1.0, '#5e4326')
     + ''.join(path(d, s.grad('#4f9636')) for d in (
         'M37 20 Q24 8 6 22 Q18 18 24 22 Q28 24 37 22 Z', 'M37 20 Q22 18 16 36 Q24 28 30 28 Q34 25 37 22 Z',
         'M37 20 Q44 3 62 10 Q52 12 48 17 Q43 18 38 22 Z', 'M37 20 Q54 18 60 36 Q51 28 46 27 Q41 24 37 22 Z', 'M37 20 Q30 6 34 1 Q40 8 40 19 Z'))
     + ell(35, 23, 2.8, 2.8, s.grad('#8a5a28')) + ell(40, 23.5, 2.8, 2.8, s.grad('#8a5a28')))
tree('jungle', lambda s: path('M24 59 Q30 54 29 32 L36 32 Q35 54 42 59 Q36 56 33 59 Q29 56 24 59 Z', s.grad('#6e5438'))
     + leaves(s, '#24703a', ((14, 27, 11), (50, 27, 11), (32, 29, 12)))
     + leaves(s, '#2f8440', ((21, 17, 12), (44, 17, 12), (32, 10, 11), (32, 21, 12)))
     + line('M44 30 Q48 40 45 52', 1.2, '#4c8a32') + ell(46, 40, 2, 1.2, '#4c8a32', 'stroke="none"') + ell(44.5, 47, 2, 1.2, '#4c8a32', 'stroke="none"'), (34, 58, 24, 5))
tree('acacia', lambda s: rod('M32 58 Q32 42 22 30', '#7c5736', 3.6) + rod('M32 45 Q36 36 46 28', '#7c5736', 3.0)
     + leaves(s, '#6d8a34', ((10, 26, 7), (20, 22, 9), (33, 21, 10), (46, 21, 9), (55, 25, 7), (27, 28, 6), (42, 27, 6)))
     + line('M14 22 q6 -5 12 -3 M34 14 q6 -3 12 1', 1.2, '#9cb052'), (34, 58, 24, 4.5))
tree('baobab', lambda s: path('M20 59 Q26 50 24 30 Q28 26 32 30 Q36 26 40 30 Q38 50 44 59 Q32 55 20 59 Z', s.grad('#a37a60'))
     + rod('M26 30 L17 19 M32 30 L32 15 M38 30 L48 20', '#a37a60', 3.2)
     + leaves(s, '#718f38', ((15, 17, 7), (21, 14, 6), (32, 12, 8), (43, 15, 6), (50, 18, 7)))
     + line('M28 36 Q29 46 26 55 M37 36 Q36 46 39 55', 1.0, '#7a5844'), (34, 58, 22, 5))
tree('pine_snow', lambda s: path('M29 59 L30 40 L35 40 L36 59 Z', s.grad('#5c4330'))
     + ''.join(path(f'M32 {t} Q{32+w*0.45} {b-6} {32+w} {b} Q32 {b+5} {32-w} {b} Q{32-w*0.45} {b-6} 32 {t} Z', s.grad('#2f5a4a'))
               + path(f'M32 {t} Q{32+w*0.35} {t+6} {32+w*0.5} {t+9} Q32 {t+6} {32-w*0.5} {t+9} Q{32-w*0.35} {t+6} 32 {t} Z', '#eef4f8', 'stroke="none"')
               for t, b, w in ((20, 44, 15), (11, 33, 12.5), (3, 22, 9.5))), (34, 58, 14, 4))
tree('drytree', lambda s: rod('M32 58 L31 36 L22 22 M31 40 L42 24 L44 14 M26 28 L16 28 M39 29 L50 28 M31 36 L33 18', '#8c6a48', 3.0))


# ---------- ostatní věci ----------
def thing(name, make, px=192, stroke=1.3):
    s = Svg()
    save(name, s, make(s), px=px, stroke=stroke)


thing('cactus', lambda s: shadow(33, 57, 14, 4)
      + path('M27 57 L27 16 Q27 8 32 8 Q37 8 37 16 L37 57 Z', s.grad('#4f8a44'))
      + path('M27 38 L20 38 Q14 38 14 31 L14 24 Q17 20 20 24 L20 31 L27 31 Z', s.grad('#4f8a44'))
      + path('M37 32 L44 32 L44 21 Q47 17 50 21 L50 33 Q50 39 44 39 L37 39 Z', s.grad('#4f8a44'))
      + line('M30 14 v38 M34 14 v38', 0.7, '#35602e') + ell(32, 8.5, 2.6, 2, '#e05a8a'))
thing('redrock', lambda s: shadow(33, 53, 29, 6)
      + path('M5 50 L9 34 L17 31 L19 18 L27 15 L33 24 L39 12 L47 16 L50 29 L57 33 L60 50 Q32 57 5 50 Z', s.grad('#b06c48'))
      + line('M19 20 L22 46 M39 14 L42 34 L40 49 M50 31 L52 45', 1.0, '#80462e') + line('M26 18 L30 26 M11 37 L17 35', 1.0, '#dc9c72'), stroke=1.4)
thing('ore', lambda s: shadow(33, 52, 27, 6)
      + path('M6 50 L12 32 L26 22 L40 24 L54 36 L58 50 Q32 57 6 50 Z', s.grad('#7c7670'))
      + ''.join(path(f'M{x} {y-5} L{x+4.5} {y} L{x} {y+5} L{x-4.5} {y} Z', s.grad('#e89638')) for x, y in ((21, 39), (34, 31), (44, 42))), stroke=1.4)
thing('mountain', lambda s: shadow(33, 56, 31, 6)
      + path('M2 54 L18 24 L24 29 L32 8 L42 26 L47 20 L62 54 Q32 60 2 54 Z', s.grad('#8a877e'))
      + path('M32 8 L38 19 L34 18 L31 22 L28 18 L26 22 Z', '#f2f5f7') + path('M18 24 L22 30 L19 30 L17 33 L15 30 Z', '#f2f5f7')
      + line('M32 24 L28 52 M47 24 L44 40 L50 52 M18 34 L13 50', 1.0, '#64625c'), px=384, stroke=1.0)
thing('tent', lambda s: shadow(33, 57, 32, 5)
      + path('M3 56 L30 8 L61 56 Z', s.grad('#c59c66')) + path('M30 8 L38 56 L61 56 Z', s.grad('#a87f4e'))
      + path('M20 56 L30 28 L38 56 Z', '#3a2818') + path('M30 28 L24 56 L20 56 Z', s.grad('#d8b47e'))
      + rod('M27 3 L33 13 M34 3 L28 13', '#7a5433', 1.6) + line('M13 39 l6 3 M45 30 l5 -2 M47 44 l6 -1', 1.0, '#7a5a34')
      + rod('M3 56 L1 59 M61 56 L63 59', '#7a5433', 1.6), px=384, stroke=1.2)
for bush, spots in (('berry_half', ((27, 33), (31, 45), (47, 43), (23, 48))), ('berry_empty', ())):
    thing(bush, lambda s: shadow(32, 52, 25, 5) + leaves(s, '#4b8c3c', ((18, 43, 10), (32, 36, 13), (47, 42, 11), (32, 46, 10)))
          + ''.join(ell(x, y, 2.8, 2.8, s.grad('#c8323c')) for x, y in spots), stroke=1.0)
# Lebky po padlých.
def socket(x, y, rx=4.2, ry=4.6):
    return ell(x, y, rx, ry, '#2b1c12', 'stroke="none"')


thing('skull_man', lambda s: shadow(32, 55, 20, 4)
      + rod('M10 52 L30 46', '#e6dcc4', 3.0) + rod('M38 52 L56 45', '#e6dcc4', 3.0)
      + path('M16 32 Q16 14 32 14 Q48 14 48 32 Q48 40 42 43 L41 51 Q32 55 23 51 L22 43 Q16 40 16 32 Z', s.grad('#ece3cc'))
      + socket(25, 33) + socket(39, 33) + path('M32 38 L29.5 44 L34.5 44 Z', '#2b1c12', 'stroke="none"')
      + line('M26 48 v4 M30 49 v4 M34 49 v4 M38 48 v4', 1.0, '#7a6a50'), px=128, stroke=1.6)
thing('skull_beast', lambda s: shadow(32, 54, 26, 5)
      + ''.join(path(f'M{x} 52 Q{x+2} {y} {x+9} {y+3}', 'none', 'stroke="#e6dcc4" stroke-width="3"') for x, y in ((6, 38), (13, 36), (20, 37)))
      + path('M26 34 Q30 22 42 24 Q50 27 58 42 Q61 50 54 51 L42 48 Q28 47 26 34 Z', s.grad('#ece3cc'))
      + socket(38, 34, 4.4, 4) + ell(55, 46, 1.4, 1.2, '#2b1c12', 'stroke="none"')
      + line('M44 48 l1 4 M48 49 l1 4 M52 50 l1 3', 1.4, '#ece3cc'), px=192, stroke=1.3)
thing('skull_horns', lambda s: shadow(32, 55, 24, 5)
      + path('M22 24 Q6 24 4 8 Q12 18 26 17 Z', s.grad('#cdbb93')) + path('M42 24 Q58 24 60 8 Q52 18 38 17 Z', s.grad('#cdbb93'))
      + path('M20 24 Q22 15 32 15 Q42 15 44 24 L40 38 L37 52 Q32 55 27 52 L24 38 Z', s.grad('#ece3cc'))
      + socket(26, 28, 3.6, 4.2) + socket(38, 28, 3.6, 4.2) + socket(30, 49, 1.4, 2.2) + socket(34, 49, 1.4, 2.2)
      + line('M32 18 L32 34', 0.8, '#a8977a'), px=192, stroke=1.3)
thing('bio_blob', lambda s: ell(32, 32, 31, 31, '#ffffff', 'stroke="none"'), px=64)


# ---------- zvířata z boku, koukají doprava ----------
def legs(c, step, x1, x2, top, w):
    d = [(0, 0, 0, 0), (-4, 4, 4, -4), (4, -4, -4, 4)][step]
    return (rod(f'M{x1+4} {top} L{x1+4+d[1]} 54', shade(c, -0.3), w) + rod(f'M{x2+3} {top} L{x2+3+d[3]} 54', shade(c, -0.3), w)
            + rod(f'M{x1} {top} L{x1+d[0]} 55', c, w) + rod(f'M{x2} {top} L{x2+d[2]} 55', c, w))


def eye(x, y):
    return ell(x, y, 1.3, 1.3, O, 'stroke="none"')


def beast(name, c, step, rx=15, ry=10, cy=37, leg=3.6, neck=(0, 0), head=(7, 6), snout=4, extra='', back='', tail='M13 33 Q6 34 7 42', ears='point', marks=''):
    s = Svg()
    hx, hy = 47 + neck[0], cy - 9 - neck[1]
    body = shadow(31, 56, rx + 8, 4) + rod(tail, shade(c, -0.15), 2.2) + legs(c, step, 31 - rx + 4, 31 + rx - 7, cy + 4, leg)
    body += back + ell(31, cy, rx + 1, ry, s.grad(c)) + marks
    if neck != (0, 0):
        body += path(f'M{31+rx-7} {cy-6} L{hx-4} {hy-4} L{hx+5} {hy+3} L{31+rx} {cy+3} Z', s.grad(c))
    if ears == 'point':
        body += path(f'M{hx-5} {hy-4} L{hx-4} {hy-12} L{hx+1} {hy-5} Z', s.grad(c))
    elif ears == 'round':
        body += ell(hx - 3, hy - 6, 3, 3, s.grad(c))
    elif ears == 'long':
        body += path(f'M{hx-4} {hy-4} Q{hx-10} {hy-13} {hx-3} {hy-9} Z', s.grad(c))
    body += ell(hx, hy, head[0], head[1], s.grad(c))
    body += ell(hx + head[0] - 1, hy + 2, snout, snout * 0.7, s.grad(shade(c, 0.12))) + ell(hx + head[0] + snout - 2, hy + 1, 1.2, 1.2, O, 'stroke="none"')
    body += eye(hx + 1.5, hy - 1.5) + extra.format(x=hx, y=hy)
    save(f'an_{name}_{step}', s, body, px=256, stroke=1.3)


def bison(step):
    """Bizon: obří chlupatý hrb, hlava nízko, vousy a krátké zahnuté rohy."""
    s = Svg()
    body = shadow(31, 56, 25, 4) + rod('M12 35 Q6 38 8 45', '#4a3222', 2.0) + ell(8, 47, 2.6, 3.4, '#2e1e14')
    body += legs('#5c3e29', step, 16, 40, 43, 4.4)
    body += ell(22, 39, 12.5, 9.5, s.grad('#7a5436'))
    body += path('M20 37 Q22 15 36 13 Q49 13 53 27 L54 40 Q50 50 39 49 L36 46 L33 49 L30 45 L26 47 L25 42 Z', s.grad('#43291a'))
    body += line('M26 27 l3 4 M31 20 l2 5 M38 18 l1 5 M30 36 l3 4 M37 30 l2 5 M44 22 l0 5', 1.3, '#271710')
    body += path('M44 44 L46 57 L50 51 L53 58 L55 50 L59 53 L58 43 Z', s.grad('#2c1b11'))
    body += ell(52, 39, 9, 10, s.grad('#342115')) + ell(56, 45, 5.6, 4.4, s.grad('#8a6a55')) + ell(59, 44, 1.2, 1.4, O, 'stroke="none"')
    body += eye(55.5, 35.5) + line('M52 32.5 q3 -1.5 6 0.5', 1.0)
    body += path('M46 31 Q37 29 39 19 Q42 25 49 26 Z', s.grad('#e3d6b8')) + path('M56 30 Q64 27 61 18 Q59 25 53 26 Z', s.grad('#e3d6b8'))
    save(f'an_bizon_{step}', s, body, px=256, stroke=1.3)


def stripes(c, xs, y0, y1, w=2.6):
    return ''.join(line(f'M{x} {y0} q-3 {(y1-y0)/2} 0 {y1-y0}', w, c) for x in xs)


ANTLER = 'M{x} {y} m0 -5 q-4 -6 -2 -13 m1 7 l-6 -4 m9 10 q3 -8 9 -9 m-4 3 l1 -8'
for f in range(3):
    beast('jelen', '#b57b46', f, rx=13, ry=8, cy=36, leg=3, neck=(0, 8), head=(6, 5), extra=line(ANTLER, 1.8, '#7a5a34'), tail='M18 32 L13 30')
    beast('divocak', '#66503f', f, rx=16, ry=11, cy=40, head=(8, 8), snout=5, neck=(-3, -6), extra='<path d="M{x} {y} m8 6 q5 1 5 -5" fill="none" stroke="#efe6cc" stroke-width="2.2"/>',
          marks=line('M22 30 l-2 -4 M28 29 l-1 -5 M34 29 l0 -5 M39 31 l2 -4', 1.4, '#3c2e22'), tail='M15 36 Q10 34 12 30')
    beast('vlk', '#8a8a8e', f, rx=14, ry=8, cy=38, leg=3.2, neck=(1, -1), head=(7, 6), snout=5, tail='M17 35 Q8 36 5 46', marks=ell(34, 41, 8, 3.5, '#c4c4c6', 'stroke="none"'))
    beast('kun', '#a2683c', f, rx=16, ry=10, cy=36, leg=3.6, neck=(1, 11), head=(6, 5.5), snout=5, tail='M15 32 Q5 36 8 50',
          extra='<path d="M{x} {y} m-3 -6 q-9 3 -10 17" fill="none" stroke="#3b2414" stroke-width="3.6"/>')
    bison(f)
    beast('tygr', '#e88a2c', f, rx=17, ry=9, cy=39, leg=4.4, neck=(1, -2), head=(8, 7.5), ears='round', tail='M14 35 Q2 36 6 20',
          marks=stripes('#3a2414', (21, 28, 35, 41), 31, 46) + ell(32, 45, 10, 3, '#f4e4c4', 'stroke="none"'), extra='<path d="M{x} {y} m-2 -7 l1 5 M{x} {y} m-7 0 l5 1" fill="none" stroke="#3a2414" stroke-width="1.6"/>')
    mane = lambda x, y: ''.join(ell(x - 3 + dx, y + dy, 5, 5, '#8a5426', 'stroke="none"') for dx, dy in ((-6, 0), (-3, -6), (3, -8), (-4, 6), (2, 8), (-8, -5), (-8, 5)))
    beast('lev', '#d6a552', f, rx=16, ry=9, cy=39, leg=4.4, neck=(0, -1), head=(7.5, 7), ears='round', tail='M15 35 Q4 40 6 48',
          back=mane(48, 30), extra='')
    beast('zebra', '#eeeee6', f, rx=15, ry=10, cy=36, neck=(0, 9), head=(6, 5.5), snout=5, marks=stripes('#22201e', (21, 27, 33, 39), 28, 45), tail='M15 32 Q9 36 10 46',
          extra='<path d="M{x} {y} m-3 -6 q-7 3 -9 14" fill="none" stroke="#22201e" stroke-width="3"/>')
    beast('antilopa', '#cc9050', f, rx=12, ry=7.5, cy=37, leg=2.6, neck=(0, 9), head=(5.5, 5), snout=3.5, tail='M19 33 L15 37', ears='long',
          extra='<path d="M{x} {y} m-1 -4 q-2 -10 -8 -13 M{x} {y} m3 -4 q1 -10 -3 -15" fill="none" stroke="#3b2414" stroke-width="1.8"/>', marks=ell(31, 42, 9, 2.5, '#f2e6cc', 'stroke="none"'))
    beast('gazela', '#dcae70', f, rx=11, ry=7, cy=39, leg=2.4, neck=(0, 7), head=(5, 4.6), snout=3, tail='M20 36 L16 40', ears='long',
          extra='<path d="M{x} {y} m1 -4 q-2 -8 -6 -10 M{x} {y} m3 -4 q0 -8 -2 -11" fill="none" stroke="#3b2414" stroke-width="1.5"/>', marks=line('M22 40 h18', 2.4, '#7a4a26'))
    beast('slon', '#94949a', f, rx=19, ry=15, cy=33, leg=7.5, neck=(1, -2), head=(10, 11), snout=0.1, ears='none', tail='M12 30 Q6 34 8 44',
          extra='<path d="M{x} {y} m7 2 q9 6 5 19" fill="none" stroke="#2b1d12" stroke-width="8"/><path d="M{x} {y} m7 2 q9 6 5 19" fill="none" stroke="#94949a" stroke-width="5"/>'
                '<path d="M{x} {y} m6 7 q4 7 10 5" fill="none" stroke="#efe6cc" stroke-width="2.6"/><ellipse cx="{x}" cy="{y}" rx="1" ry="1" fill="none" stroke="none"/>',
          marks=ell(40, 26, 8, 11, '#86868c'))
    beast('velbloud', '#cda268', f, rx=15, ry=9, cy=36, leg=3.4, neck=(3, 12), head=(6, 5), snout=4, back=ell(24, 27, 7, 8, '#bd9058') + ell(37, 27, 7, 8, '#bd9058'), tail='M16 34 L12 44')
    beast('medved', '#6e482c', f, rx=17, ry=13, cy=37, leg=6.5, neck=(-1, -5), head=(9, 8.5), snout=4.5, ears='round', tail='M14 34 L11 35')
    beast('ledni_medved', '#eef0ea', f, rx=18, ry=13, cy=37, leg=6.5, neck=(1, -3), head=(8, 7.5), snout=5, ears='round', tail='M13 34 L10 35')
    beast('los', '#6e523c', f, rx=15, ry=10, cy=33, leg=3.8, neck=(0, 7), head=(7, 6), snout=6, tail='M16 29 L12 31',
          extra='<path d="M{x} {y} m-2 -6 q-12 -2 -12 -11 q4 4 6 0 q2 4 5 1 q1 4 5 4 Z M{x} {y} m3 -6 q4 -4 3 -10 q3 3 6 0 q0 6 -5 10 Z" fill="#c9a878" stroke="#2b1d12" stroke-width="1"/>')
    beast('sob', '#a8967e', f, rx=13, ry=8.5, cy=37, leg=3, neck=(0, 6), head=(6, 5.5), extra=line(ANTLER, 1.8, '#6a4a2e'), marks=ell(40, 38, 6, 6, '#e8e2d4', 'stroke="none"'), tail='M18 34 L13 33')
    beast('pizmon', '#4e3e32', f, rx=16, ry=12, cy=38, leg=4.2, neck=(-2, -6), head=(8, 8), ears='none', tail='M15 36 L13 44',
          extra='<path d="M{x} {y} m-2 -7 q-10 2 -8 11 q1 3 5 1" fill="none" stroke="#e0d6ba" stroke-width="2.6"/>', marks=line('M20 44 l-1 6 M26 47 l0 6 M34 47 l0 6 M41 44 l1 6', 2.2, '#3a2c22'))


def monkey(f):
    s = Svg()
    c, face = '#84563a', '#e4bc92'
    arm = [(0, 0), (3, -4), (-3, 3)][f]
    save(f'an_opice_{f}', s, shadow(31, 56, 16, 3.5) + rod('M22 40 Q8 42 10 28 Q12 20 18 24', c, 3)
         + rod(f'M27 46 L{22+arm[0]} 55 M37 46 L{42-arm[0]} 55', c, 4) + ell(31, 40, 10, 11, s.grad(c)) + ell(33, 43, 5, 6, face, 'stroke="none"')
         + rod(f'M36 36 L{46+arm[1]} {44+arm[1]}', c, 3.6) + ell(28, 22, 3.4, 3.4, s.grad(c)) + ell(46, 22, 3.4, 3.4, s.grad(c))
         + ell(37, 24, 10, 9.5, s.grad(c)) + ell(39, 26, 6.5, 6, face) + eye(37, 24) + eye(43, 24) + line('M38 29 q2 1.5 4 0', 1.0), px=256, stroke=1.3)


def croc(f):
    s = Svg()
    c = '#5a7e40'
    gape = [0, 5, 2][f]
    save(f'an_krokodyl_{f}', s, shadow(32, 50, 30, 4)
         + rod(f'M20 46 L{17+f} 52 M38 46 L{40-f} 52', shade(c, -0.25), 3.6)
         + path('M1 44 Q12 34 28 36 L44 38 L62 40 L62 43 L44 44 Q30 50 14 46 Q8 46 1 44 Z', s.grad(c))
         + path(f'M42 44 L61 {44+gape} L60 {47+gape} L40 48 Z', s.grad('#8a9a58'))
         + line('M48 44 l1 2 M52 44 l1 2 M56 43.5 l1 2', 1.2, '#f4f0e0') + line('M14 39 l2 -4 l2 3 l2 -4 l2 3 l2 -4 l3 4 l3 -4 l2 3', 1.2)
         + ell(44, 36.5, 3, 3, s.grad(c)) + eye(45, 36), px=256, stroke=1.3)


def snake(f):
    s = Svg()
    c = '#c89a3c'
    d = ['M6 50 Q14 40 22 48 Q30 56 38 48 Q44 42 46 32', 'M6 48 Q14 56 22 48 Q30 40 38 50 Q46 52 46 32', 'M8 50 Q16 44 24 50 Q32 56 40 48 Q44 42 46 32'][f]
    save(f'an_had_{f}', s, shadow(30, 53, 24, 3.5) + rod(d, c, 5) + f'<path d="{d}" fill="none" stroke="#6e4a18" stroke-width="5" stroke-dasharray="2 6"/>'
         + ell(49, 29, 7, 5, s.grad(c)) + eye(50, 27.5) + line('M55 30 l5 1 l3 -2 M60 31 l3 2', 1.0, '#c0302a'), px=256, stroke=1.3)


for f in range(3):
    monkey(f)
    croc(f)
    snake(f)
