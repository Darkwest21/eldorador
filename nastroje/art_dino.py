# Dinosauři shora (hlava doprava): 4 snímky chůze, ležící tělo a lebka. Píše nastroje/art_dino.py
# do kresby/; spouštět z kořene projektu (dělá to nastroje/kresby.sh).
import math, pathlib, random

exec(pathlib.Path('nastroje/art_zvirata.py').read_text().split('# ---------- VLK ----------')[0])
Z = {k: globals()[k] for k in ('Svg', 'shade', 'spline', 'd_of', 'shape', 'poly', 'line', 'ell', 'sym', 'flip', 'tube', 'fur', 'claws', 'IVORY', 'O')}


def four_legged():
    """Stegosaurus a triceratops: pomocníci stejní jako u zvířat."""
    ns = dict(Z, math=math, random=random)
    exec(FOUR, ns)
    return ns

FOUR = r'''
def shadow(rx, ry, x=29, y=40):
    return ''


def eye(x, y, color, r=1.1):
    return ell(x, y, r, r, color, 0.45) + ell(x + 0.2, y, r * 0.45, r * 0.55, '#120c08') + ell(x + r * .4, y - r * .4, r * .22, r * .2, '#fff')


def step4(a, b, c, d, ph):
    """Protilehlé nohy jdou spolu."""
    k = 3.2 * math.sin(ph)
    move = lambda leg, way: (leg[0], (leg[1][0] + way * k, leg[1][1]))
    return (move(a, 1), move(b, -1), move(c, -1), move(d, 1))


def legs(s, color, spec, w, foot=True, n=3):
    o = ''
    for hip, paw in spec:
        mid = ((hip[0] + paw[0]) / 2 + 1.5, (hip[1] + paw[1]) / 2)
        o += shape(tube([hip, mid, paw], [w, w * 0.66, w * 0.55]), s.ball(shade(color, -0.16)), 0.85)
        if foot:
            o += ell(paw[0] + 1.2, paw[1], w * 0.42, w * 0.34, s.ball(shade(color, -0.3)), 0.7) + claws(paw[0] + w * 0.45, paw[1], n, w / 11)
    return o


def stripes(xs, half, color, w=1.6, o=0.75):
    return ''.join(line(f'M{x} {32 - half(x)} Q{x + 2.6} 32 {x} {32 + half(x)}', color, w, o) for x in xs)


def triceratops(ph=0.0):
    s = Svg(); c, d = '#7d8a68', '#454e38'
    o = shadow(28, 17) + legs(s, c, step4(((34, 23), (38, 13)), ((34, 41), (38, 51)), ((17, 23), (13, 13)), ((17, 41), (13, 51)), ph), 11, n=3)
    o += shape(tube([(14, 32), (7, 33), (2, 32)], [11, 6, 1.4]), s.back(c), 0.95)
    body = sym([(10, 32), (13, 23), (21, 18), (31, 19), (38, 24), (40, 30)])
    o += shape(body, s.back(c), 1.1)
    rng = random.Random(5)
    o += ''.join(ell(rng.uniform(15, 34), rng.uniform(23, 41), 1.4, 1.2, d, 0, 0.5) for _ in range(26))
    frill = sym([(38, 26), (36, 19), (40, 13.5), (47, 17), (50, 24)])
    o += shape(frill, s.ball('#a2865a'), 1.1)
    for x, y in ((36.6, 19.4), (37.8, 15.4), (41, 13.4), (45.4, 15.6), (48.4, 20)):
        for side in (lambda q: q, flip):
            o += ell(*side([(x, y)])[0], 1.3, 1.3, s.ball(IVORY), 0.5)
    for side in (lambda q: q, flip):
        o += shape(side([(40, 22), (43, 17), (46, 21), (44, 26)]), '#b0502f', 0, o=0.7)
    head = sym([(43, 27), (48, 24.5), (54, 27), (59, 29.4), (63, 32)])
    o += shape(head, s.ball(c), 1.05)
    for side in (lambda q: q, flip):
        o += poly(side(tube([(48, 26), (54, 21.5), (60, 20), (63.6, 21.5)], [4.2, 3, 1.8, 0.4])), IVORY, 0.7)
    o += poly(tube([(54, 32), (58, 32), (63, 32)], [3.4, 2.2, 0.4]), IVORY, 0.7)
    o += shape(sym([(59, 29.6), (62, 30.6), (64, 32)]), '#6a5a3a', 0.6)
    o += eye(50.6, 27.4, '#d9902a', 1.0) + eye(50.6, 36.6, '#d9902a', 1.0)
    return s, o


def stego(ph=0.0):
    s = Svg(); c, d = '#5d8a62', '#2f4c36'
    o = shadow(28, 16) + legs(s, c, step4(((36, 24), (41, 16)), ((36, 40), (41, 48)), ((18, 23), (14, 12.5)), ((18, 41), (14, 51.5)), ph), 10)
    o += shape(tube([(16, 32), (9, 32), (2, 32)], [12, 6.4, 2]), s.back(c), 0.95)
    for x in (4.6, 9):
        for side in (-1, 1):
            o += poly(tube([(x, 32 + side * 1.6), (x - 2, 32 + side * 7), (x - 4.6, 32 + side * 11)], [3.0, 1.8, 0.3]), IVORY, 0.6)
    body = sym([(12, 32), (16, 23), (25, 18), (34, 21), (43, 27), (47, 30)])
    o += shape(body, s.back(c), 1.1) + stripes((18, 24, 30, 36), lambda x: 10 if x < 32 else 7, d, 1.4, 0.55)
    head = sym([(45, 29.4), (50, 29), (56, 29.8), (60, 32)])
    o += shape(head, s.ball(c), 0.95) + eye(52, 29.6, '#d9902a', 0.9) + eye(52, 34.4, '#d9902a', 0.9) + line('M55 32 L59 32', d, 0.7)
    for i, (x, r) in enumerate(((13, 4.0), (19, 5.6), (26, 7.2), (33.5, 6.2), (40, 4.6))):
        off = 2.2 if i % 2 else -2.2
        o += shape([(x + r * .8, 32 + off * .4), (x - r * .1, 32 - r * .9 + off), (x - r, 32 + off * .4), (x - r * .1, 32 + r * .34 + off)], s.ball('#d5762f'), 0.9)
        o += line(f'M{x + r * .6} {32 + off * .4} L{x - r * .1} {32 - r * .66 + off}', '#f0b060', 0.8)
    return s, o


'''


