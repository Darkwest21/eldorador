# Krajiny osady: stromy, skály, stan, keře a zvířata z boku. Stejný styl jako nastroje/art.py.
import pathlib

exec(pathlib.Path('nastroje/art.py').read_text().split('# ---------- postava shora ----------')[0])


def shadow(cx, cy, rx, ry):
    return ell(cx, cy, rx, ry, '#000', 'opacity="0.28" stroke="none"')


def leaves(s, color, blobs):
    out = ''.join(ell(x, y, r + 1.1, r + 1.1, O, 'stroke="none"') for x, y, r in blobs)
    return out + ''.join(ell(x, y, r, r, s.grad(color), 'stroke="none"') for x, y, r in blobs)


# ---------- ostatní věci ----------
def thing(name, make, px=192, stroke=1.3):
    s = Svg()
    save(name, s, make(s), px=px, stroke=stroke)


thing('tent', lambda s: shadow(33, 57, 32, 5)
      + path('M3 56 L30 8 L61 56 Z', s.grad('#c59c66')) + path('M30 8 L38 56 L61 56 Z', s.grad('#a87f4e'))
      + path('M20 56 L30 28 L38 56 Z', '#3a2818') + path('M30 28 L24 56 L20 56 Z', s.grad('#d8b47e'))
      + rod('M27 3 L33 13 M34 3 L28 13', '#7a5433', 1.6) + line('M13 39 l6 3 M45 30 l5 -2 M47 44 l6 -1', 1.0, '#7a5a34')
      + rod('M3 56 L1 59 M61 56 L63 59', '#7a5433', 1.6), px=384, stroke=1.2)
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
