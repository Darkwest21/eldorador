# Stromy: tři podoby od každého druhu (jméno, jméno_b, jméno_c), ve hře se náhodně střídají.
# Jméno_down je stejný strom bez stínu a trávy pro pád při kácení.
import math
import random
import pathlib

exec(pathlib.Path('nastroje/art.py').read_text().split('# ---------- postava shora ----------')[0])
R = random.Random(7)
FALLEN = False

def sh_(rx=19, ry=5): return '' if FALLEN else ell(34, 58, rx, ry, '#000', 'opacity="0.28" stroke="none"')

def bumpy(cx, cy, rx, ry, n=11, amp=.17, grow=0.0):
    rnd = random.Random(int(cx*31+cy*17+rx*7))
    pts = []
    for i in range(n):
        a = i/n*2*math.pi + rnd.uniform(-.12, .12); k = 1-amp/2
        pts.append((cx+math.cos(a)*(rx*k+grow), cy+math.sin(a)*(ry*k+grow)))
    d = 'M%.1f %.1f ' % pts[0]
    for i in range(n):
        x0, y0 = pts[i]; x1, y1 = pts[(i+1) % n]
        mx, my = (x0+x1)/2, (y0+y1)/2
        d += 'Q%.1f %.1f %.1f %.1f ' % (mx+(mx-cx)*amp*1.5, my+(my-cy)*amp*1.5, x1, y1)
    return d + 'Z'

def leaf(x, y, a, l, c):
    dx, dy = math.cos(a)*l, math.sin(a)*l; nx, ny = -dy*.45, dx*.45
    return path('M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z' % (x, y, x+dx/2+nx, y+dy/2+ny, x+dx, y+dy, x+dx/2-nx, y+dy/2-ny, x, y), c, 'stroke="none"')

def crown(s, color, clumps, detail=1, each=False):
    """Koruna z chomáčů se zubatým okrajem; obrys drží pohromadě."""
    out = ''
    if not each:
        out += ''.join(path(bumpy(x, y, rx, ry, grow=1.1), O, 'stroke="none"') for x, y, rx, ry in clumps)
    for x, y, rx, ry in clumps:
        if each: out += path(bumpy(x, y, rx, ry, grow=1.0), O, 'stroke="none"')
        out += path(bumpy(x, y, rx, ry), s.grad(color), 'stroke="none"')
        # spodní stín chomáče a světlé lístky nahoře
        out += path('M%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z' % (x-rx*.72, y+ry*.34, x, y+ry*1.02, x+rx*.74, y+ry*.3, x, y+ry*.6, x-rx*.72, y+ry*.34), shade(color, -.3), 'stroke="none" opacity="0.75"')
        for i in range(int(rx*(.7 if detail == 1 else 1.7))):
            a = R.uniform(math.pi*.9, math.pi*1.8); k = R.uniform(.25, .8)
            out += leaf(x+math.cos(a)*rx*k, y+math.sin(a)*ry*k, R.uniform(2.0, 3.3), R.uniform(1.6, 2.6), shade(color, R.uniform(.16, .38)))
        if detail > 1:
            for i in range(9):
                a = R.uniform(0, 2*math.pi)
                out += leaf(x+math.cos(a)*rx*.86, y+math.sin(a)*ry*.86, a+R.uniform(-.5, .5), R.uniform(2.4, 3.4), shade(color, -.08 if math.sin(a) > 0 else .14))
    return out

def trunk(s, color, w=7, top=30, roots=True, x=32):
    d = f'M{x-w/2} {top} Q{x-w/2-.5} 50 {x-w/2-(5 if roots else 1)} 59 Q{x-w/4} 56.5 {x} 59 Q{x+w/4} 56.5 {x+w/2+(5 if roots else 1)} 59 Q{x+w/2+.5} 50 {x+w/2} {top} Z'
    return (path(d, s.grad(color)) + line(f'M{x-1.4} 55 q-.6 -7 .4 -13 M{x+1.8} 51 q.5 -5 -.2 -9', .8, shade(color, -.45))
            + line(f'M{x-w/2+1.4} 52 q-.3 -8 .2 -16', .9, shade(color, .3)))

def tufts(c='#6f9a3a'):
    return '' if FALLEN else ''.join(line(f'M{x} 59.5 l-1.6 -4 M{x} 59.5 l.4 -5 M{x} 59.5 l2 -3.4', 1.1, c) for x in (20.5, 44.5))