O = '#1c120b'

def mix(a, b, t):
    a, b = a.lstrip('#'), b.lstrip('#')
    return '#%02x%02x%02x' % tuple(round(int(a[i:i+2], 16)*(1-t) + int(b[i:i+2], 16)*t) for i in (0, 2, 4))
dk = lambda c, t: mix(c, '#000000', t)
lt = lambda c, t: mix(c, '#ffffff', t)

def smooth(pts, closed=True):
    n = len(pts)
    d = 'M%.1f %.1f ' % pts[0]
    last = n if closed else n - 1
    for i in range(last):
        p0, p1, p2, p3 = (pts[(i-1) % n] if closed or i > 0 else pts[0]), pts[i], pts[(i+1) % n], (pts[(i+2) % n] if closed or i+2 < n else pts[-1])
        c1 = (p1[0]+(p2[0]-p0[0])/6, p1[1]+(p2[1]-p0[1])/6)
        c2 = (p2[0]-(p3[0]-p1[0])/6, p2[1]-(p3[1]-p1[1])/6)
        d += 'C%.1f %.1f %.1f %.1f %.1f %.1f ' % (c1+c2+p2)
    return d + ('Z' if closed else '')

def spine_sides(spine):
    """spine = [(x, y, polovina šířky)] -> levý a pravý okraj"""
    left, right = [], []
    for i, (x, y, w) in enumerate(spine):
        a, b = spine[max(i-1, 0)], spine[min(i+1, len(spine)-1)]
        dx, dy = b[0]-a[0], b[1]-a[1]
        n = math.hypot(dx, dy) or 1
        left.append((x + dy/n*w, y - dx/n*w))
        right.append((x - dy/n*w, y + dx/n*w))
    return left, right

def outline(spine):
    l, r = spine_sides(spine)
    return smooth(l + r[::-1])

def path(d, fill, stroke=O, sw=3.0, extra=''):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'
def stroke(d, c, w, o=1.0):
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>'
def ell(x, y, rx, ry, fill, o=1.0, sw=0, rot=0):
    s = f'stroke="{O}" stroke-width="{sw}"' if sw else 'stroke="none"'
    return f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}" opacity="{o}" transform="rotate({rot:.1f} {x:.1f} {y:.1f})" {s}/>'

