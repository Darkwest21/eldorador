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
