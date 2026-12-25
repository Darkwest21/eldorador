# Řezbář, kamenolom, kámen a nářadí, a stavění po krocích. Stejný styl jako nastroje/art.py.
import pathlib

exec(pathlib.Path('nastroje/art.py').read_text().split('# ---------- postava shora ----------')[0])

NEW, DIRT = '#d9ae6e', '#9a7648'


def shadow(cx=33, cy=57, rx=31, ry=4.5):
    return ell(cx, cy, rx, ry, '#000', 'opacity="0.25" stroke="none"')


def pic(name, make, px=384, stroke=1.2):
    s = Svg()
    save(name, s, make(s), px=px, stroke=stroke)


def beam(d, w=2.6, c=NEW):
    return rod(d, c, w * 0.85)


def rect(x, y, w, h, fill, extra=''):
    return path(f'M{x} {y} h{w} v{h} h{-w} Z', fill, extra)


def rock(s, x, y, r, c=STONE):
    return path(f'M{x-r} {y+r*.55} L{x-r*.8} {y-r*.35} L{x-r*.15} {y-r*.75} L{x+r*.65} {y-r*.5} L{x+r} {y+r*.45} Q{x} {y+r*.9} {x-r} {y+r*.55} Z', s.grad(c))


def block(s, x, y, w=8, h=5.5):
    return rect(x, y, w, h, s.grad('#c3c3ba')) + line(f'M{x+1.2} {y+1.4} h{w-3}', 0.7, '#e8e8e0')


# ---------- kamenolom a řezbářská dílna ----------
pic('quarry', lambda s: shadow()
    + path('M4 46 L9 22 L20 14 L29 24 L33 46 Z', s.grad('#8b8d88')) + line('M9 22 L19 27 L29 24 M12 36 L24 34', 0.9, '#d4d4cc')
    + rect(27, 33, 31, 23, s.grad('#a7a7a0')) + line('M27 40 h31 M27 48 h31 M36 33 v7 M49 33 v7 M42 40 v8 M33 48 v8 M50 48 v8', 0.8, '#6f6f68')
    + path('M22 34 L42 17 L62 34 L57 35.5 L42 23 L27 35.5 Z', '#4a3a2c') + path('M27 35 L42 22.5 L57 35 Z', s.grad('#8a6a44'))
    + path('M36 56 L36 45 Q42 39 48 45 L48 56 Z', '#3a281a')
    + block(s, 3, 51) + block(s, 11.5, 52) + block(s, 7, 46) + rod('M57 55 L63 41', WOOD, 1.8) + path('M59 39 Q65 37 68 43 L63 41 Z', '#77776f'))
pic('carver', lambda s: shadow()
    + rect(8, 31, 36, 25, s.grad('#a8753f')) + ''.join(line(f'M{x} 31 v25', 0.8, '#6e4a2a') for x in (15, 22, 29, 36))
    + path('M2 34 L26 10 L52 34 L46 35 L26 17 L8 35 Z', '#4f3a22') + path('M8 34 L26 16.5 L46 34 Z', s.grad('#c2a35e'))
    + line('M17 26 h18 M13 30 h26 M22 22 h9', 0.9, '#8a6a34')
    + path('M13 56 L13 43 Q19 38 25 43 L25 56 Z', '#3a281a') + rect(31, 40, 9, 8, '#3a281a')
    # ponk s polotovary pod stříškou
    + rod('M46 56 L46 36 M61 56 L61 36', DARK, 1.8) + path('M42 37 L53 31 L64 37 Z', s.grad('#c2a35e'))
    + rect(45, 47, 18, 3.5, s.grad(NEW)) + rod('M47.5 50.5 L46.5 57 M60.5 50.5 L61.5 57', DARK, 1.8)
    + rod('M48 46.5 L57 43', WOOD, 1.4) + path('M56 40.5 L61 40 L60 45 L56.5 44 Z', '#9b9c94')
    + ell(31, 55, 4.2, 2.6, s.grad('#c99a5c')) + ell(37, 56.5, 4.2, 2.6, s.grad('#c99a5c')))