def branches(s, color, ends, top=46):
    return ''.join(rod(f'M32 {top} Q{(32+x)/2} {y+10} {x} {y}', color, 2.6) for x, y in ends)

OAK, BARK = '#3d7a35', '#7a5433'
def broad(color, bark_c, v, clumps, stem, extra=''):
    def make(s):
        if v == 'A': return sh_() + trunk(s, bark_c) + crown(s, color, clumps) + extra
        if v == 'B':
            ends = [(19, 27), (45, 26), (32, 14), (26, 34)]
            small = [(17, 25, 11, 9), (46, 23, 11, 9.5), (32, 12, 12.5, 10), (23, 37, 8, 6), (41, 35, 9, 7)]
            return sh_() + trunk(s, bark_c, 8, 38) + branches(s, bark_c, ends) + crown(s, color, small, 1, True) + extra
        return sh_() + trunk(s, bark_c, 8) + crown(s, color, clumps, 2) + tufts() + extra
    return make

OAKC = [(20, 28, 12, 10.5), (44, 28, 12, 10.5), (23, 17, 12.5, 11), (41, 16, 12.5, 11), (32, 11, 11.5, 9.5), (32, 27, 14, 11)]
BIRCHC = [(25, 25, 10, 9), (39, 26, 9.5, 8.5), (31, 17, 12, 10), (30, 8, 8.5, 7.5), (39, 13, 8.5, 7.5)]
def birch(v):
    def make(s):
        stripes = line('M30.5 50 h3 M31.6 43 h2.6 M30.6 36 h3 M31.5 29 h2.4 M31 55 h2', 1.4, '#3a3a34')
        t = trunk(s, '#e6e2d2', 4.6, 16, v != 'A') + stripes
        if v == 'A': return sh_(17, 4.5) + t + crown(s, '#7fb03e', BIRCHC)
        if v == 'B':
            return (sh_(17, 4.5) + t + branches(s, '#d6d2c2', [(22, 26), (43, 22), (24, 12)], 36)
                    + crown(s, '#7fb03e', [(20, 24, 9, 8), (43, 20, 9.5, 8), (26, 11, 9, 7.5), (37, 8, 8.5, 7), (38, 32, 7, 6)], 1, True))
        hang = ''.join(line(f'M{x} {y} q{d} 5 {d*.4} 10', .9, '#5c8a2c') + ''.join(leaf(x+d*.6, y+k, 1.7+d*.2, 2.6, '#93c04e') for k in (3, 6, 9)) for x, y, d in ((21, 28, -2.5), (26, 31, -1), (41, 30, 2), (45, 26, 2.8)))
        return sh_(17, 4.5) + t + crown(s, '#7fb03e', BIRCHC, 2) + hang + tufts()
    return make

def spruce(v, snow=False):
    green = '#2f5a4a' if snow else '#2a6340'
    tiers = ((27, 49, 18), (19, 39, 15.5), (10, 29, 13), (1.5, 19, 10))
    def tier(s, t, b, w, teeth, droop):
        pts = [(32+w, b)]
        for i in range(1, teeth*2):
            x = 32+w-i*2*w/(teeth*2); inner = i % 2
            y = b - (3.2 if inner else 0) + droop*(abs(x-32)/w - .6)
            pts.append((x, y))
        pts.append((32-w, b))
        d = f'M32 {t} Q{32+w*.4} {b-7} {pts[0][0]} {pts[0][1]} ' + ' '.join('L%.1f %.1f' % p for p in pts[1:]) + f' Q{32-w*.4} {b-7} 32 {t} Z'
        out = path(d, s.grad(green))
        out += line(f'M32 {t+3} q-{w*.3} 7 -{w*.55} 10 M32 {t+6} q{w*.22} 5 {w*.42} 7', 1.0, shade(green, -.4))
        out += line(f'M{32-w*.12} {t+3.5} q-{w*.22} 5 -{w*.4} 7.5', 1.3, shade(green, .28))
        if snow:
            out += path(f'M32 {t} Q{32+w*.3} {t+5} {32+w*.55} {t+9} q-{w*.14} 2.4 -{w*.28} -.2 q-{w*.12} 3 -{w*.3} 0 q-{w*.14} 2.6 -{w*.3} .2 q-{w*.14} 2 -{w*.22} -.6 Q{32-w*.3} {t+4} 32 {t} Z', '#eef4f8', 'stroke="none"')
            out += ''.join(ell(32+k*w*.82, b-2.6, 2.6, 1.3, '#eef4f8', 'stroke="none"') for k in (-1, 1))
        return out
    def make(s):
        t = trunk(s, '#6b4a2f', 6, 40, v != 'A')
        if v == 'A': return sh_(17) + t + ''.join(tier(s, *q, 4, 2) for q in tiers)
        if v == 'B':
            out = sh_(17) + trunk(s, '#6b4a2f', 5, 6, True)
            for t0, b, w in ((35, 51, 19), (26, 41, 17), (17, 31, 14), (9, 22, 11), (1, 13, 8)):
                out += tier(s, t0, b, w, 3, 5)
            return out
        cones = ''.join(ell(x, y, 1.5, 2.7, s.grad('#8a5a28'), 'stroke-width=".8"') for x, y in ((21, 45), (42, 38), (27, 29)))
        needles = ''.join(line('M%.1f %.1f l%.1f 2.2' % (x, y, -1.2 if x < 32 else 1.2), .8, shade(green, .34))
                          for t0, b, w in tiers for x, y in [(32+R.uniform(-.7, .7)*w, R.uniform((t0+b)/2, b-3)) for _ in range(10)])
        return sh_(17) + t + ''.join(tier(s, *q, 5, 2) for q in tiers) + needles + cones + tufts('#8a9a5a' if snow else '#6f9a3a')
    return make

