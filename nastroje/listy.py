"""Složí všechny kresby (kresby/*.svg) do jednoho obrázku art/list.png a zapíše, kde co leží (scripts/listy.gd).

Jeden obrázek = grafika v telefonu kreslí všechno v jedné dávce a nic se nenačítá až uprostřed hry.
Každá kresba se ořízne na to, co je na ní opravdu vidět; hra o ořezu neví, velikost zůstává původní.
"""
import concurrent.futures
import io
import pathlib
import re
import sys

import cairosvg
from PIL import Image

# Kolik bodů listu připadá na jeden bod hry (telefon s 1080 řádky zvětšuje 1,5×).
K = 1.6
GAP = 2
WIDTH = 4096


def number(path, key, default):
    found = re.search(rf'^{key} = ([\d.]+)', pathlib.Path(path).read_text(), re.M)
    return float(found.group(1)) if found else default


def sizes():
    """Jméno -> jak široká se kresba ve hře ukazuje (v bodech hry)."""
    out = {}
    for f in pathlib.Path('data/units').glob('*.tres'):
        size = number(f, 'draw_size', 84.0)
        for suffix in ['', '_load', '_throw'] + [f'_{k}{i}' for k in 'ab' for i in range(4)]:
            out[f.stem + suffix] = size
        out[f.stem + '_shadow'] = out[f.stem + '_throw_shadow'] = size * 0.5
    for f in pathlib.Path('data/enemies').glob('*.tres'):
        size = number(f, 'radius', 16.0) * 3.7
        for suffix in ['', '_dead'] + [f'_{i}' for i in range(12)] + [f'_zuri{i}' for i in range(5)] + [f'_ponor{i}' for i in range(6)] + [f'_kous{i}' for i in range(3)]:
            out[f.stem + suffix] = size
        out[f.stem + '_skull'] = size * 0.75
    for f in pathlib.Path('data/traps').glob('*.tres'):
        out[f.stem] = out[f.stem + '_2'] = out[f.stem + '_3'] = 64
    out.update({'camp': 96, 'rock': 70, 'berry': 58, 'stump': 56, 'sapling': 86,
                'log': 72, 'branches': 70, 'trunk': 156, 'sawmill': 190, 'house': 190, 'lodge': 190, 'townhall': 270, 'farm': 225,
                'pig': 45, 'cow': 58, 'cow_graze': 58, 'hen_white': 30, 'hen_brown': 30, 'hen_black': 30, 'chick': 18})
    for name in ('tree', 'tree2', 'birch', 'palm', 'jungle', 'acacia', 'baobab', 'pine_snow', 'drytree'):
        for suffix in ('', '_b', '_c'):
            out[name + suffix] = out[name + suffix + '_down'] = 168
    for name, size in (('rock', 70), ('redrock', 78), ('sandstone', 74), ('pebbles', 40), ('ore', 70), ('mountain', 170), ('cactus', 90),
                       ('berry', 58), ('berry_half', 58), ('berry_empty', 58)):
        for suffix in ('_b', '_c'):
            out[name + suffix] = size
    out.update({'kamen_a': 70, 'kamen_b': 70, 'kamen_c': 70, 'kamen_lezici': 76})
    out.update({'krok_hlava': 150, 'krok_celist': 150, 'chmyri': 96, 'chmyri_b': 96})
    out.update({'deco_tall': 56, 'deco_reed': 64, 'deco_lily': 34, 'deco_log': 80, 'deco_fern': 60})
    out.update({'cactus': 90, 'pavucina_1': 96, 'pavucina_2': 96, 'pavucina_3': 96, 'strasidlo_1': 104, 'strasidlo_2': 104, 'strasidlo_3': 104,
                'hrob_1': 72, 'hrob_2': 72, 'houby': 56, 'lebky': 58, 'redrock': 78, 'ore': 70, 'mountain': 170, 'tent': 170, 'berry_half': 58, 'berry_empty': 58, 'bio_blob': 64})
    out.update({'library': 190, 'tar': 80, 'poison': 62, 'sandstone': 74, 'skull_man': 36, 'skull_beast': 70, 'skull_horns': 80, 'mine': 190, 'quarry': 190, 'carver': 190, 'pebbles': 40, 'stick': 54, 'stoneraw': 30, 'stoneblock': 34, 'scarecrow': 80})
    for kind in ('sawmill', 'house', 'lodge', 'quarry', 'carver', 'townhall', 'library'):
        for n in range(1, 6):
            out[f'st_{kind}_{n}'] = 270 if kind == 'townhall' else 190
    out.update({'cave': 210, 'volcano': 270, 'tunnel': 200, 'bones': 92, 'cycad': 100, 'fern': 80, 'geyser': 80})
    for tool in ('axe', 'pick'):
        for f in range(3):
            out[f'dig_{tool}_{f}'] = 76
    for kind, size in ANIMALS.items():
        for f in range(3):
            out[f'an_{kind}_{f}'] = size
    return out