# ---------- důl a kůže ----------
pic('mine', lambda s: shadow()
    + path('M2 56 L6 34 L16 18 L30 9 L47 13 L58 28 L62 56 Z', s.grad('#8b8d88'))
    + line('M16 18 L24 26 L30 9 M47 13 L44 24 L58 28 M6 34 L14 38', 0.9, '#d4d4cc')
    + path('M19 56 L19 34 Q32 24 45 34 L45 56 Z', '#1a120c')
    + beam('M20 57 L21 33', 3.6, '#8a6236') + beam('M44 57 L43 33', 3.6, '#8a6236') + beam('M16 33 L48 33', 4.0, '#a8753f')
    + rod('M27 45 L22 63', '#6f6f68', 0.9) + rod('M37 45 L42 63', '#6f6f68', 0.9) + line('M25 52 h14 M23.5 58 h17', 1.4, '#6e4a2a')
    + path('M45 47 L61 47 L58 57 L48 57 Z', s.grad('#8a6236')) + rock(s, 50, 46, 4) + rock(s, 56, 45.5, 4.5, '#95958e')
    + ell(50, 58.5, 2.4, 2.4, '#2b2b28') + ell(57, 58.5, 2.4, 2.4, '#2b2b28')
    + block(s, 1, 53) + block(s, 9, 55))
pic('ico_hide', lambda s: path('M14 14 L24 18 L32 12 L40 18 L50 14 L47 26 L56 32 L46 38 L50 52 L39 47 L32 54 L25 47 L14 52 L18 38 L8 32 L17 26 Z', s.grad('#b9794a'))
    + line('M32 20 L32 44 M24 28 Q28 32 24 38 M40 28 Q36 32 40 38', 1.4, '#7a4a28'), px=96, stroke=2.4)

# ---------- kámen a větev na zemi ----------
pic('pebbles', lambda s: shadow(32, 46, 22, 6) + rock(s, 22, 40, 11) + rock(s, 43, 41, 9, '#95958e') + rock(s, 33, 45, 8, '#b5b5ac'), px=192, stroke=1.6)
pic('stick', lambda s: shadow(32, 46, 24, 5) + rod('M7 48 Q26 40 56 33', '#8a5a2b', 3.6) + rod('M24 42.5 L22 31', '#8a5a2b', 2.2)
    + rod('M39 37.5 L50 46', '#8a5a2b', 2.2) + ell(21, 28, 4, 2.8, '#5a9a3f', 'stroke-width="1"'), px=192, stroke=1.6)
pic('stoneraw', lambda s: rock(s, 32, 36, 24), px=128, stroke=2.0)
pic('stoneblock', lambda s: path('M8 24 L44 20 L58 28 L22 33 Z', '#d6d6ce') + path('M8 24 L22 33 L22 50 L8 40 Z', '#8b8d88')
    + path('M22 33 L58 28 L58 44 L22 50 Z', s.grad('#b5b5ac')), px=128, stroke=2.0)
pic('scarecrow', lambda s: ell(32, 60, 12, 3, '#000', 'opacity="0.25" stroke="none"') + rod('M32 60 V22 M16 31 H48', DARK, 2.6)
    + path('M23 29 H41 L39 46 H25 Z', s.grad('#8c3f34')) + ell(32, 20, 7, 7, s.grad('#d9b978'))
    + path('M20 16 H44 L37 13 L35 7 H29 L27 13 Z', '#8a6434') + line('M16 31 l-4 5 M48 31 l4 5 M27 46 l-2 4 M37 46 l2 4', 2.0, '#e0c060')
    + ell(29.5, 19, 1, 1, O, 'stroke="none"') + ell(34.5, 19, 1, 1, O, 'stroke="none"'), px=192, stroke=1.4)

# ---------- ikonky ----------
ico = lambda name, make: pic('ico_' + name, make, px=96, stroke=2.4)
ico('stone', lambda s: rock(s, 20, 42, 17) + rock(s, 45, 43, 15, '#95958e') + rock(s, 32, 24, 15, '#b5b5ac'))
# Pazourek: pěstní klín bez násady, kapka s odštípanými ploškami.
# Pazourek s koženou rukojetí a kamenný mlat s vybroušenou drážkou (vybrané návrhy C a E).
ico('flint', lambda s: path('M33 3 Q47 16 46 32 L42 40 L23 40 L19 30 Q21 14 33 3 Z', s.grad('#7f7a72'))
    + path('M33 3 L31 22 L21 30 Q22 14 33 3 Z', '#bcb8b0', 'stroke="none"') + path('M31 22 L43 30 L42 40 L31 40 Z', '#5f5a53', 'stroke="none"')
    + line('M33 3 L31 22 L21 30 M31 22 L43 30 M31 22 L31 40', 1.2, '#d8d3c9')
    + path('M21 38 L44 38 Q47 50 41 60 Q33 64 24 59 Q18 50 21 38 Z', s.grad('#9a5a2e'))
    + line('M21 43 l22 4 M21 48 l22 4 M22 53 l20 4', 2.8, '#e3c38c'))