def jungle(v):
    def buttress(s, w=8, top=22):
        return path(f'M{32-w/2} {top} Q{32-w/2} 46 17 59 Q25 57 28 54 Q28 58 27 60 Q31 57 33 56 Q36 58 39 60 Q37 56 37 53 Q41 57 48 59 Q{32+w/2} 46 {32+w/2} {top} Z', s.grad('#6e5438')) + line('M31 53 q-1 -12 .5 -22 M34 50 q.6 -8 -.2 -14', .9, '#4a3723')
    def vine(x, y, l, d):
        return line(f'M{x} {y} q{d} {l*.5} {d*.3} {l}', 1.2, '#4c8a32') + ''.join(leaf(x+d*.5, y+l*k, 1.6+d*.3, 3.2, '#66a83c') for k in (.35, .6, .85))
    def make(s):
        if v == 'A':
            return (sh_(24) + buttress(s) + crown(s, '#1f6636', [(14, 28, 12, 10), (50, 28, 12, 10)]) + crown(s, '#2f8440', [(21, 17, 13, 11), (44, 17, 13, 11), (32, 10, 13, 9), (32, 24, 14, 10)])
                    + vine(45, 30, 20, 5))
        if v == 'B':
            return (sh_(24) + buttress(s, 7, 14) + rod('M31 40 Q22 38 15 33', '#6e5438', 2.6) + rod('M33 32 Q43 30 49 25', '#6e5438', 2.6)
                    + crown(s, '#1f6636', [(14, 33, 12, 7)], 1, True) + crown(s, '#2a7a3c', [(49, 24, 13, 8)], 1, True)
                    + crown(s, '#2f8440', [(20, 14, 13, 8), (44, 10, 13, 8), (32, 8, 13, 8)])
                    + vine(17, 37, 14, -4) + vine(47, 30, 24, 4) + vine(38, 16, 18, -3))
        fern = ''.join(rod(f'M{x} 60 q{d*.5} -8 {d} -8', '#4f9636', 1.2) + ''.join(leaf(x+d*k*.8, 60-k*9, -1.6+d*.12, 3.4, '#66a83c') for k in (.3, .6, .9)) for x, d in ((19, -8), (21, 4), (45, 8), (43, -3)))
        flowers = ''.join(ell(x, y, 1.6, 1.6, '#e0567a', 'stroke-width=".7"') + ell(x, y, .6, .6, '#f4d25a', 'stroke="none"') for x, y in ((14, 22), (40, 12), (51, 31), (27, 30)))
        return (sh_(24) + buttress(s, 9) + crown(s, '#1f6636', [(14, 28, 12, 10), (50, 28, 12, 10)], 2) + crown(s, '#2f8440', [(21, 17, 13, 11), (44, 17, 13, 11), (32, 10, 13, 9), (32, 24, 14, 10)], 2)
                + vine(19, 31, 16, -4) + vine(45, 30, 22, 5) + flowers + ('' if FALLEN else fern))
    return make