# Jak široká je kresba zvířete v osadě (stejná čísla jako v scripts/zver.gd).
ANIMALS = {'jelen': 84, 'divocak': 74, 'vlk': 70, 'kun': 96, 'bizon': 108, 'opice': 58, 'krokodyl': 100, 'tygr': 98, 'zebra': 94,
           'antilopa': 80, 'slon': 146, 'lev': 98, 'velbloud': 112, 'gazela': 70, 'had': 56, 'los': 116, 'medved': 108, 'sob': 88,
           'pizmon': 94, 'ledni_medved': 116}


def shown(name, table, width):
    if name in table:
        return table[name]
    for prefix, size in (('field_', 225), ('stf_', 225), ('deer_', 64), ('ico_', 56)):
        if name.startswith(prefix):
            return size
    if name.startswith('fx_'):
        return width / K
    return 100  # lidé


def draw(job):
    path, size = job
    svg = path.read_text()
    x, y, w, h = (float(v) for v in re.search(r'viewBox="([^"]+)"', svg).group(1).split())
    # Obři se kreslí v menším rozlišení, ať se vejdou do listu (jsou velcí i tak).
    big = path.stem.split('_')[0] in ('stegosaurus', 'triceratops', 'brachiosaurus', 'tyrannosaurus', 'had')
    scale = size * (1.1 if big else K) / w
    # Kreslí se s okrajem, ať se nic neuřízne (sekera nad hlavou, kly).
    pad = 0.0 if path.stem.startswith('fx_') else w * 0.3
    head = re.sub(r'width="[^"]+" height="[^"]+" viewBox="[^"]+"', f'viewBox="{x - pad} {y - pad} {w + 2 * pad} {h + 2 * pad}"', svg, count=1)
    full = (round((w + 2 * pad) * scale), round((h + 2 * pad) * scale))
    image = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=head.encode(), output_width=full[0], output_height=full[1]))).convert('RGBA')
    # Neviditelné zbytky se nepočítají.
    box = image.getchannel('A').point(lambda a: 255 if a > 3 else 0).getbbox()
    crop = image.crop(box)
    return path.stem, crop, (box[0] - round(pad * scale), box[1] - round(pad * scale)), (round(w * scale), round(h * scale))


def pack(items):
    """Police: od nejvyšších, vždy do nejnižšího volného místa (skyline)."""
    sky = [(0, 0, WIDTH)]  # x, y, šířka
    places = {}
    for name, image, *_ in sorted(items, key=lambda item: (-item[1].height, -item[1].width, item[0])):
        w, h = image.width + GAP, image.height + GAP
        best = None
        for i, (x, _, _) in enumerate(sky):
            if x + w > WIDTH:
                continue
            top, left, j = 0, w, i
            while left > 0:
                top = max(top, sky[j][1])
                left -= sky[j][2]
                j += 1
            if best is None or top < best[0]:
                best = (top, x)
        top, x = best
        places[name] = (x, top)
        fresh = [(x, top + h, w)]
        for sx, sy, sw in sky:
            if sx + sw <= x or sx >= x + w:
                fresh.append((sx, sy, sw))
                continue
            if sx < x:
                fresh.append((sx, sy, x - sx))
            if sx + sw > x + w:
                fresh.append((x + w, sy, sx + sw - x - w))
        sky = sorted(fresh)
    return places, max(y for _, y, _ in sky)