ico('mallet', lambda s: rod('M14 60 L38 28', '#a9743f', 6.0)
    + path('M22 14 Q29 3 42 7 L57 17 Q64 28 53 35 Q42 42 31 31 Q18 22 22 14 Z', s.grad('#a3a29a'))
    + path('M27 13 Q33 8 41 10', 'none', 'stroke="#dcdcd4" stroke-width="2"')
    + line('M47 8 Q36 20 39 36', 8.0, O) + line('M47 8 Q36 20 39 36', 5.0, '#a9602f') + line('M46 9.5 Q37.5 20 40 34', 1.4, '#e3c38c'))
# Sekyrka od řezbáře: broušený klín, hladká násada a kožená rukojeť.
ico('axe', lambda s: rod('M13 59 Q24 46 43 17', '#b07c44', 5.2) + line('M16 56 l5 3 M19 52 l5 3 M22 48 l5 3', 2.4, '#6b4128')
    + path('M31 13 Q40 7 50 13 L63 25 Q61 39 48 46 Q45 36 38 29 L30 22 Q28 16 31 13 Z', s.grad('#9aa3a6'))
    + path('M63 25 Q61 39 48 46 Q50 41 55 35 Q59 30 63 25 Z', '#e3e9ea', 'stroke="none"')
    + line('M34 15 Q43 13 52 21', 1.4, '#d8dee0') + line('M32 24 L45 14 M36 29 L49 19 M33 16 L45 28', 2.4, '#c99a5c'))
# Průzkum: lupa.
ico('explore', lambda s: rod('M40 40 L57 57', '#8a5a2b', 7) + ell(27, 27, 20, 20, '#8a6434') + ell(27, 27, 14.5, 14.5, s.grad('#a9d6e8'))
    + path('M17 24 Q19 16 28 15', 'none', 'stroke="#ffffff" stroke-width="3.4" stroke-linecap="round"'))
# Poslat: tečkovaná cesta, která končí špendlíkem na mapě.
ico('send', lambda s: ell(9, 56, 4.6, 3.4, NEW) + ell(19, 47, 4.6, 3.4, NEW) + ell(32, 49, 4.6, 3.4, NEW) + ell(43, 55, 5.5, 3, '#000', 'opacity="0.3" stroke="none"')
    + path('M43 55 Q26 33 26 22 Q27 5 43 4 Q59 5 60 22 Q60 33 43 55 Z', s.grad('#d8452f')) + ell(43, 22, 7, 7, '#fff3dc'))
# Výběr víc lidí: dvě postavy v čárkovaném kruhu.
ico('lasso', lambda s: ell(32, 32, 28, 26, 'none', 'stroke="#ffd83d" stroke-width="4.5" stroke-dasharray="9 7"')
    + ell(23, 25, 7, 7, '#e8b98a') + path('M12 48 Q12 33 23 33 Q34 33 34 48 Z', s.grad('#6f8f4a'))
    + ell(42, 28, 6.5, 6.5, '#e8b98a') + path('M32 50 Q32 36 42 36 Q53 36 53 50 Z', s.grad('#b5763f')))
# Sběr ze země: ranec, ze kterého kouká větev a kameny.
ico('collect', lambda s: rod('M38 30 L58 6', '#8a5a2b', 3.6) + rod('M48 18 L60 18', '#8a5a2b', 2.4) + ell(61, 17, 3.4, 2.4, '#5a9a3f', 'stroke-width="1"')
    + rock(s, 22, 22, 10) + rock(s, 36, 23, 9, '#95958e')
    + path('M14 30 Q32 22 50 30 Q62 44 54 56 Q32 64 10 56 Q2 44 14 30 Z', s.grad('#a8753f'))
    + line('M14 31 Q32 40 50 31', 3, '#e0c060') + line('M20 46 l5 5 M42 48 l6 -5', 1.6, '#6e4a2a'))
ico('hoe', lambda s: rod('M12 57 L44 14', '#8a5a2b', 5) + path('M38 9 L48 9 L60 26 L50 34 L44 20 Z', s.grad('#9b9c94')) + line('M37 17 l10 7', 2.4, NEW))
ico('knife', lambda s: rod('M10 55 L25 40', '#6b4a2f', 7) + path('M21 37 L48 8 Q58 6 57 17 L30 44 Z', s.grad('#c4c6c0')) + line('M27 38 L51 13', 1.4, '#f2f2ea') + line('M19 40 l10 10', 3, NEW))
ico('bow', lambda s: path('M16 8 Q62 14 56 56', 'none', f'stroke="{O}" stroke-width="10"') + path('M16 8 Q62 14 56 56', 'none', 'stroke="#a8753f" stroke-width="5.5"')
    + line('M16 8 L56 56', 1.8, '#f2ead6') + rod('M14 50 L48 16', '#d9ae6e', 2.4) + path('M44 12 L55 9 L52 20 Z', '#9b9c94') + path('M10 46 L18 46 L18 54 L8 56 Z', '#f2ead6'))