def palm(v):
    def frond(s, c0, c1, c2, n, size, color):
        out = rod('M%s %s Q%s %s %s %s' % (*c0, *c1, *c2), '#3f7a2c', .9)
        for i in range(1, n):
            t = i/n
            x = (1-t)**2*c0[0]+2*t*(1-t)*c1[0]+t*t*c2[0]; y = (1-t)**2*c0[1]+2*t*(1-t)*c1[1]+t*t*c2[1]
            a = math.atan2((1-t)*(c1[1]-c0[1])+t*(c2[1]-c1[1]), (1-t)*(c1[0]-c0[0])+t*(c2[0]-c1[0]))
            l = size*(1-.45*t)
            for side in (-1, 1):
                b = a+side*1.05
                out += leaf(x, y, b, l+1.2, O) + leaf(x+math.cos(b)*.5, y+math.sin(b)*.5, b, l, shade(color, .08 if side < 0 else -.14))
        return out + leaf(c2[0], c2[1], math.atan2(c2[1]-c1[1], c2[0]-c1[0]), 4, color)
    tips = (((25, 6), (5, 24)), ((20, 18), (13, 40)), ((48, 4), (62, 13)), ((55, 19), (59, 39)), ((28, 3), (27, 1)))
    def make(s):
        stem = rod('M32 58 Q31 40 37 20', '#96704a', 4.8) + ''.join(line(f'M{x} {y} q2.5 2 5 0', 1.0, '#5e4326') for x, y in ((29.6, 54), (29.4, 49), (29.6, 44), (30.2, 39), (31, 34), (32.2, 29), (33.4, 25)))
        nuts = ''.join(ell(x, y, 2.9, 2.9, s.grad('#8a5a28')) for x, y in ((34.5, 23.5), (40, 24), (37.4, 26)))
        if v == 'A':
            fr = ''.join(path('M37 20 Q%s %s %s %s Q%s %s 37 22 Z' % (c1[0], c1[1]-3, *c2, c1[0]+1, c1[1]+7), s.grad('#4f9636')) + line('M37 21 Q%s %s %s %s' % (*c1, *c2), 1.0, '#2f6a22')
                         + ''.join(line('M%.1f %.1f l%.1f 3' % ((37+c1[0]*2*k)/(1+2*k), (21+c1[1]*2*k)/(1+2*k)+1, (c2[0]-37)*.07), 1.1, '#2f6a22') for k in (.5, 1.1, 2.2)) for c1, c2 in tips)
            return sh_() + stem + fr + nuts
        dead = '' if v == 'B' else frond(s, (36, 23), (28, 27), (25, 41), 8, 5, '#a8823c') + frond(s, (38, 23), (46, 29), (47, 40), 8, 4.5, '#a8823c')
        fr = ''.join(frond(s, (37, 21), c1, c2, 10, 7.5 if v == 'B' else 8, '#4f9636') for c1, c2 in tips)
        if v == 'C': fr = ''.join(frond(s, (37, 21), c1, c2, 9, 6.5, '#377a2a') for c1, c2 in (((30, 9), (14, 8)), ((48, 12), (54, 27)))) + fr + tufts('#b0a050')
        return sh_() + '<g transform="translate(32 59) scale(0.9) translate(-32 -59)">' + stem + dead + fr + nuts + '</g>'
    return make

def acacia(v):
    def make(s):
        green = '#6d8a34'
        if v == 'A':
            return (sh_(24) + rod('M32 58 Q32 42 22 30', '#7c5736', 3.8) + rod('M32 45 Q36 36 46 28', '#7c5736', 3.2)
                    + crown(s, green, [(12, 25, 9, 6), (53, 24, 9, 6), (23, 20, 12, 8), (43, 19, 12, 8), (33, 17, 13, 8), (33, 26, 12, 5.5)]))
        limbs = rod('M32 59 Q29 46 17 34 M31 48 Q37 38 48 30 M24 40 Q22 30 26 22 M39 37 Q36 27 33 14', '#7c5736', 2.8)
        if v == 'B':
            return sh_(24) + limbs + crown(s, green, [(15, 31, 13, 5.5), (50, 27, 13, 5.5), (24, 19, 13, 5.5), (39, 11, 14, 6)], 1, True)
        grass = ''.join(line(f'M{x} 60 l-2 -6 M{x} 60 l.5 -8 M{x} 60 l3 -5.5', 1.1, '#c9a84e') for x in (19, 24, 42, 47))
        nests = ''.join(line(f'M{x} {y} v3', .8, '#5e4326') + ell(x, y+5.5, 2.3, 2.8, s.grad('#c9a05a'), 'stroke-width=".9"') for x, y in ((13, 30), (51, 28)))
        return sh_(24) + limbs + crown(s, green, [(13, 27, 11, 6.5), (52, 25, 11, 6.5), (23, 20, 13, 8), (43, 18, 13, 8), (33, 14, 14, 8), (33, 25, 12, 5.5)], 2) + nests + ('' if FALLEN else grass)
    return make

