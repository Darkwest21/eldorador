"""Drobné tvary: kolečko, prach, prsten, tráva, listí, třísky. Bílé se ve hře barví.
Kreslí do složky kresby/, do hry je skládá nastroje/listy.py."""
import math
import pathlib

O = '#2b1d12'


def write(name, w, h, body, defs=''):
    pathlib.Path(f'kresby/fx_{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>')


# Bílé tvary k obarvení.
write('px', 12, 12, '<rect width="12" height="12" fill="#fff"/>')
write('dot', 64, 64, '<circle cx="32" cy="32" r="32" fill="#fff"/>')
write('soft', 96, 96, '<circle cx="48" cy="48" r="48" fill="url(#g)"/>',
      '<radialGradient id="g"><stop offset="0" stop-color="#fff"/><stop offset="0.45" stop-color="#fff" stop-opacity="0.72"/>'
      '<stop offset="0.8" stop-color="#fff" stop-opacity="0.2"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>')
write('ring', 160, 160, '<circle cx="80" cy="80" r="75.5" fill="none" stroke="#fff" stroke-width="9"/>')
# Čtvrtina tenkého kruhu (dosah jednotek), celý se složí ze čtyř.
write('quarter', 256, 256, '<path d="M0 254 A254 254 0 0 0 254 0" fill="none" stroke="#fff" stroke-width="3"/>')


def arc(cx, cy, r, a, b):
    x0, y0, x1, y1 = (cx + r * math.cos(a), cy + r * math.sin(a), cx + r * math.cos(b), cy + r * math.sin(b))
    return x0, y0, x1, y1


# Šmouha za zbraní: srpek od -62° do 62°, uprostřed nejširší.
x0, y0, x1, y1 = arc(0, 80, 78, -1.08, 1.08)
write('slash', 80, 160, f'<path d="M{x0:.1f} {y0:.1f} A78 78 0 0 1 {x1:.1f} {y1:.1f} A92 92 0 0 0 {x0:.1f} {y0:.1f} Z" fill="#fff"/>')
# Obláček: tři kopečky se světlem shora.
write('puff', 64, 64, '<g fill="url(#p)"><circle cx="22" cy="38" r="17"/><circle cx="43" cy="37" r="18"/><circle cx="32" cy="23" r="18"/></g>',
      '<linearGradient id="p" gradientUnits="userSpaceOnUse" x1="0" y1="4" x2="0" y2="58"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#b9b9b9"/></linearGradient>')

# Barevné drobnosti s obrysem.
edge = f'stroke="{O}" stroke-width="2" stroke-linejoin="round"'
for i, c in enumerate(('#4f8f3c', '#6aa84a')):
    write(f'leaf{i}', 26, 18, f'<path d="M2 9 Q10 0 24 9 Q10 18 2 9 Z" fill="{c}" {edge}/><path d="M4 9 L20 9" stroke="#2f5a28" stroke-width="1.4"/>')
write('chip', 22, 14, f'<path d="M2 8 L8 2 L20 4 L18 11 L6 12 Z" fill="#e0b477" {edge}/>')
write('stone', 20, 18, f'<path d="M2 10 L6 3 L14 2 L18 9 L14 16 L5 15 Z" fill="#a7a7a0" {edge}/><path d="M7 5 L13 4 L12 8 L7 9 Z" fill="#c9c9c2"/>')
write('drop', 14, 18, f'<path d="M7 1.5 Q13 9 12 12 Q10.500 16.500 7 16.500 Q3.500 16.500 2 12 Q1 9 7 1.500 Z" fill="#5f4326" stroke="#3d2a16" stroke-width="1.600"/>'.replace('.500', '.5').replace('.600', '.6'))
# Moucha u smraďochy.
write('fly', 12, 10, '<ellipse cx="6" cy="6" rx="2.6" ry="2.2" fill="#1a1410"/><path d="M6 5 Q1 0 2 4 Z M6 5 Q11 0 10 4 Z" fill="#e8e8e0" opacity="0.8"/>')