# Vylepšení z prasečí kůže: prak s koženou miskou a luk omotaný kůží.
ico('sling_plus', lambda s: path('M10 8 Q14 34 28 42 M54 8 Q52 34 38 44', 'none', f'stroke="{O}" stroke-width="7"')
    + path('M10 8 Q14 34 28 42 M54 8 Q52 34 38 44', 'none', 'stroke="#b9794a" stroke-width="3.4"')
    + path('M20 40 Q32 32 46 42 Q44 58 32 59 Q20 57 20 40 Z', s.grad('#a0633a')) + line('M25 45 Q32 41 41 46 M26 52 l3 2 M37 53 l3 -2', 1.6, '#f0cfa0')
    + path('M27 45 Q33 40 39 45 Q40 52 33 53 Q26 52 27 45 Z', s.grad('#9b9c94')))
ico('bow_plus', lambda s: path('M16 8 Q62 14 56 56', 'none', f'stroke="{O}" stroke-width="11"') + path('M16 8 Q62 14 56 56', 'none', 'stroke="#6e4326" stroke-width="6.5"')
    + line('M16 8 L56 56', 1.8, '#f2ead6') + line('M36 14 l-5 9 M43 18 l-6 8 M49 25 l-9 7 M52 33 l-9 4', 4.2, '#c9885a')
    + path('M8 40 L18 38 L20 48 L24 56 L12 54 Z', s.grad('#b9794a')))

# ---------- stavba domů po krocích ----------
# Kraje zdí, horní hrana zdí, vrchol střechy a barva zdi (musí sedět na hotovou budovu).
KINDS = {'sawmill': (9, 44, 35, 12, '#8a5f38'), 'house': (9, 55, 33, 8, '#b98d55'), 'lodge': (9, 49, 34, 9, '#8a5f38'),
         'townhall': (10, 54, 33, 5, '#b98d55'), 'library': (9, 55, 34, 3, '#a8753f'), 'quarry': (27, 58, 33, 18, '#a7a7a0'), 'carver': (8, 46, 32, 11, '#a8753f')}


def ground(s, a, b):
    return path(f'M{a-5} 52 L{b+5} 52 L{b+7} 61 L{a-7} 61 Z', s.grad(DIRT), 'stroke="none"')


def stones(s, a, b, y=51, h=6):
    out, x, i = '', a - 1, 0
    while x < b + 0.5:
        w = min((7, 6, 8, 5)[i % 4], b + 1 - x)
        out += rect(x, y, w, h, s.grad(('#a7a7a0', '#95958e', '#b5b5ac')[i % 3]), 'stroke-width="0.8"')
        x += w
        i += 1
    return out


def planks(x, y, n=4):
    return ''.join(beam(f'M{x} {y - i*2.4} h13', 1.7) for i in range(n))


def logs(x, y, n=3):
    return ''.join(beam(f'M{x} {y - i*3.6} h13', 3.0, WOOD) + ell(x + 13, y - i*3.6, 1.6, 1.6, '#f0d9ac', 'stroke-width="0.6"') for i in range(n))


def step1(s, a, b, *_):
    mid = (a + b) / 2
    out = ground(s, a, b)
    # Hromada hlíny leží za provázkem, lopata je v ní zapíchnutá.
    px = b - 9
    out += path(f'M{px-10} 43 Q{px-6} 32 {px} 33 Q{px+8} 34 {px+11} 43 Z', s.grad('#7a5534'), 'stroke-width="0.9"')
    # Lopata je drobná a s tenkým obrysem, ať sedí k lidem.
    out += line(f'M{px+0.6} 35 L{px+3} 28.6', 1.5, O) + line(f'M{px+0.6} 35 L{px+3} 28.6', 0.7, WOOD) + line(f'M{px+2} 28.2 L{px+4.2} 29.1', 1.3, O) + path(f'M{px-0.9} 34.2 L{px+1.7} 35 L{px+1.2} 36.2 L{px-1.3} 35.5 Z', '#8d9094', 'stroke-width="0.35"')
    # Výkop pro základy.
    out += rect(a + 1, 49, b - a - 2, 8, '#4a3422', 'stroke-width="0.8"') + rect(a + 6, 51.5, b - a - 12, 3, s.grad(DIRT), 'stroke-width="0.6"')
    for x, y in ((a - 2, 47), (b + 2, 47), (a - 2, 60), (b + 2, 60)):
        out += rod(f'M{x} {y} v-6', WOOD, 1.8)
    return out + line(f'M{a-2} 43 H{b+2} V56 H{a-2} Z', 0.7, '#f2ead0')