def baobab(v):
    def make(s):
        c = '#a37a60'; green = '#718f38'
        body = (path('M19 59 Q26 50 24 31 Q28 26 32 30 Q36 26 40 31 Q38 50 45 59 Q39 57 36 60 Q33 57 29 60 Q26 57 19 59 Z', s.grad(c))
                + line('M28 35 Q29.5 46 26 56 M36.5 36 Q35.5 46 39.5 55 M32 33 v20', 1.0, '#7a5844') + line('M26.5 34 q1 9 -.5 16', 1.2, shade(c, .3)))
        arms = rod('M27 31 Q23 24 15 20 M32 30 Q33 22 31 13 M37 31 Q42 23 50 20 M22 24 L22 13 M43 24 L44 12', c, 2.8)
        if v == 'A': return sh_(22) + arms + body + crown(s, green, [(14, 18, 8.5, 6.5), (22, 11, 8, 6), (32, 10, 10, 7.5), (44, 11, 8, 6), (51, 18, 8.5, 6.5)])
        if v == 'B':
            twigs = line('M15 20 l-7 1 M15 20 l-2 -7 M50 20 l7 2 M50 20 l3 -7 M31 13 l-4 -7 M31 13 l5 -6 M22 13 l-5 -5 M44 12 l6 -5', 1.6, '#7a5844')
            return sh_(22) + arms + twigs + body + crown(s, green, [(9, 17, 7, 4.5), (20, 8, 7, 4.5), (33, 5.5, 8, 4.5), (47, 7, 7, 4.5), (56, 19, 7, 4.5)], 1, True)
        hollow = path('M30 59 Q29 48 32.5 46 Q36 48 35 59 Z', '#3a281c') 
        fruit = ''.join(line(f'M{x} {y} v5', .8, '#5e4326') + ell(x, y+7, 2, 3, s.grad('#b09a5a'), 'stroke-width=".9"') for x, y in ((14, 21), (49, 21), (26, 14)))
        return sh_(22) + arms + body + hollow + crown(s, green, [(14, 18, 9, 7), (22, 11, 8.5, 6.5), (32, 9, 11, 8), (44, 11, 8.5, 6.5), (51, 18, 9, 7)], 2) + fruit + tufts('#c9a84e')
    return make

def joined(*parts):
    return (''.join(line(d, w+3, O) for d, _, w in parts) + ''.join(line(d, w, c) for d, c, w in parts))

def drytree(v):
    def make(s):
        c = '#8c6a48'
        def stem(w=6): return path(f'M{32-w} 59 Q{31-w/2} 52 {32-w/2} 36 L{32+w/2-1} 35 Q{32+w/3} 50 {32+w} 59 Q32 56 {32-w} 59 Z', s.grad(c)) + line('M30 53 q1 -8 0 -14 M34 50 l-.5 -9', .9, shade(c, -.45))
        arms = joined(('M31 38 Q28 28 20 22 M31 41 Q40 34 43 23 M32 38 Q31 28 34 16', c, 3.4), ('M24 25 L14 24 M43 27 L53 25 M22 23 L19 12 M42 25 L46 13 M33 22 L27 12 M34 17 L38 7', c, 1.6))
        if v == 'A': return sh_(16, 4) + arms + stem()
        if v == 'B':
            return (sh_(16, 4) + joined(('M31 40 Q17 38 16 24 Q17 17 10 14 M32 37 Q45 36 44 22 Q43 14 52 9 M31 38 Q37 24 28 17 Q24 12 27 5', c, 3.0),
                    ('M16 27 L7 28 M14 18 L17 9 M44 25 L55 24 M45 14 L40 6 M31 20 L39 13', c, 1.4)) + stem(7))
        hollow = ell(32, 46, 2.4, 3.6, '#2f2016')
        moss = ''.join(line(f'M{x} {y} q.8 4 0 7', 1.0, '#a9a878') for x, y in ((17, 24), (21, 23), (46, 26), (50, 26), (27, 15)))
        stones = ell(21, 58, 4, 2.4, s.grad('#c2a070')) + ell(44, 59, 3, 1.8, s.grad('#c2a070'))
        return sh_(16, 4) + arms + stem(8) + hollow + moss + ('' if FALLEN else stones) + tufts('#b0a050')
    return make

