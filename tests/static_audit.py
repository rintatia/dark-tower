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
check('run/main_scene="res://scenes/main.tscn"' in project, 'Main scene missing')
check('Game="*res://scripts/game_state.gd"' in project, 'Game autoload missing')
check('window/handheld/orientation=1' in project, 'Game must be portrait')
for path in re.findall(r'path="(res://[^"]+)"', scene):
    check((ROOT / path.removeprefix('res://')).exists(), f'Missing scene resource: {path}')

ids = [r['id'] for r in rooms]
check(len(ids) == len(set(ids)), 'Room ids must be unique')
check(len(rooms) >= 30, f'Expected at least 30 room types, got {len(rooms)}')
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
    if r['cat'] == 'landmark':
        check(r.get('unique') and r.get('width') == 3, f"{r['id']}: landmarks are unique and 3 slots wide")
    if r['cat'] == 'utility':
        check(r['zone'] == 'below', f"{r['id']}: utilities belong underground")
designs = [json.dumps([r['wall'], r['accent'], r['props']]) for r in rooms]
check(len(designs) == len(set(designs)), 'Every room must have its own visual design')

for hook in ['AUTOSAVE_INTERVAL_SECONDS := 30.0', 'NOTIFICATION_APPLICATION_PAUSED', 'PREVIOUS_BACKUP_PATH',
             'func apply_offline', 'func trigger_emergency', 'func synergy_count', 'func utility_efficiency',
             'func upgrade_lift', 'func hire_worker', 'func repair_room', 'QUESTS :=']:
    check(hook in game, f'Game logic hook missing: {hook}')

assets = [p for p in ROOT.rglob('*') if p.suffix.lower() in ('.png', '.jpg', '.ogg', '.wav', '.mp3') and 'screenshots' not in p.parts and '.godot' not in p.parts]
check(not assets, f'Binary assets found outside screenshots (all art must be procedural): {assets}')

if errors:
    print('STATIC AUDIT: FAIL')
    print('\n'.join('- ' + e for e in errors))
    sys.exit(1)
print('STATIC AUDIT: PASS')
print(f'Checked {len(rooms)} room types, {len(painters)} prop painters, scene paths and core logic hooks.')