def step2(s, a, b, *_):
    out = ground(s, a, b) + rect(a, 46, b - a, 6, s.grad('#8a6a44'), 'stroke-width="0.8"') + stones(s, a, b)
    for i, (x, y) in enumerate(((3, 37), (8.5, 40), (13.5, 37), (8, 33.5))):
        out += rock(s, a + x, y, 3.8, ('#a7a7a0', '#95958e')[i % 2])
    return out + logs(b - 18, 43)


def frame(s, a, b, top):
    out = stones(s, a, b)
    third = (b - a) / 4
    for x in (a + 1, a + third, a + third * 2, a + third * 3, b - 1):
        out += beam(f'M{x} 51 V{top}', 2.6)
    return (out + beam(f'M{a} {top} H{b}', 3) + beam(f'M{a} 50 H{b}', 2.4) + beam(f'M{a+1} 50 L{a+third} {top+1}', 1.8)
            + beam(f'M{b-1} 50 L{b-third} {top+1}', 1.8))


def step3(s, a, b, top, *_):
    x = a - 7
    ladder = rod(f'M{x} 59 L{x+9} {top+2}', WOOD, 1.2) + rod(f'M{x+5} 60 L{x+14} {top+3}', WOOD, 1.2)
    ladder += ''.join(line(f'M{x+1.8*i+1} {55-i*4.6} l5 1', 1.2, DARK) for i in range(int((55 - top) / 4.6)))
    return ground(s, a, b) + frame(s, a, b, top) + ladder


def walls(s, a, b, top, color):
    out = stones(s, a, b) + rect(a, top, b - a, 51 - top, s.grad(color), 'stroke-width="0.9"')
    out += ''.join(line(f'M{a} {y} H{b}', 0.8, shade(color, -0.4)) for y in range(int(top) + 5, 50, 5))
    door = min(max((a + b) / 2, a + 9), b - 9)
    out += path(f'M{door-6} 51 V{top+8} Q{door} {top+3} {door+6} {top+8} V51 Z', '#2e2017', 'stroke-width="0.9"')
    for x in (a + 4, b - 12):
        if abs(x + 4 - door) > 9:
            out += rect(x, top + 6, 8, 7, '#2e2017', 'stroke-width="0.9"')
    return out + rod(f'M{a} {top} V51 M{b} {top} V51', DARK, 1.6) + rod(f'M{a-1} {top} H{b+1}', DARK, 2)


def step4(s, a, b, top, peak, color):
    return ground(s, a, b) + walls(s, a, b, top, color) + planks(a - 9, 59) + planks(b - 5, 61, 3)


def step5(s, a, b, top, peak, color):
    mid = (a + b) / 2
    half = (b - a) / 2 + 5
    out = ground(s, a, b) + walls(s, a, b, top, color)
    out += beam(f'M{mid} {peak} V{top}', 2) + beam(f'M{mid} {peak} L{mid-half} {top+1} M{mid} {peak} L{mid+half} {top+1}', 2.4)
    for k in (-0.66, -0.33, 0.33, 0.66):
        out += beam(f'M{mid+k*half} {peak+abs(k)*(top-peak):.1f} V{top}', 1.6)
    return out + beam(f'M{mid-half*.5} {(peak+top)/2} H{mid+half*.5}', 1.8) + planks(a - 9, 60, 2)


# ---------- knihovna (srub s velkou knihou ve štítu) ----------
def open_book(s, cx, cy, w, h, cover='#8f2d22'):
    a, b = w / 2, h / 2
    d = path(f'M{cx-a-2} {cy-b*.55} L{cx-a-2} {cy+b+1.5} Q{cx-a*.5} {cy+b*.55} {cx} {cy+b+2.5} Q{cx+a*.5} {cy+b*.55} {cx+a+2} {cy+b+1.5} L{cx+a+2} {cy-b*.55} Z', s.grad(cover))
    for k in (-1, 1):
        d += path(f'M{cx} {cy-b*.6} C{cx+k*a*.3} {cy-b*1.15} {cx+k*a*.72} {cy-b*1.15} {cx+k*a} {cy-b*.78} L{cx+k*a} {cy+b*.8} C{cx+k*a*.72} {cy+b*.45} {cx+k*a*.3} {cy+b*.45} {cx} {cy+b} Z', s.grad('#f6efd8'))
        for i in range(4):
            y = cy - b * .45 + i * b * .32
            d += line(f'M{cx+k*a*.18} {y} Q{cx+k*a*.5} {y-b*.22} {cx+k*a*.84} {y-b*.05}', 0.6, '#8a7352')
    return d + line(f'M{cx} {cy-b*.6} L{cx} {cy+b}', 0.9)


