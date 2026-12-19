"""Static checks for Dark Tower that run without Godot."""
from pathlib import Path
import json, re, sys

ROOT = Path(__file__).resolve().parents[1]
errors = []

def check(cond, msg):
    if not cond:
        errors.append(msg)

project = (ROOT / 'project.godot').read_text()
scene = (ROOT / 'scenes/main.tscn').read_text()
art = (ROOT / 'scripts/art.gd').read_text()
game = (ROOT / 'scripts/game_state.gd').read_text()
rooms = json.loads((ROOT / 'data/rooms.json').read_text())

check('config/name="Dark Tower"' in project, 'Project name must be Dark Tower')
check((ROOT / 'scenes/main.tscn').exists(), 'Main scene missing')
check('Game="*res://scripts/game_state.gd"' in project, 'Game autoload missing')
check('window/handheld/orientation=1' in project, 'Game must be portrait')
check('run/main_scene="res://scenes/boot.tscn"' in project, 'Loading screen must be the entry scene')
import re as _re
for gd in (ROOT / 'scripts').glob('*.gd'):
    txt = gd.read_text()
    for word in ('Bangun', 'emas', 'Lantai', 'Ketuk', 'Pecahan', 'Kembali', 'Tutup'):
        check(f'"{word}' not in txt and f' {word} ' not in txt, f'{gd.name}: Indonesian UI text found ({word}); the game is English')
for path in re.findall(r'path="(res://[^"]+)"', scene):
    check((ROOT / path.removeprefix('res://')).exists(), f'Missing scene resource: {path}')

ids = [r['id'] for r in rooms]
check(len(ids) == len(set(ids)), 'Room ids must be unique')
check(len(rooms) >= 30, f'Expected at least 30 hand-made room types, got {len(rooms)}')
items = json.loads((ROOT / 'data/items.json').read_text())
item_ids = {i['id'] for i in items}
check(len(item_ids) == len(items), 'Item ids must be unique')
for it in items:
    check(0 <= it['rarity'] <= 4, f"{it['id']}: rarity out of range")
    if it['kind'] == 'seed':
        check(it['grows'] in item_ids, f"{it['id']}: grows unknown item")
cats = {r['cat'] for r in rooms}
check(cats == {'dwelling', 'commerce', 'leisure', 'utility', 'landmark'}, f'Unexpected categories {cats}')
painters = set(re.findall(r'^\t\t"([a-z_]+)": _', art, re.M))
for r in rooms:
    check(r['zone'] in ('above', 'below', 'any'), f"{r['id']}: bad zone")
    check(r['cost'] > 0 and r['time'] > 0, f"{r['id']}: cost/time must be positive")
    for like in r.get('likes', []):
        check(like in ids, f"{r['id']}: likes unknown room {like}")
    check(len(r['props']) > 0, f"{r['id']}: needs art props")
    for p in r['props']:
        check(p[0] in painters, f"{r['id']}: prop '{p[0]}' has no painter in art.gd")
        check(0.0 <= p[1] <= 1.0 and 0.0 <= p[2] <= 1.0, f"{r['id']}: prop coords out of range")
    check(r.get('width') in (1, 2, 3, 6), f"{r['id']}: width must be 1, 2, 3 or 6 units")
    for y in r.get('yields', []):
        check(y in item_ids, f"{r['id']}: yields unknown item {y}")
    if r['cat'] == 'landmark':
        check(r.get('unique') and r.get('width') == 6, f"{r['id']}: landmarks are unique and span the floor")
    if r['cat'] == 'utility':
        check(r['zone'] == 'below', f"{r['id']}: utilities belong underground")
designs = [json.dumps([r['wall'], r['accent'], r['props']]) for r in rooms]
check(len(designs) == len(set(designs)), 'Every room must have its own visual design')

for hook in ['AUTOSAVE_INTERVAL_SECONDS := 30.0', 'NOTIFICATION_APPLICATION_PAUSED', 'PREVIOUS_BACKUP_PATH',
             'func apply_offline', 'func trigger_emergency', 'func synergy_count', 'func utility_efficiency',
             'func upgrade_lift', 'func hire_worker', 'func repair_room', 'func craft', 'func plant',
             'func harvest_plot', 'func sell_item', 'func buy_item', 'func add_xp', 'func _fill_quests']:
    check(hook in game, f'Game logic hook missing: {hook}')

assets = [p for p in ROOT.rglob('*') if p.suffix.lower() in ('.png', '.jpg', '.ogg', '.wav', '.mp3') and 'screenshots' not in p.parts and '.godot' not in p.parts]
# generated art is allowed when it is reproducible from a generator script in tools/
generated = [p for p in assets if p.parts[-3:-1] in (('art', 'bg'), ('art', 'music'), ('art', 'icon'))]
check((ROOT / 'tools' / 'gen_backgrounds.py').exists(), 'art/bg needs tools/gen_backgrounds.py')
check((ROOT / 'tools' / 'gen_music.py').exists(), 'art/music needs tools/gen_music.py')
assets = [p for p in assets if p not in generated]
check(not assets, f'Binary assets found outside screenshots and generated art: {assets}')

if errors:
    print('STATIC AUDIT: FAIL')
    print('\n'.join('- ' + e for e in errors))
    sys.exit(1)
print('STATIC AUDIT: PASS')
print(f'Checked {len(rooms)} base rooms, {len(items)} items, {len(painters)} prop painters, scene paths and core logic hooks.')
