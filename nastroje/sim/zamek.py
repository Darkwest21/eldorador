"""Ve zkušební kopii hry nahradí losování v pravidlech kostkou, která jde stejně jako v simulátoru.
zamek.py SLOŽKA_KOPIE   (nikdy ne na zdroj hry!)"""
import pathlib
import sys

P = pathlib.Path(sys.argv[1])
CELL = 'int(position.y / 64.0) * 20 + int(position.x / 64.0)'
EDITS = {
    'wave_manager.gd': [
        ('free.shuffle()', 'KOSTKA.mix(19, free)'),
        ('free.slice(0, randi_range(int(rule[0]), int(rule[1])))', 'free.slice(0, int(rule[0]) + KOSTKA.i(20, 0, int(rule[1]) - int(rule[0]) + 1))'),
        ('data.appear < 1.0 and randf() > data.appear', 'data.appear < 1.0 and KOSTKA.f(8) > data.appear'),
        ('wave > first and randf() < data.rare_chance', 'wave > first and KOSTKA.f(9) < data.rare_chance'),
        ('randf() < float(rare[guest][1])', 'KOSTKA.f(10) < float(rare[guest][1])'),
        ('queue.insert(randi() % (queue.size() + 1)', 'queue.insert(KOSTKA.i(11, 0, queue.size() + 1)', 2),
        ('groups.shuffle()', 'KOSTKA.mix(12, groups)'),
        ('picked.shuffle()', 'KOSTKA.mix(13, picked)'),
    ],
    'unit.gd': [
        ('var _look_in: float = randf() * LOOK_EVERY', 'var _look_in: float = 0.0'),
        ('var special := randf() < data.special_chance', f'var special := KOSTKA.f(2, {CELL}) < data.special_chance'),
        ('return randf() < data.skill_chance', f'return KOSTKA.f(3, {CELL}) < data.skill_chance'),
        ('near.pick_random()', f'near[KOSTKA.i(5, {CELL}, near.size())]'),
        ('Vector2(randf_range(-18, 18), randf_range(-18, 18))', f'Vector2(KOSTKA.span(6, {CELL}, -18, 18), KOSTKA.span(6, {CELL}, -18, 18))'),
        ('Vector2(randf_range(-16, 16), randf_range(-16, 16))', f'Vector2(KOSTKA.span(7, {CELL}, -16, 16), KOSTKA.span(7, {CELL}, -16, 16))'),
        ('var roll := randf()', f'var roll := KOSTKA.f(4, {CELL})'),
    ],
    'map.gd': [
        ('return "second" if randf() < 0.5', 'return "second" if KOSTKA.f(14) < 0.5'),
        ('not flying and randf() < 0.2', 'not flying and KOSTKA.f(14) < 0.2'),
        ('flooded or randf() < 0.3', 'flooded or KOSTKA.f(14) < 0.3'),
    ],
    'main.gd': [
        ('randf_range(-0.18, 0.18)', 'KOSTKA.span(15, 0, -0.18, 0.18)', 2),
        ('choices.pick_random()', 'choices[KOSTKA.i(16, 0, choices.size())]'),
        ('_lanes.shuffle()', 'KOSTKA.mix(17, _lanes)'),
    ],
}
here = pathlib.Path(__file__).parent
(P / 'kostka.gd').write_text((here / 'kostka.gd').read_text())
for name, pairs in EDITS.items():
    path = P / 'scripts' / name
    text = path.read_text()
    for old, new, *times in pairs:
        want = times[0] if times else 1
        if text.count(old) != want:
            sys.exit(f'{name}: "{old}" je tam {text.count(old)}×, čekám {want}×. Uprav zamek.py i sim.cpp.')
        text = text.replace(old, new)
    lines = text.split('\n')
    at = next(i for i, l in enumerate(lines) if l.startswith('extends'))
    lines.insert(at + 1, 'const KOSTKA := preload("res://kostka.gd")')
    path.write_text('\n'.join(lines))
print('zamceno')