def library(s):
    b = rect(9, 33, 46, 25, s.grad('#a8753f')) + ''.join(line(f'M9 {y} h46', 0.8, '#6e4a2a') for y in (39.5, 46, 52.5))
    b += path('M1 33 L32 3 L63 33 L56 34 L32 12 L8 34 Z', s.grad('#2f4a3a')) + path('M8 34 L32 12 L56 34 Z', s.grad('#5b8264'))
    b += path('M26 58 L26 46 Q32 39 38 46 L38 58 Z', '#3a281a') + ell(35.5, 50, 0.9, 0.9, '#e8c25a')
    for x in (13.5, 43.5):
        b += rect(x, 41, 7, 8, '#f6d779') + line(f'M{x+3.5} 41 v8 M{x} 45 h7', 0.6)
    b += open_book(s, 32, 25.5, 24, 12)
    for i, c in enumerate(('#7a4f8c', '#b5452f', '#3d6f9a')):
        x, y = 4 + (i % 2) * 1.4 - 0.7, 55 - i * 3.6
        b += rect(x, y, 10, 3.6, s.grad(c)) + rect(x + 7.4, y + 0.7, 2.2, 2.2, '#f4ecd2', 'stroke="none"')
    for dx, tilt, high in ((2.2, -14, 8.5), (8.8, 14, 8.5), (5.5, 0, 11)):
        b += f'<g transform="translate({50+dx} 51) rotate({tilt})">' + rect(-2, -high, 4, high, s.grad('#f4ecd2'), 'stroke-width="0.8"')
        b += rect(-2, -high * 0.62, 4, 1.7, '#b5452f', 'stroke-width="0.4"') + ell(0, -high, 2, 1.1, '#d9c89a', 'stroke-width="0.8"') + '</g>'
    return b + path('M50 50 L61 50 L59 59 L52 59 Z', s.grad('#c2a35e'))


pic('library', lambda s: shadow() + '<g transform="translate(32 58) scale(0.9) translate(-32 -58)">' + library(s) + '</g>')

# ---------- výzkumy (ikonky) ----------
def comet(s):
    tail = 'M0 -7 C9 -7 11 3 8 11 C12 13 10 19 7 21 C9 27 3 31 4 40 C-1 33 0 27 -3 29 C-2 35 -6 38 -8 45 C-11 34 -6 29 -9 23 C-13 21 -12 15 -10 13 C-12 2 -9 -7 0 -7 Z'
    b = ''
    for k, fill in ((1.0, '#d52f0d'), (0.72, '#ff7d14'), (0.45, '#ffc21e'), (0.24, '#fff3a0')):
        extra = 'stroke="#6e1508" stroke-width="0.8"' if k == 1.0 else 'stroke="none"'
        b += f'<g transform="translate(46 19) rotate(45) scale({k} {0.45 + 0.55 * k})">' + path(tail, fill, extra) + '</g>'
    b += rod('M12 53 L49 16', '#b98448', 2.4) + path('M12 53 L6 52 L13 44 L18 47 Z', s.grad('#c9432c')) + path('M12 53 L13 59 L21 52 L18 47 Z', s.grad('#e9e2cf'))
    return b + path('M60 4 L53 5.5 L49 12 L52 15 L58.5 11 Z', s.grad('#c4c9ce'))


def spikes(s):
    b = ell(32, 55, 27, 5, '#6e5236')
    for x, top in ((17, 20), (32, 9), (47, 18)):
        b += path(f'M{x-6} 55 L{x-2} {top} L{x+7} 55 Z', s.grad('#a8753f'))
        b += path(f'M{x-3.6} {top+13} L{x-2} {top} L{x+2.4} {top+14} q-1 3 -2 0 q-1 5 -2.4 0 Z', '#b23ad6') + ell(x - 1, top + 21, 1.6, 2.6, '#b23ad6')
    return b


def sharp(s):
    b = path('M14 46 L46 10 L56 7 L53 17 L20 52 Z', s.grad('#cfd6de')) + line('M19 47 L51 12', 1, '#f8fbff')
    b += rod('M10 41 L25 55', '#b07a32', 3.5) + rod('M16 49 L8 57', '#5a3a24', 4)
    for x, y, r in ((52, 34, 7), (30, 14, 5)):
        b += path(f'M{x} {y-r} L{x+r*.28} {y-r*.28} L{x+r} {y} L{x+r*.28} {y+r*.28} L{x} {y+r} L{x-r*.28} {y+r*.28} L{x-r} {y} L{x-r*.28} {y-r*.28} Z', '#fff2a8', 'stroke-width="0.8"')
    return b


