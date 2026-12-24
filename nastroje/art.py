# Všechny obrázky v jednom stylu: ploché barvy, silný tmavý obrys, pohled lehce shora, stín dole.
import pathlib
O = '#2b1d12'
def svg(name, body, shadow=(32, 54, 20, 6)):
    cx, cy, rx, ry = shadow
    pathlib.Path(f'art/{name}.svg').write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64">'
        f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#000" opacity="0.25"/>'
        f'<g stroke="{O}" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>')
def man(tunic, hair, weapon):
    return (f'<path d="M24 46 L23 55 L29 55 L30 47 Z" fill="#6b4a2f"/><path d="M40 46 L41 55 L35 55 L34 47 Z" fill="#6b4a2f"/>'
            f'<path d="M20 30 Q32 24 44 30 L42 48 Q32 52 22 48 Z" fill="{tunic}"/>'
            f'<path d="M22 42 Q32 46 42 42" fill="none"/>'
            f'<circle cx="32" cy="19" r="11" fill="#e8b98a"/>'
            f'<path d="M21 19 Q20 6 32 7 Q45 6 43 20 Q38 12 30 14 Q25 15 21 19 Z" fill="{hair}"/>'
            f'<circle cx="28.5" cy="20" r="1.2" fill="{O}" stroke="none"/><circle cx="36" cy="20" r="1.2" fill="{O}" stroke="none"/>'
            + weapon +
            f'<circle cx="19" cy="39" r="4" fill="#e8b98a"/><circle cx="45" cy="39" r="4" fill="#e8b98a"/>')
svg('club', man('#a0522d', '#3b2414', '<path d="M44 40 L50 18 Q55 8 60 13 Q62 20 55 24 L48 41 Z" fill="#8a5a2b"/>'))
svg('stone', man('#4f7a9a', '#c98a2e', '<path d="M45 34 L46 26 L54 23 L59 29 L55 35 Z" fill="#9a9a96"/>'))
svg('sling', man('#5f7f4a', '#7a3d1e',
    '<path d="M45 39 Q50 18 56 14 M45 39 Q58 26 56 14" fill="none"/><circle cx="56" cy="13" r="5" fill="#9a9a96"/>'))
svg('atlatl', man('#8a6a3a', '#2e2018',
    '<path d="M38 52 L57 8" fill="none" stroke="#6b4a2f" stroke-width="3.5"/><path d="M55 9 L60 2 L61 12 Z" fill="#b8b8b2"/>'
    '<path d="M45 39 L52 27" fill="none" stroke="#c9a06a" stroke-width="4"/>'))
svg('bow', man('#3f6b3f', '#c9672a',
    '<path d="M44 16 Q62 36 44 56" fill="none" stroke="#8a5a2b" stroke-width="4"/><path d="M44 16 L44 56" fill="none" stroke-width="1.2"/>'
    '<path d="M30 39 L58 39" fill="none" stroke="#c9a06a"/><path d="M57 36 L63 39 L57 42 Z" fill="#b8b8b2"/>'))
svg('crossbow', man('#6a4f7a', '#3b2414',
    '<path d="M28 37 L56 37 L56 42 L28 42 Z" fill="#8a5a2b"/><path d="M50 25 Q62 39 50 54" fill="none" stroke="#5b5b58" stroke-width="4"/>'
    '<path d="M50 25 L38 39 L50 54" fill="none" stroke-width="1.2"/>'))
svg('axe', man('#9a6b3a', '#2e2018',
    '<path d="M44 46 L55 14" fill="none" stroke="#8a5a2b" stroke-width="4"/><path d="M49 16 Q56 7 63 13 L60 25 L52 22 Z" fill="#9a9a96"/>'))
svg('spear', man('#8c4a3a', '#7a3d1e',
    '<path d="M42 56 L55 12" fill="none" stroke="#8a5a2b" stroke-width="3.5"/><path d="M52 14 L58 2 L61 16 Z" fill="#9a9a96"/>'))
svg('dagger', man('#7a3030', '#c98a2e',
    '<path d="M46 36 L53 18 L59 14 L58 22 L50 38 Z" fill="#d09a4a"/><path d="M42 34 L54 39" fill="none" stroke="#6b4a2f" stroke-width="4"/>'))
svg('sword', man('#8a2f2f', '#3b2414',
    '<path d="M45 35 L55 8 L61 3 L61 11 L51 37 Z" fill="#d8b060"/><path d="M41 33 L55 39" fill="none" stroke="#6b4a2f" stroke-width="4.5"/>'))
svg('wolf',
    '<path d="M12 34 Q4 30 5 22 Q11 28 17 30 Z" fill="#77797f"/>'
    '<path d="M18 40 L17 53 L22 53 L24 42 Z M36 42 L37 53 L42 53 L42 40 Z" fill="#5f6167"/>'
    '<ellipse cx="29" cy="36" rx="17" ry="11" fill="#8b8d94"/>'
    '<path d="M38 26 L40 14 L46 22 L52 15 L53 26 Q62 30 61 35 L52 39 Q42 41 38 34 Z" fill="#8b8d94"/>'
    '<circle cx="50" cy="28" r="1.6" fill="#ffd34d" stroke="none"/><circle cx="61" cy="34" r="1.8" fill="#2b1d12"/>')
svg('boar',
    '<path d="M16 44 L16 54 L22 54 L23 45 Z M37 45 L38 54 L44 54 L43 43 Z" fill="#4a3022"/>'
    '<path d="M8 36 Q10 20 30 21 Q44 20 50 30 L60 36 L58 44 L48 45 Q30 52 14 45 Q8 42 8 36 Z" fill="#7a5138"/>'
    '<path d="M14 26 L18 17 L22 23 L27 14 L31 22 L37 16 L39 25" fill="#4a3022"/>'
    '<path d="M42 28 L44 19 L50 28 Z" fill="#7a5138"/><ellipse cx="59" cy="40" rx="3.5" ry="4.5" fill="#d79a86"/>'
    '<path d="M51 43 Q55 49 58 42" fill="none" stroke="#f4ecd8" stroke-width="3"/>'
    '<circle cx="48" cy="34" r="1.8" fill="#2b1d12"/>', (32, 55, 24, 6))
svg('stake',
    '<ellipse cx="32" cy="47" rx="23" ry="9" fill="#7a5c3a"/>'
    + ''.join(f'<path d="M{x-5} {y} L{x} {y-24} L{x+5} {y} Z" fill="#a8753f"/><path d="M{x-2} {y-15} L{x} {y-24} L{x+2} {y-15} Z" fill="#e6c89a"/>'
              for x, y in ((21, 45), (43, 45), (32, 40), (27, 52), (39, 52))), (32, 52, 24, 7))
svg('camp',
    '<path d="M4 52 L30 10 L58 52 Z" fill="#c9a06a"/><path d="M30 10 L40 52 L58 52 Z" fill="#a97f4c"/>'
    '<path d="M20 52 L29 30 L38 52 Z" fill="#3a281a"/>'
    '<path d="M30 10 L26 3 M30 10 L35 3" fill="none" stroke="#6b4a2f" stroke-width="3"/>', (32, 53, 29, 7))