class Art:
    def __init__(self, seed=1):
        self.defs, self.body, self.n = [], [], 0
        self.rng = random.Random(seed)
    def add(self, s): self.body.append(s)
    def volume(self, d, color, box, scales=0, ssize=5.0, extra='', edge=26, sw=3.0):
        """Tvar s objemem: stín u okraje, světlo shora, šupiny a kresba uvnitř."""
        self.n += 1
        cid = f'c{self.n}'
        self.defs.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath>')
        x0, y0, x1, y1 = box
        out = path(d, color, 'none', 0) + f'<g clip-path="url(#{cid})">'
        for i in range(7):
            out += stroke(d, dk(color, .62), edge*(7-i)/7*1.5, .13)
        cx, cy = (x0+x1)/2, (y0+y1)/2
        for i in range(6):
            k = 1 - i/7
            out += ell(cx + 6, cy - (y1-y0)*.10, (x1-x0)*.42*k, (y1-y0)*.27*k, lt(color, .42), .085)
        out += extra
        for _ in range(scales):
            x, y = self.rng.uniform(x0, x1), self.rng.uniform(y0, y1)
            r = self.rng.uniform(.6, 1.25)*ssize
            out += stroke(f'M{x:.1f} {y-r*.7:.1f} q{r*.9:.1f} {r*.7:.1f} 0 {r*1.4:.1f}', dk(color, .45), max(r*.24, .8), .5)
            out += ell(x - r*.25, y, r*.28, r*.36, lt(color, .35), .34)
        out += '</g>'
        self.add(out + path(d, 'none', O, sw))
    def stripe(self, spine, i, color, w, bend=-14, o=.85):
        """Šipkovitý pruh přes hřbet v bodě i páteře."""
        x, y, h = spine[i]
        a, b = spine[max(i-1, 0)], spine[min(i+1, len(spine)-1)]
        dx, dy = b[0]-a[0], b[1]-a[1]; n = math.hypot(dx, dy) or 1
        dx, dy = dx/n, dy/n
        nx, ny = dy, -dx
        P = lambda u, v: (x + dx*u + nx*v, y + dy*u + ny*v)
        pts = [P(bend*.9, h*1.15), P(bend*.25+w*.35, h*.55), P(w*.7, 0), P(bend*.25+w*.35, -h*.55), P(bend*.9, -h*1.15),
               P(bend-w*.4, -h*.7), P(-w*.7, 0), P(bend-w*.4, h*.7)]
        return path(smooth(pts), color, 'none', 0, f'opacity="{o}"')
    def claw(self, x, y, ang, L, w, c='#efe2c0'):
        a = math.radians(ang)
        ux, uy = math.cos(a), math.sin(a); nx, ny = -uy, ux
        d = (f'M{x+nx*w:.1f} {y+ny*w:.1f} Q{x+ux*L*.7+nx*w:.1f} {y+uy*L*.7+ny*w:.1f} {x+ux*L:.1f} {y+uy*L:.1f} '
             f'Q{x+ux*L*.5-nx*w*.3:.1f} {y+uy*L*.5-ny*w*.3:.1f} {x-nx*w:.1f} {y-ny*w:.1f} Z')
        self.add(path(d, c, O, max(w*.28, 1.0)))
    def capsule(self, p, q, fill, grow=0.0):
        (x0, y0, r0), (x1, y1, r1) = p, q
        r0 += grow; r1 += grow
        dx, dy = x1-x0, y1-y0; n = math.hypot(dx, dy) or 1
        nx, ny = -dy/n, dx/n
        return (f'<path d="M{x0+nx*r0:.1f} {y0+ny*r0:.1f} L{x1+nx*r1:.1f} {y1+ny*r1:.1f} L{x1-nx*r1:.1f} {y1-ny*r1:.1f} L{x0-nx*r0:.1f} {y0-ny*r0:.1f} Z" fill="{fill}"/>'
                f'<circle cx="{x0:.1f}" cy="{y0:.1f}" r="{r0:.1f}" fill="{fill}"/><circle cx="{x1:.1f}" cy="{y1:.1f}" r="{r1:.1f}" fill="{fill}"/>')
    def limb(self, pts, color, scales=60, toes=0, tang=0, L=18, W=5, ssize=3.6):
        out = ''.join(self.capsule(p, q, O, 2.8) for p, q in zip(pts, pts[1:]))
        for p, q in zip(pts, pts[1:]):
            out += self.capsule(p, q, dk(color, .28))
        for p, q in zip(pts, pts[1:]):
            out += self.capsule((p[0]+1, p[1], p[2]*.74), (q[0]+1, q[1], q[2]*.74), color)
        for p, q in zip(pts, pts[1:]):
            out += self.capsule((p[0]+3, p[1]-1, p[2]*.34), (q[0]+3, q[1]-1, q[2]*.34), lt(color, .16))
        for p, q in zip(pts, pts[1:]):
            for _ in range(scales//max(len(pts)-1, 1)):
                t = self.rng.random(); r = p[2]+(q[2]-p[2])*t
                an = self.rng.uniform(0, math.tau); d = self.rng.uniform(0, .75)*r
                x, y = p[0]+(q[0]-p[0])*t + math.cos(an)*d, p[1]+(q[1]-p[1])*t + math.sin(an)*d
                out += ell(x, y, ssize*.34, ssize*.45, dk(color, .45), .45)
        self.add(out)
        if toes:
            x, y, w = pts[-1]
            for k in range(toes):
                an = tang + (k-(toes-1)/2)*30
                tx, ty = x + math.cos(math.radians(an))*(w+L*.45), y + math.sin(math.radians(an))*(w+L*.45)
                self.limb([(x, y, w*.75), (tx, ty, w*.42)], dk(color, .08), 0)
                self.claw(tx, ty, an, L*.75, W)
    def eye(self, x, y, r, color='#f5b81e', brow=None, side=1):
        self.add(ell(x, y, r*1.7, r*1.45, '#20140c', .8) + ell(x, y, r*1.15, r, color, 1, 1.2) + ell(x+r*.2, y, r*.28, r*.85, '#0c0704')
                 + ell(x+r*.55, y-r*.4, r*.22, r*.2, '#ffffff'))
        if brow:
            self.add(path(smooth([(x-r*2.4, y-side*r*.2), (x-r*.5, y-side*r*1.9), (x+r*2.2, y-side*r*1.1), (x+r*.6, y-side*r*.9), (x-r*.8, y-side*r*.7)]), brow, O, 2.0))

# ---------------- BRACHIOSAURUS ----------------
def brachio(ph=0.0):
    a = Art(8); c = '#7d8b72'; dark = '#465238'
    for s in (-1, 1):
        for x, dx in ((318, 22), (182, -12)):
            x2 = x + dx + (12 if s < 0 else -10) + 20*math.sin(ph + (0 if (s < 0) == (x > 250) else math.pi))
            a.limb([(x, 200+s*30, 32), (x2, 200+s*80, 27)], dk(c, .12), 70, ssize=4.2)
            for k in range(3):
                an = math.radians(s*(52+k*38))
                a.add(ell(x2+math.cos(an)*22, 200+s*80+math.sin(an)*22, 7.5, 6, '#e9dfc4', 1, 1.8, rot=math.degrees(an)))
    spine = [(4, 268, 1.2), (30, 244, 4), (62, 222, 8), (100, 206, 16), (142, 200, 34), (188, 200, 58), (250, 200, 66), (312, 200, 54),
             (354, 200, 31), (400, 190, 20), (450, 166, 15), (506, 156, 13), (562, 166, 12), (608, 184, 11.5), (636, 196, 11)]
    patch = ''.join(ell(a.rng.uniform(120, 350), a.rng.uniform(140, 260), a.rng.uniform(5, 13), a.rng.uniform(4, 10), dark, .45, rot=a.rng.uniform(0, 180)) for _ in range(110))
    patch += ''.join(a.stripe(spine, i, dark, 7, -6, .75) for i in range(8, 14))
    patch += stroke(smooth([(q[0], q[1]) for q in spine], False), lt(c, .45), 11, .4)
    a.volume(outline(spine), c, (4, 130, 640, 270), 850, 4.2, patch, edge=36, sw=3.6)
    for i in range(9, 15):
        x, y, h = spine[min(i, 14)]
        a.add(stroke(f'M{x-6} {y-h*.75} Q{x+3} {y} {x-6} {y+h*.75}', dk(c, .4), 2.0, .55))
    for i in range(22):
        x = 118 + i*10.6
        a.add(path(f'M{x-4} 200 L{x} 196.6 L{x+5} 200 L{x} 203.4 Z', lt(c, .28), O, 1.1))
    head = [(626, 184), (648, 180), (660, 186), (680, 192), (686, 200), (678, 210), (658, 212), (642, 214), (626, 208)]
    a.volume(smooth(head), c, (624, 178, 688, 216), 40, 2.8, ell(648, 196, 13, 8, dk(c, .3), .75), edge=10, sw=3.0)
    a.eye(650, 186, 3.4, '#e8a828'); a.eye(648, 208, 3.4, '#e8a828')
    a.add(ell(674, 195, 2.6, 2, '#14180e') + ell(674, 204, 2.6, 2, '#14180e'))
    return a

# ---------------- VELOCIRAPTOR ----------------
def feather(x0, y0, x1, y1, w, fill, tip=None):
    mx, my = x0+(x1-x0)*.55, y0+(y1-y0)*.55
    n = math.hypot(x1-x0, y1-y0) or 1
    nx, ny = -(y1-y0)/n*w/2, (x1-x0)/n*w/2
    out = path(f'M{x0:.1f} {y0:.1f} Q{mx+nx:.1f} {my+ny:.1f} {x1:.1f} {y1:.1f} Q{mx-nx:.1f} {my-ny:.1f} {x0:.1f} {y0:.1f} Z', fill, O, 1.6)
    if tip:
        tx, ty = x0+(x1-x0)*.72, y0+(y1-y0)*.72
        out += path(f'M{tx+nx*.55:.1f} {ty+ny*.55:.1f} Q{mx+(x1-mx)*.7+nx*.3:.1f} {my+(y1-my)*.7+ny*.3:.1f} {x1:.1f} {y1:.1f} Q{mx+(x1-mx)*.7-nx*.3:.1f} {my+(y1-my)*.7-ny*.3:.1f} {tx-nx*.55:.1f} {ty-ny*.55:.1f} Z', tip, 'none', 0)
    return out + stroke(f'M{x0:.1f} {y0:.1f} L{x0+(x1-x0)*.8:.1f} {y0+(y1-y0)*.8:.1f}', dk(fill, .45), 1.0, .9)

def raptor(ph=0.0, seed=2, c='#c4823a'):
    a = Art(seed); dark = '#47230f'; red = '#b83a22'
    for s in (-1, 1):
        step = s*30*math.sin(ph); fx = (348 if s < 0 else 246) + step
        a.limb([(270, 200+s*24, 24), ((312 if s < 0 else 240)+step*.4, 200+s*68, 13), ((282 if s < 0 else 212)+step*.7, 200+s*92, 8), (fx-12, 200+s*104, 8)], c, 60, toes=2, tang=s*14, L=24, W=5)
        a.claw(fx-12, 200+s*92, -s*22, 34, 8)
    # ocasní vějíř
    for k in range(-4, 5):
        a.add(feather(108, 200+k*2, 18+abs(k)*9, 200+k*17-22, 15, dk(c, .25), dark))
    tail = [(52, 182, 4), (100, 196, 8), (150, 208, 12), (200, 204, 20), (240, 200, 30)]
    body = tail + [(285, 200, 38), (330, 200, 32), (362, 194, 18), (394, 188, 16), (426, 192, 17)]
    st = ''.join(a.stripe(body, i, dark, w, -12) for i, w in ((1, 8), (2, 9), (3, 11), (4, 13), (5, 14), (6, 12), (7, 8), (8, 8)))
    st += ''.join(a.stripe([(q[0]+21, q[1], q[2]) for q in body], i, dark, 6, -12) for i in (1, 2, 3, 4, 5))
    a.volume(outline(body), c, (50, 160, 445, 245), 300, 4.0, st, edge=22)
    # paže jako křídla
    for s in (-1, 1):
        for i in range(8):
            t = i/7
            bx, by = 318 + 58*t, 200 + s*(34 + 36*math.sin(t*2.2))
            a.add(feather(bx, by, bx - 74 + 16*t, by + s*(34 - 8*t), 17, mix(c, red, .35), dark))
        a.limb([(322, 200+s*24, 13), (342, 200+s*60, 9), (380, 200+s*66, 6.5), (402, 200+s*58, 5)], c, 22)
        for d in (-22, 6, 34):
            a.claw(403, 200+s*58, s*d, 21, 4.4)
    # límec a chochol
    for i in range(11):
        t = i/10 - .5
        a.add(feather(412, 188+t*14, 352+abs(t)*26, 188+t*74, 12, red, dark))
    head = [(406, 172), (432, 166), (458, 176), (500, 181), (536, 186), (546, 194), (534, 202), (500, 205), (458, 210), (432, 218), (406, 212), (398, 192)]
    a.volume(smooth(head), lt(c, .06), (398, 166, 546, 218), 80, 3.4, stroke('M414 192 Q470 192 540 193', dark, 9, .7), edge=14)
    for s in (-1, 1):
        for i in range(8):
            x = 466 + i*9.5
            y = 192 + s*(15 - i*1.2)
            a.add(path(f'M{x-3:.1f} {y:.1f} L{x+1:.1f} {y+s*9:.1f} L{x+4:.1f} {y:.1f} Z', '#f6ecd2', O, .9))
    a.eye(446, 180, 5.4, '#ffd21f', brow=red, side=1); a.eye(446, 204, 5.4, '#ffd21f', brow=red, side=-1)
    a.add(ell(532, 188, 3.4, 2, '#1a0c07') + ell(532, 199, 3.4, 2, '#1a0c07'))
    for k, (x, l) in enumerate(((424, 46), (414, 58), (404, 46))):
        a.add(feather(x, 192, x-l, 188+(k-1)*9, 11, red, '#f0b43a'))
    return a

# ---------------- MALÍ (compsognathus) ----------------
def compy(ph=0.0):
    a = Art(11); c = '#93a83c'; dark = '#3f4c14'
    for s in (-1, 1):
        lead = (34 if s < 0 else -38) + s*26*math.sin(ph)
        a.limb([(290, 200+s*18, 19), (292+lead, 200+s*66, 11), (268+lead, 200+s*94, 6), (298+lead, 200+s*104, 6)], c, 40, toes=3, tang=s*8, L=20, W=4)
        a.limb([(356, 200+s*16, 7), (368, 200+s*44, 5), (394, 200+s*48, 4)], c, 8)
        for d in (-18, 22):
            a.claw(395, 200+s*48, s*d, 14, 3)
    spine = [(20, 236, 1), (74, 214, 4), (136, 190, 8), (202, 192, 13), (252, 200, 22), (296, 200, 30), (344, 200, 23), (384, 196, 10), (430, 188, 9), (466, 192, 10)]
    spots = ''.join(ell(a.rng.uniform(150, 380), a.rng.uniform(176, 224), a.rng.uniform(3, 7), a.rng.uniform(3, 6), dark, .75) for _ in range(60))
    spots += stroke(smooth([(q[0], q[1]) for q in spine], False), dark, 7, .7)
    a.volume(outline(spine), c, (20, 165, 470, 240), 150, 3.6, spots, edge=18)
    head = [(456, 180), (480, 176), (500, 184), (532, 188), (544, 196), (532, 204), (500, 206), (480, 212), (456, 206)]
    a.volume(smooth(head), lt(c, .08), (454, 174, 546, 214), 30, 2.8, stroke('M464 196 L536 196', dark, 6, .7), edge=10)
    a.eye(480, 184, 4.6, '#ffd21f'); a.eye(480, 206, 4.6, '#ffd21f')
    return a

# ---------------- T-REX (varianta B) ----------------
def trex(ph=0.0, c='#4d4a45', dark='#1f1b18', head_c='#5a524a', crest='#b3341f', mouth=15, stripes='back', seed=9):
    a = Art(seed); Y = 260
    # ocas: silný u kořene, do špičky
    tail = [(10, Y+44, 2), (62, Y+30, 12), (118, Y+10, 24), (178, Y, 40), (236, Y, 62)]
    # nohy: obří stehna a chodidla se třemi prsty dopředu
    for s in (-1, 1):
        lead = (30 if s < 0 else -26) + s*28*math.sin(ph)
        a.limb([(266, Y+s*52, 54), (300+lead, Y+s*116, 34), (262+lead, Y+s*148, 20), (304+lead, Y+s*152, 19)], c, 170, toes=3, tang=s*6, L=40, W=10)
    body = tail + [(292, Y, 82), (350, Y, 76), (398, Y, 56), (436, Y, 52)]
    st = ''
    if stripes == 'bars':
        st += ''.join(a.stripe(body, i, dark, w, -16) for i, w in ((1, 8), (2, 14), (3, 20), (4, 28), (5, 32), (6, 28), (7, 20)))
        st += ''.join(a.stripe([(q[0]+30, q[1], q[2]) for q in body], i, dark, 11, -16) for i in (1, 2, 3, 4, 5, 6))
    else:
        st += stroke(smooth([(q[0], q[1]) for q in body], False), dark, 46, .85)
        st += ''.join(ell(a.rng.uniform(80, 420), a.rng.uniform(Y-70, Y+70), a.rng.uniform(5, 13), a.rng.uniform(4, 9), dark, .7) for _ in range(90))
    a.volume(outline(body), c, (10, Y-90, 460, Y+90), 800, 5.6, st, edge=42, sw=4.2)
    # malinké ručky se dvěma drápy
    for s in (-1, 1):
        a.limb([(392, Y+s*56, 12), (414, Y+s*80, 8.5), (436, Y+s*76, 6)], c, 14)
        for d in (-8, 26):
            a.claw(438, Y+s*76, s*d, 18, 4.6)
    # hřbet: kostěné hrboly
    for i in range(20):
        x = 90 + i*16.5
        r = 3.5 + 7.5*math.sin(math.pi*min(i/20*.85+.1, 1))
        yy = Y + max(0, (178-x))*.25
        a.add(path(f'M{x-r:.1f} {yy:.1f} L{x+r*.2:.1f} {yy-r*.66:.1f} L{x+r*1.2:.1f} {yy:.1f} L{x+r*.2:.1f} {yy+r*.66:.1f} Z', crest or lt(c, .2), O, 1.8))
    # spodní čelist vykukuje (u otevřené tlamy víc)
    m = mouth
    for s in (-1, 1):
        jaw = [(486, Y+s*56), (560, Y+s*(46+m)), (636, Y+s*(32+m*1.2)), (656, Y+s*(12+m*.6)), (600, Y+s*8), (500, Y+s*20)]
        a.add(path(smooth(jaw), '#8a2019', O, 3.6))
    # zuby po obou stranách čumáku
    for s in (-1, 1):
        for i in range(10):
            x = 528 + i*13.4
            y = Y + s*(48 - max(i-1, 0)*2.1)
            L = 27 - (i % 3)*6 - max(i-6, 0)*3
            a.add(path(f'M{x-6.5:.1f} {y-s*8:.1f} L{x+4:.1f} {y+s*L*.7:.1f} L{x+8:.1f} {y-s*8:.1f} Z', '#f8eed4', O, 1.6))
    # mohutná hlava: široké spánky, tupý čumák
    head = [(424, Y-38), (446, Y-66), (488, Y-72), (516, Y-52), (548, Y-44), (600, Y-40), (646, Y-32), (668, Y-14),
            (668, Y+14), (646, Y+32), (600, Y+40), (548, Y+44), (516, Y+52), (488, Y+72), (446, Y+66), (424, Y+38), (416, Y)]
    mid = stroke(f'M440 {Y} L655 {Y}', dk(head_c, .45), 20, .55)
    mid += ''.join(stroke(f'M{520+i*22} {Y-11} q11 11 0 22', dk(head_c, .45), 4, .75) for i in range(6))
    for s in (-1, 1):
        mid += ell(462, Y+s*36, 30, 22, dk(head_c, .3), .8, rot=s*20) + ell(468, Y+s*36, 17, 12, dk(head_c, .42), .8, rot=s*20)
    a.volume(smooth(head), head_c, (416, Y-76, 670, Y+76), 320, 4.4, mid, edge=30, sw=4.2)
    for s in (-1, 1):
        # nadočnicové rohy a oči
        a.eye(512, Y+s*33, 8.5, brow=crest or dk(head_c, .35), side=-s)
        a.add(ell(646, Y+s*15, 8.5, 5, '#1a0c07', 1, 1.6, rot=s*25))
        a.add(stroke(f'M532 {Y+s*33} Q580 {Y+s*27} 632 {Y+s*25}', dk(head_c, .5), 5, .85))
        a.add(stroke(f'M430 {Y+s*28} q22 {s*10} 40 {s*34}', dk(head_c, .45), 4, .75))
        for k in range(5):
            x = 535 + k*22
            y = Y + s*(30 - k*2.2)
            a.add(path(f'M{x-6} {y} L{x} {y-s*7} L{x+7} {y} L{x} {y+s*4} Z', lt(head_c, .18), O, 1.3))
    return a

# ---------------- PTERODAKTYL, PARASAUROLOPHUS, DILOPHOSAURUS ----------------
Y = 200

def P(pts, fill, sw=3.0, extra=''):
    return path(smooth(pts), fill, O, sw, extra)

def ptero(ph=0.0):
    f = 0.81 + 0.19*math.cos(ph)
    a = Art(3); c = '#a9714a'; skin = '#c9925f'
    for s in (-1, 1):
        S = lambda q: [(x, Y + s*(y if y < 40 else 40 + (y-40)*f)) for x, y in q]
        F = lambda y: y if y < 40 else 40 + (y-40)*f
        wing = S([(318, 16), (352, 92), (372, 150), (318, 232), (262, 290), (262, 210), (232, 228), (228, 160), (188, 162), (210, 96), (176, 74), (214, 18)])
        a.volume(smooth(wing), skin, (170, Y-295, 380, Y+295), 90, 3.0, edge=22)
        for x, y in ((262, 284), (232, 224), (190, 160), (178, 76)):
            a.add(stroke(f'M340 {Y+s*F(96)} Q{(340+x)/2+14} {Y+s*F((96+y)/2)} {x} {Y+s*F(y)}', dk(skin, .4), 2.6, .7))
        a.limb([(310, Y+s*14, 14), (362, Y+s*F(92), 9), (372, Y+s*F(150), 7), (264, Y+s*F(286), 2.5)], dk(c, .05), 10)
        for d in (-30, 6, 40):
            a.claw(372, Y+s*F(150), d*s, 20, 3.6)
        a.limb([(232, Y+s*12, 10), (180, Y+s*34, 6), (146, Y+s*40, 4)], dk(c, .12), 6)
        for d in (160, 190):
            a.claw(146, Y+s*40, d*s, 14, 2.6)
    body = [(196, Y, 4), (222, Y, 20), (262, Y, 30), (308, Y, 32), (346, Y, 20), (380, Y, 12), (408, Y, 14)]
    a.volume(outline(body), c, (194, Y-36, 412, Y+36), 110, 3.4, stroke(f'M210 {Y} L400 {Y}', '#6a3f24', 9, .6), edge=14)
    a.add(P([(418, Y-9), (366, Y-6), (318, Y), (366, Y+6), (418, Y+9)], '#c8402a', 2.6))
    head = [(402, Y-18), (428, Y-22), (452, Y-13), (540, Y-4), (562, Y), (540, Y+4), (452, Y+13), (428, Y+22), (402, Y+18)]
    a.volume(smooth(head), '#d9a24a', (400, Y-24, 564, Y+24), 26, 2.6, stroke(f'M446 {Y} L556 {Y}', '#8a5a1e', 3, .8), edge=8)
    a.eye(424, Y-13, 4.6, '#ffd21f'); a.eye(424, Y+13, 4.6, '#ffd21f')
    return a

def para(ph=0.0):
    k = math.sin(ph)
    a = Art(14); c = '#7f9a4c'; dark = '#3d5220'
    for s in (-1, 1):
        a.limb([(234, Y+s*34, 32), (268+s*20+s*k*16, Y+s*88, 19), (240+s*22+s*k*26, Y+s*112, 12), (270+s*22+s*k*28, Y+s*116, 11)], c, 70, toes=3, tang=s*8, L=18, W=5)
        a.limb([(354, Y+s*28, 13), (380-s*k*10, Y+s*66, 9), (404-s*k*20, Y+s*70, 7)], c, 16)
        a.claw(408-s*k*20, Y+s*70, s*8, 14, 5)
    body = [(6, Y+40, 2), (60, Y+24, 14), (126, Y+6, 26), (192, Y, 44), (258, Y, 58), (324, Y, 48), (372, Y, 26), (410, Y, 17), (442, Y, 20)]
    a.volume(outline(body), c, (4, Y-62, 446, Y+62), 340, 4.6, stroke(smooth([(q[0], q[1]) for q in body], False), '#d9b84a', 16, .9)
             + ''.join(a.stripe(body, i, dark, 9, -12) for i in (2, 3, 4, 5)), edge=28)
    head = [(428, Y-25), (464, Y-27), (492, Y-14), (526, Y-17), (548, Y-9), (548, Y+9), (526, Y+17), (492, Y+14), (464, Y+27), (428, Y+25)]
    a.volume(smooth(head), lt(c, .08), (426, Y-29, 552, Y+29), 40, 3.2, edge=10)
    a.add(P([(518, Y-15), (546, Y-10), (550, Y), (546, Y+10), (518, Y+15), (526, Y)], '#d9a24a', 2.4))
    crest = [(480, Y-10), (430, Y-14), (376, Y-24), (322, Y-44), (306, Y-34), (316, Y-20), (368, Y-4), (428, Y+9), (480, Y+10)]
    a.add(P(crest, '#e0642c', 3.6))
    a.add(stroke(f'M478 {Y-2} Q396 {Y-4} 318 {Y-34}', '#f6b060', 6, .95) + stroke(f'M470 {Y+6} Q392 {Y+2} 326 {Y-24}', '#8a2c10', 3, .8))
    for s in (-1, 1):
        a.eye(476, Y+s*19, 4.8, '#ffd21f')
        a.add(ell(536, Y+s*7, 3, 2, '#1a0c07'))
    return a

def dilo(ph=0.0):
    k = math.sin(ph)
    a = Art(16); c = '#c9a93c'; dark = '#3a2a10'
    for s in (-1, 1):
        a.limb([(250, Y+s*24, 24), (288+s*18+s*k*16, Y+s*72, 14), (258+s*20+s*k*26, Y+s*96, 8), (290+s*20+s*k*28, Y+s*102, 8)], c, 50, toes=3, tang=s*10, L=22, W=5)
        a.limb([(330, Y+s*20, 10), (348-s*k*8, Y+s*48, 7), (376-s*k*16, Y+s*50, 5)], c, 10)
        for d in (-18, 24):
            a.claw(377-s*k*16, Y+s*50, s*d, 17, 3.6)
    body = [(8, Y-46, 2), (58, Y-22, 8), (120, Y+4, 13), (184, Y, 24), (244, Y, 36), (300, Y, 30), (342, Y, 16), (382, Y, 13), (420, Y, 16)]
    spots = ''.join(ell(a.rng.uniform(60, 330), a.rng.uniform(Y-32, Y+32), a.rng.uniform(5, 9), a.rng.uniform(4, 7), dark, .85) for _ in range(46))
    a.volume(outline(body), c, (6, Y-52, 424, Y+40), 220, 3.8, spots, edge=20)
    frill = [(418, Y-18), (396, Y-72), (426, Y-58), (444, Y-84), (458, Y-54), (492, Y-66), (466, Y-16), (466, Y+16), (492, Y+66), (458, Y+54), (444, Y+84), (426, Y+58), (396, Y+72), (418, Y+18)]
    a.add(path('M' + ' L'.join(f'{x} {y}' for x, y in frill) + ' Z', '#d8402a', O, 3.4))
    for s in (-1, 1):
        for x, y in ((398, 68), (444, 78), (489, 62)):
            a.add(stroke(f'M440 {Y+s*16} L{x} {Y+s*y}', '#f6b03a', 4, .95))
    head = [(424, Y-24), (458, Y-28), (492, Y-16), (530, Y-10), (548, Y), (530, Y+10), (492, Y+16), (458, Y+28), (424, Y+24)]
    a.volume(smooth(head), lt(c, .1), (420, Y-30, 552, Y+30), 40, 3.0, edge=10)
    for s in (-1, 1):
        a.add(P([(444, Y+s*9), (466, Y+s*21), (494, Y+s*16), (520, Y+s*5), (482, Y+s*6)], '#e8582a', 2.6))
        a.eye(470, Y+s*24, 4.6, '#ffd21f')
    return a

# ---------- zápis ----------
def wrap(x0, y0, side, defs, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{side:.0f}" height="{side:.0f}" viewBox="{x0:.1f} {y0:.1f} {side:.1f} {side:.1f}">'
            f'<defs>{defs}</defs>{body}</svg>')


def cross(x, y, r, w):
    return (f'<path d="M{x - r} {y - r} L{x + r} {y + r} M{x + r} {y - r} L{x - r} {y + r}" stroke="#120c08" '
            f'stroke-width="{w}" stroke-linecap="round" fill="none"/>')


def skull(cx, cy, w, horns=False):
    """Lebka široká w se středem (cx, cy)."""
    k = w / 40.0
    o = f'<g transform="translate({cx} {cy}) scale({k})">'
    if horns:
        o += '<path d="M-4 -12 Q8 -22 20 -18 Q10 -16 4 -8 Z M-4 12 Q8 22 20 18 Q10 16 4 8 Z" fill="#efe6cf" stroke="#241a12" stroke-width="1.6"/>'
    o += ('<path d="M-18 -10 Q-8 -17 4 -10 Q16 -8 20 -3 Q23 0 20 3 Q16 8 4 10 Q-8 17 -18 10 Q-22 0 -18 -10 Z" fill="#e8dfc6" stroke="#241a12" stroke-width="2"/>'
          '<ellipse cx="-6" cy="-6" rx="4.6" ry="4" fill="#241a12"/><ellipse cx="-6" cy="6" rx="4.6" ry="4" fill="#241a12"/>'
          '<ellipse cx="14" cy="-2" rx="2" ry="1.3" fill="#241a12"/><ellipse cx="14" cy="2" rx="2" ry="1.3" fill="#241a12"/></g>')
    return o


def write(name, frames, box, eyes, px, horns=False):
    """frames = 4× (defs, tělo); box = (x0, y0, strana); px = velikost ve hře (poloměr × 3,7)."""
    out = pathlib.Path('kresby')
    x0, y0, side = box
    for i, (defs, body) in enumerate(frames):
        (out / f'{name}_{i}.svg').write_text(wrap(x0, y0, side, defs, body))
    defs, body = frames[0]
    (out / f'{name}.svg').write_text(wrap(x0, y0, side, defs, body))
    dead = f'<g opacity="0.82">{body}</g>' + ''.join(cross(x, y, r, r * 0.6) for x, y, r in eyes)
    (out / f'{name}_dead.svg').write_text(wrap(x0, y0, side, defs, dead))
    bone = min(px * 0.6, 62.0) / (px * 0.75) * side
    (out / f'{name}_skull.svg').write_text(wrap(x0, y0, side, '', skull(x0 + side / 2, y0 + side / 2, bone, horns)))


def parts(a):
    return ''.join(a.defs), ''.join(a.body)


PHASES = [i * math.pi / 2 for i in range(4)]
pathlib.Path('kresby').mkdir(exist_ok=True)
write('compsognathus', [parts(compy(p)) for p in PHASES], (13, -70, 540), [(480, 184, 7), (480, 206, 7)], 59)
write('velociraptor', [parts(raptor(p)) for p in PHASES], (10, -80, 560), [(446, 180, 8), (446, 204, 8)], 118)
write('tyrannosaurus', [parts(trex(p)) for p in PHASES], (0, -70, 670), [(512, 227, 9), (512, 293, 9)], 270)
write('brachiosaurus', [parts(brachio(p)) for p in PHASES], (-4, -150, 700), [(650, 186, 6), (648, 208, 6)], 352)
write('pterodaktyl', [parts(ptero(p)) for p in PHASES], (110, -110, 620), [(424, 187, 6), (424, 213, 6)], 126)
write('parasaurolophus', [parts(para(p)) for p in PHASES], (-4, -80, 560), [(476, 181, 7), (476, 219, 7)], 170)
write('dilophosaurus', [parts(dilo(p)) for p in PHASES], (-20, -112, 624), [(470, 176, 7), (470, 224, 7)], 141)
four = four_legged()
for name, fn, eyes, horns in (('triceratops', four['triceratops'], [(50.6, 27.4, 1.6), (50.6, 36.6, 1.6)], True),
                              ('stegosaurus', four['stego'], [(52, 29.6, 1.4), (52, 34.4, 1.4)], False)):
    frames = []
    for p in PHASES:
        s, body = fn(p)
        frames.append((''.join(s.defs.values()), body))
    write(name, frames, (-3, -3, 70), eyes, 192, horns)