ico('fire', comet)
ico('poison', spikes)
ico('sharp', sharp)

# ---------- vzácné suroviny na mapě ----------
pic('tar', lambda s: ell(32, 46, 29, 14, s.grad('#6f6253')) + ell(32, 45, 23, 10.5, '#17110d') + ell(25, 42, 7, 2.2, '#8b83a0', 'stroke="none" opacity="0.7"')
    + ''.join(ell(x, y, r, r * 0.85, '#2a211b') + ell(x - r * 0.3, y - r * 0.35, r * 0.3, r * 0.25, '#b9b0c8', 'stroke="none"') for x, y, r in ((38, 45, 3.4), (26, 49, 2.3), (45, 41, 1.8)))
    + rod('M50 41 L58 24', '#8a5a2b', 2) + path('M47 44 q3 -5 6 -2 l-2 4 Z', '#17110d'), px=192)


def poison(s):
    import random
    rnd = random.Random(4)
    b = shadow(32, 56, 24, 4)
    for i in range(30):
        x, y = 32 + rnd.uniform(-20, 20), 38 + rnd.uniform(-13, 14)
        a, c = rnd.uniform(0, 360), rnd.choice(['#3f4a3a', '#55385a', '#34423a'])
        b += f'<g transform="rotate({a:.0f} {x:.1f} {y:.1f})">' + path(f'M{x-9:.1f} {y:.1f} Q{x:.1f} {y-5:.1f} {x+9:.1f} {y:.1f} Q{x:.1f} {y+5:.1f} {x-9:.1f} {y:.1f} Z', s.grad(c)) + '</g>'
    for x, y in ((20, 36), (27, 46), (37, 31), (44, 43), (33, 39), (49, 34), (16, 47), (40, 51)):
        b += ell(x, y, 3.6, 3.6, s.grad('#b23ad6')) + ell(x - 1.1, y - 1.2, 1, 1, '#f4d6ff', 'stroke="none"')
    return b


pic('poison', poison, px=192, stroke=1.0)
pic('sandstone', lambda s: shadow(32, 55, 28, 4.5) + path('M6 54 L10 34 L20 26 L40 23 L54 32 L59 54 Z', s.grad('#e0b56a'))
    + line('M9 41 Q30 36 56 40 M8 48 Q32 44 58 48 M16 31 Q30 28 48 30', 1.2, '#a8763a') + path('M36 53 L40 44 L56 42 L60 47 L45 57 Z', s.grad('#cda15a')), px=192)

for kind, spec in KINDS.items():
    for n, make in enumerate((step1, step2, step3, step4, step5), 1):
        pic(f'st_{kind}_{n}', lambda s: shadow() + make(s, *spec))

# ---------- stavba farmy po krocích (mřížka 128 jako pole) ----------
pole = pathlib.Path('nastroje/art_pole.py').read_text()
pole = pole[:pole.index('def field(')]
env = {}
exec(pole, env)
P_S, P_ground, P_fence, P_wheat, P_trough = env['S'], env['ground'], env['fence_rail'], env['wheat_plant'], env['trough']
X0, Y0, X1, Y1 = 14, 26, 114, 100


def farm(name, make, color='#80592f'):
    s = P_S()
    body = P_ground(s, color) + make(s)
    pathlib.Path(f'kresby/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="384" height="384" viewBox="0 0 128 128">'
        f'<defs>{"".join(s.defs.values())}</defs><g stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>')


def thick(d, c, w):
    return (f'<path d="{d}" fill="none" stroke="{O}" stroke-width="{w+1.6}"/><path d="{d}" fill="none" stroke="{c}" stroke-width="{w}"/>')


def thin(d, c, w):
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}"/>'


def shape(d, fill, w=1.0):
    return f'<path d="{d}" fill="{fill}" stroke="{O}" stroke-width="{w}"/>'


def circle(x, y, rx, ry, fill, w=0.8):
    edge = f'stroke="{O}" stroke-width="{w}"' if w else 'stroke="none"'
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" {edge}/>'


def stakes(s):
    out = ''.join(thick(f'M{x} {y} v-10', WOOD, 3) for x, y in ((X0, Y0 + 4), (X1, Y0 + 4), (X0, Y1), (X1, Y1)))
    return out + thin(f'M{X0} {Y0-4} H{X1} V{Y1-8} H{X0} Z', '#f2ead0', 1.2)


def stack(x, y):
    return ''.join(thick(f'M{x} {y-i*6} h28', WOOD, 5) + circle(x + 28, y - i * 6, 3, 3, '#f0d9ac') for i in range(3))