# ---------- zem ----------
def tuft(blades, c='#3a6b2b', light='#5b9440'):
    out = ''
    for x, tip, h, w in blades:
        out += f'<path d="M{x - w} 25 Q{x + (tip - x) * 0.3:.1f} {25 - h * 0.6:.1f} {tip} {25 - h} Q{x + w + (tip - x) * 0.4:.1f} {25 - h * 0.5:.1f} {x + w} 25 Z" fill="{c}"/>'
        out += f'<path d="M{x} 24 Q{x + (tip - x) * 0.35:.1f} {25 - h * 0.55:.1f} {tip} {25 - h + 2}" stroke="{light}" stroke-width="1" fill="none"/>'
    return out


write('tuft0', 34, 26, tuft([(10, 4, 14, 2.2), (15, 13, 20, 2.4), (20, 25, 17, 2.2), (25, 31, 10, 1.8)]))
write('tuft1', 34, 26, tuft([(12, 8, 11, 2), (17, 18, 16, 2.2), (22, 28, 12, 2)]))
write('tuft2', 34, 26, tuft([(8, 3, 9, 1.8), (13, 10, 16, 2.2), (18, 19, 22, 2.4), (22, 28, 15, 2.2), (26, 32, 9, 1.8)]))


def flowers(petal, middle):
    out = ''
    for x, y, r in ((9, 9, 3.2), (22, 7, 2.8), (16, 17, 3.4)):
        out += f'<path d="M{x} {y} L{x + 0.6} {y + 8}" stroke="#4c7f36" stroke-width="1.4"/>'
        out += ''.join(f'<circle cx="{x + math.cos(a) * r * 0.85:.1f}" cy="{y + math.sin(a) * r * 0.85:.1f}" r="{r * 0.62:.1f}" fill="{petal}"/>' for a in (i * math.tau / 5 for i in range(5)))
        out += f'<circle cx="{x}" cy="{y}" r="{r * 0.5:.1f}" fill="{middle}"/>'
    return out


write('flower0', 30, 28, flowers('#f6f1df', '#e8b93c'))
write('flower1', 30, 28, flowers('#f2c94e', '#a8641e'))
write('flower2', 30, 28, flowers('#c9a7e0', '#f2e6a8'))
write('pebble0', 16, 12, '<ellipse cx="8" cy="7" rx="7" ry="4.6" fill="#8b7450"/><ellipse cx="7" cy="5.600" rx="4.6" ry="2.6" fill="#b39c74"/>'.replace('5.600', '5.6'))
write('pebble1', 12, 10, '<ellipse cx="6" cy="5.6" rx="5" ry="3.6" fill="#86704e"/><ellipse cx="5.2" cy="4.6" rx="3" ry="1.8" fill="#a8916a"/>')
# Ptáček nad osadou: křídla nahoře a dole.
write('bird0', 40, 26, f'<path d="M20 15 Q12 3 2 5 Q10 8 16 17 Q20 20 24 17 Q30 8 38 5 Q28 3 20 15 Z" fill="#4a4038" stroke="{O}" stroke-width="1.4"/>')
write('bird1', 40, 26, f'<path d="M20 13 Q12 12 3 19 Q12 16 17 18 Q20 20 23 18 Q28 16 37 19 Q28 12 20 13 Z" fill="#4a4038" stroke="{O}" stroke-width="1.4"/>')


# ---------- střely (letí doprava, hrot je na pravém kraji) ----------
def shaft(x0, x1, y, w, c='#8a5a2b'):
    return (f'<path d="M{x0} {y} L{x1} {y}" stroke="{O}" stroke-width="{w + 2.4}" stroke-linecap="round"/>'
            f'<path d="M{x0} {y} L{x1} {y}" stroke="{c}" stroke-width="{w}" stroke-linecap="round"/>'
            f'<path d="M{x0} {y - w * 0.22:.1f} L{x1} {y - w * 0.22:.1f}" stroke="#c99a62" stroke-width="{w * 0.3:.1f}" stroke-linecap="round"/>')


def tip(x, y, l, h, c='#a7a7a0'):
    return f'<path d="M{x} {y} L{x - l} {y - h} L{x - l * 0.7:.1f} {y} L{x - l} {y + h} Z" fill="{c}" stroke="{O}" stroke-width="1.8" stroke-linejoin="round"/>'