def main():
    table = sizes()
    jobs = []
    for path in sorted(pathlib.Path('kresby').glob('*.svg')):
        width = float(re.search(r'viewBox="\S+ \S+ (\S+)', path.read_text()).group(1))
        jobs.append((path, shown(path.stem, table, width)))
    with concurrent.futures.ProcessPoolExecutor() as pool:
        items = list(pool.map(draw, jobs, chunksize=8))
    # Dva listy: pole a stavby polí mají vlastní, na jeden by se všechno nevešlo.
    # Třetí list mají stromy.
    trees = ('tree', 'birch', 'palm', 'jungle', 'acacia', 'baobab', 'pine_snow', 'drytree')
    # Čtvrtý list mají šaty profesí.
    jobs_art = re.compile(r'(miner|woodcarver|hunter|herder|farmer)(_|$)|_(miner|woodcarver|hunter|herder|farmer|worker|builder|gatherer|builder_woman)_(w)?\d+$')
    # Pátý list mají zvířata z osady na bojišti a bossové.
    beasts = re.compile(r'(krok_hlava|krok_celist|chmyri|chmyri_b|dingo|hyena|zirafa|slon|nosorozec|marabu|jelen|los|sob|zebra|krokodyl|lev|bizon|tygr|pizmon|turtle_[abc](_bare)?|kostlivec|zombivlk|pavoucek|vdova|sklipkan|snek|cerv|svab|netopyr|upir|komar|smrtak|smrtihlav|had|lisaj|larva|srsen|zombie|strasidlo_[123]|hrob_[12]|houby|lebky)(_\d|_zuri\d|_dead|_skull)?$')
    # Šestý list mají zvířata Brodu.
    brod = re.compile(r'((vydra|tapir|pakun|buvol|rak|varan|ropucha|aligator|cap|plamenak|obri_orel)(_\d|_dead|_skull|_kous\d)?|(hippo|krokodyl)_ponor\d|stary_hroch_(\d|predek|zadek)|volavka_(\d|sed))$')
    sheet_of = lambda item: 5 if brod.match(item[0]) else 4 if beasts.match(item[0]) else 2 if item[0].startswith(trees) else 1 if item[0].startswith(('field', 'farm', 'stf_', 'cow')) else 3 if jobs_art.search(item[0]) else 0
    lines = []
    for page, part in enumerate([i for i in items if sheet_of(i) == n] for n in range(6)):
        places, height = pack(part)
        height = (height + 3) // 4 * 4
        sheet = Image.new('RGBA', (WIDTH, height))
        for name, image, offset, full in sorted(part):
            x, y = places[name]
            sheet.paste(image, (x, y))
            tail = f', {page}' if page else ''
            lines.append(f'\t"{name}": [{x}, {y}, {image.width}, {image.height}, {offset[0]}, {offset[1]}, {full[0]}, {full[1]}{tail}],')
        sheet.save(f'art/list{page + 1 if page else ""}.png')
        print(f'list {page + 1}: {len(part)} kreseb, {WIDTH}×{height}')
        if height > 4096:
            sys.exit('List je moc velký pro některé telefony (víc než 4096).')
    lines.sort()
    pathlib.Path('scripts/listy.gd').write_text(
        '## Kde v obrázku art/list.png co leží. Píše nastroje/listy.py, ručně neupravovat.\n'
        '## Jméno: [x, y, šířka, výška, posun x, posun y, celá šířka, celá výška]\n'
        'const MAP := {\n' + '\n'.join(lines) + '\n}\n')


main()
