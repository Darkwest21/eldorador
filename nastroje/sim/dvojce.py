"""Porovná bitvy ze simulátoru a ze hry (soubory .sim a .hra ve složce) a ukáže první rozdíl.
dvojce.py SLOŽKA [podrobně]"""
import glob
import sys

folder, deep = sys.argv[1], len(sys.argv) > 2
rows = []
for path in sorted(glob.glob(folder + '/*.sim')):
    name = path.split('/')[-1][:-4]
    try:
        a, b = ([l.split('\t') for l in open(p).read().split('\n') if l] for p in (path, path[:-4] + '.hra'))
    except FileNotFoundError:
        continue
    if not b or b[-1][0] != 'K':
        continue
    bad = [r for r in b if r[0] == 'X']
    first = ''
    for kind in 'SDRH':
        x, y = ([r for r in l if r[0] == kind] for l in (a, b))
        for i, (p, q) in enumerate(zip(x, y)):
            tol = [abs(float(u) - float(v)) > (1e-3 * max(1.0, abs(float(u))) + (1 if kind != 'S' else .11)) if u.replace('.', '').replace('-', '').isdigit() and v.replace('.', '').replace('-', '').isdigit() else u != v for u, v in zip(p, q)]
            if any(tol):
                if deep or not first:
                    first += f'\n     {kind} #{i}: sim {" ".join(p[1:])} | hra {" ".join(q[1:])}'
                break
    ka, kb = a[-1], b[-1]
    food = lambda l: {int(r[2]): int(r[3]) for r in l if r[0] == 'W'}
    rows.append((name, int(ka[2]), int(kb[2]), int(ka[3]), int(kb[3]), int(ka[4]), int(kb[4]), food(a), food(b)))
    same = ka[1:] == kb[1:]
    print(f'{"STEJNE" if same else "JINAK "} {name}: vlna {ka[2]}/{kb[2]} životy {ka[3]}/{kb[3]} výhra {ka[4]}/{kb[4]} snímek {ka[1]}/{kb[1]}' + (f' neprovedeno {len(bad)}' if bad else '') + ('' if same and not deep else first))
n = len(rows)
if n:
    pct = lambda s, h: 100 * (s - h) / h if h else 0
    s = lambda k: sum(r[k] for r in rows)
    print(f'\nHer {n}, úplně stejných {sum(1 for r in rows if r[1:4:2] == r[2:5:2])}. Průměr sim/hra: vlna {s(1)/n:.2f}/{s(2)/n:.2f} ({pct(s(1), s(2)):+.1f} %), zbylé životy {s(3)/n:.2f}/{s(4)/n:.2f}, výhry {100*s(5)/n:.0f}/{100*s(6)/n:.0f} %')
    # Smí se lišit nejvýš o 3 % (vlna a zbylé životy v průměru, výhry o 3 body).
    off = max(abs(pct(s(1), s(2))), 100 * abs(s(3) - s(4)) / max(s(4), n), 100 * abs(s(5) - s(6)) / n)
    print(f'Největší odchylka {off:.1f} %')
    sys.exit(off > 3)
sys.exit(1)