def furrows(n=7):
    return ''.join(thin(f'M{X0+5} {40+i*9} H{X1-5}', '#4f3216', 4) + thin(f'M{X0+5} {38+i*9} H{X1-5}', '#a87b48', 1.2) for i in range(n))


def sack(s, x, y, open_=False):
    out = circle(x, y + 9, 9, 3, '#00000033', 0) + shape(f'M{x-8} {y+8} Q{x-11} {y-3} {x-4} {y-7} H{x+4} Q{x+11} {y-3} {x+8} {y+8} Z', s.g('#cdae74'))
    if open_:
        return out + circle(x, y - 7, 5, 2.4, '#e8c24a', 1)
    return out + shape(f'M{x-4} {y-7} l-2 -5 q6 3 12 0 l-2 5 Z', s.g('#cdae74')) + thin(f'M{x-5} {y-7} h10', DARK, 1.8)


def tufts(spots, c='#4f8f36'):
    return ''.join(thin(f'M{x} {y} l-2 -6 M{x} {y} v-7 M{x} {y} l3 -5', c, 1.6) for x, y in spots)


back, gate = P_fence(P_S())


def fenced(s, body):
    b, g = P_fence(s)
    return b + body + g


farm('stf_1', lambda s: tufts(((30, 48), (52, 60), (88, 46), (40, 82), (98, 78), (70, 90), (62, 40))) + stakes(s)
     + shape('M46 74 q3 -10 13 -7 q9 2 7 9 Z', s.g('#9b9c96')), '#8a7a44')
farm('stf_2', lambda s: stakes(s) + stack(26, 58) + stack(72, 58)
     + ''.join(thick(f'M{46} {82+i*5} h36', NEW, 3) for i in range(3)))
farm('stf_3', lambda s: fenced(s, stack(48, 80)))
farm('stf_4', lambda s: fenced(s, furrows(4) + thick('M86 90 L96 60', WOOD, 4) + shape('M90 90 h-16 l4 -8 h8 Z', '#8d9094')))
farm('stf_5_wheat', lambda s: fenced(s, furrows() + sack(s, 30, 46) + sack(s, 44, 54) + sack(s, 30, 66, True)
     + ''.join(circle(66 + (i * 13) % 34, 48 + (i * 7) % 36, 1.2, 1.2, '#f2cf55', 0) for i in range(30))))
farm('stf_5_corn', lambda s: fenced(s, furrows() + sack(s, 30, 46) + sack(s, 30, 66, True)
     + ''.join(circle(56 + (i * 17) % 46, 42 + (i * 11) % 46, 1.8, 1.5, '#f0b429', 0.5) for i in range(26))))
farm('stf_5_apples', lambda s: fenced(s, ''.join(circle(x, y + 6, 10, 4, '#4a3422') + thick(f'M{x} {y+4} v-12', WOOD, 2.4)
     + circle(x - 4, y - 9, 5, 4, '#4b8c3c') + circle(x + 4, y - 12, 5, 4, '#57a047') for x, y in ((36, 56), (92, 56), (64, 86)))
     + circle(52, 68, 8, 6, '#6b4a2f') + thick('M100 92 L112 66', WOOD, 3)), '#5f8a3e')
farm('stf_5_pigs', lambda s: fenced(s, shape('M30 56 h34 v24 h-34 Z', s.g('#b98d55')) + thin('M30 64 h34 M30 72 h34', '#7a5530', 1.0)
     + ''.join(thick(f'M72 {90-i*5} h30', NEW, 3) for i in range(4)) + P_trough(s, 90, 56)), '#8a6a45')
farm('stf_5_chickens', lambda s: fenced(s, ''.join(thin(f'M{56+(i*19)%44} {48+(i*13)%42} l7 -3', '#e8c85a', 1.4) for i in range(40))
     + sack(s, 34, 62, True) + sack(s, 46, 76)), '#b39a68')
farm('stf_5_cows', lambda s: fenced(s, ''.join(circle(x, y, 11, 7, '#d9b14a') + thin(f'M{x-6} {y+2} l3 -7 M{x} {y+3} v-9 M{x+5} {y+2} l2 -6', '#8a6a24', 1.0) for x, y in ((34, 54), (48, 50), (38, 74)))
     + ''.join(thick(f'M72 {90-i*5} h30', NEW, 3) for i in range(4)) + P_trough(s, 90, 56)), '#6f9148')
farm('stf_6', lambda s: fenced(s, furrows() + ''.join(thin(f'M{x} {y} v-7 M{x} {y-3} l-2 -2 M{x} {y-4} l2 -2', '#6fae3a', 1.6)
     for y in range(40, 99, 9) for x in range(22, 108, 7)) + sack(s, 30, 86, True)))