VAR = {
    'tree': lambda v: broad(OAK, BARK, v, OAKC, None), 'tree2': spruce, 'birch': birch, 'jungle': jungle, 'palm': palm,
    'acacia': acacia, 'baobab': baobab, 'drytree': drytree, 'pine_snow': lambda v: spruce(v, True)}


for name, make in VAR.items():
    for v, suffix in (('A', ''), ('B', '_b'), ('C', '_c')):
        for FALLEN, end in ((False, ''), (True, '_down')):
            s = Svg()
            R.seed(11)
            save(name + suffix + end, s, make(v)(s), px=320, stroke=1.0)


# Stromky, které sází lesník: malá podoba každého druhu.
def young(kind):
    s = Svg()
    b = ell(32, 56, 11, 3, '#000', 'opacity="0.28" stroke="none"') + ell(32, 55.5, 7, 2.4, '#6b4a2f', 'stroke="none"')
    stem = lambda c='#7a5433', top=36, w=2.2: rod(f'M32 55 L32 {top}', c, w)
    fir = lambda c, y, r: path(f'M32 {y-11} L{32+r} {y} Q32 {y-3} {32-r} {y} Z', s.grad(c))
    if kind == 'tree':
        b += stem() + crown(s, OAK, [(27, 36, 6, 5.1), (37, 36, 6, 5.1), (32, 29, 7.5, 6.4)])
    elif kind in ('tree2', 'pine_snow'):
        b += stem(top=46) + fir('#2a6340', 50, 11) + fir('#2a6340', 43, 9) + fir('#2a6340', 36, 7)
        if kind == 'pine_snow':
            b += ''.join(ell(x, y, 3.2, 1.6, '#f2f6f8', 'stroke="none"') for x, y in ((32, 26), (27, 40), (38, 41), (24, 49), (40, 48)))
    elif kind == 'birch':
        b += rod('M32 55 L33 32', '#e8e4d6', 2.6) + line('M31.6 50 h2 M32 43 h2 M32.4 37 h1.6', 1.0, '#33332e') + crown(s, '#8cb83e', [(28, 33, 4.5, 3.8), (38, 34, 4.5, 3.8), (33, 26, 5.5, 4.7)])
    elif kind == 'jungle':
        b += stem(top=34, w=2.6) + ''.join(leaf(32, y, a, 15, c) for y, a, c in ((40, math.pi + .5, '#23743a'), (40, -.5, '#23743a'), (35, math.pi + .95, '#2f8f47'), (35, -.95, '#2f8f47'), (34, -1.57, '#3aa352')))
    elif kind == 'palm':
        b += rod('M32 55 Q31 46 33 40', '#8a6238', 4.4) + line('M29.8 50 h4 M30 45 h4', 0.8, '#5e3d22')
        b += ''.join(rod(f'M33 40 Q{33+dx*.55} {40+dy-7} {33+dx} {40+dy}', '#3f8f35', 2.4) for dx, dy in ((-15, 2), (15, 1), (-10, -10), (11, -11), (1, -15)))
    elif kind == 'acacia':
        b += rod('M32 55 Q30 46 26 38 M31 46 Q36 42 39 36', '#7a5433', 2.2) + crown(s, '#6f8f34', [(22, 36, 5, 4.2), (29, 34, 5.5, 4.7), (38, 33, 5.5, 4.7), (45, 35, 4.5, 3.8)])
    elif kind == 'baobab':
        b += path('M27 55 Q23 48 29 40 L30 33 L34 33 L35 40 Q41 48 37 55 Q32 53 27 55 Z', s.grad('#a57a62')) + crown(s, '#6f8f34', [(25, 32, 4.5, 3.8), (32, 28, 5, 4.2), (39, 32, 4.5, 3.8)])
    else:
        b += rod('M32 55 L31 34 M31.6 46 Q25 42 23 34 M31.4 42 Q38 38 40 30', '#8c6a48', 2.0)
    save('sapling_' + kind, s, b, px=192, stroke=1.2)


for name in VAR:
    young(name)