def feathers(x, y, l, h, c='#efe6cf'):
    return (f'<path d="M{x} {y} L{x + 3} {y - h} L{x + l} {y - h} L{x + l - 3} {y} L{x + l} {y + h} L{x + 3} {y + h} Z" fill="{c}" stroke="{O}" stroke-width="1.6" stroke-linejoin="round"/>'
            f'<path d="M{x + 2} {y} L{x + l} {y}" stroke="{O}" stroke-width="1.4"/>')


write('spear', 72, 18, shaft(4, 60, 9, 4) + tip(70, 9, 15, 6))
write('arrow', 52, 16, shaft(8, 42, 8, 2.4) + feathers(2, 8, 13, 4.4) + tip(51, 8, 10, 4.6))
write('bolt', 42, 16, shaft(6, 32, 8, 3.4) + feathers(2, 8, 9, 4.6, '#c8635a') + tip(41, 8, 11, 5))
write('pebble', 22, 22, f'<path d="M3 12 L6 4 L14 2.5 L20 9 L17 17 L8 19.5 Z" fill="#8f8f88" stroke="{O}" stroke-width="2.2" stroke-linejoin="round"/><path d="M7.5 6 L13.5 5 L13 9.5 L8 10.5 Z" fill="#c2c2ba"/>')
write('boulder', 56, 56, f'<path d="M4 30 L9 12 L25 3 L44 8 L53 26 L47 45 L29 53 L11 47 Z" fill="#9a9a93" stroke="{O}" stroke-width="3.6" stroke-linejoin="round"/>'
      '<path d="M13 15 L25 8 L33 18 L20 27 Z" fill="#c9c9c2"/><path d="M36 16 L45 12 L49 26 L38 30 Z" fill="#aeaea7"/><path d="M12 36 L24 34 L30 46 L15 44 Z" fill="#7d7d77"/>')
write('ball', 26, 26, f'<circle cx="13" cy="13" r="11.4" fill="#4c4a48" stroke="#14110f" stroke-width="2.6"/><circle cx="9.4" cy="9" r="3.6" fill="#9d9a95"/>')
write('bullet', 14, 14, '<circle cx="7" cy="7" r="5.4" fill="#5a5753" stroke="#14110f" stroke-width="2"/><circle cx="5.4" cy="5" r="1.8" fill="#c9c6bd"/>')
write('rocket', 66, 20, shaft(2, 46, 13, 2.6) + f'<path d="M26 4 L50 4 L50 13 L26 13 Z" fill="#c8323c" stroke="{O}" stroke-width="2.2" stroke-linejoin="round"/>'
      f'<path d="M30 4 v9 M46 4 v9" stroke="#e8c25a" stroke-width="2.4"/>' + f'<path d="M64 8.5 L50 3 L50 14 Z" fill="#d9d9d4" stroke="{O}" stroke-width="2" stroke-linejoin="round"/>')
write('dung', 24, 22, f'<path d="M3 18 Q1 13 6 12 Q5 7 10 7 Q10 2 14 3 Q13 7 17 8 Q21 10 18 13 Q23 14 21 18 Q12 21.5 3 18 Z" fill="#6b4520" stroke="{O}" stroke-width="2" stroke-linejoin="round"/><path d="M8 13.5 q4 1.6 8 -0.4" stroke="#8f6536" stroke-width="1.6" fill="none"/>')
teeth = ' '.join(f'L{16 + 14.5 * math.cos(a):.1f} {16 + 14.5 * math.sin(a):.1f} L{16 + 11.6 * math.cos(a + 0.16):.1f} {16 + 11.6 * math.sin(a + 0.16):.1f}' for a in (i * math.tau / 14 for i in range(14)))
write('blade', 32, 32, f'<path d="M30.5 16 {teeth} Z" fill="#c4c6c0" stroke="{O}" stroke-width="1.4" stroke-linejoin="round"/><circle cx="16" cy="16" r="7" fill="none" stroke="#8f918c" stroke-width="1.4"/><circle cx="16" cy="16" r="3" fill="{O}"/><path d="M16 5 L16 9" stroke="#8f918c" stroke-width="1.6"/>')
