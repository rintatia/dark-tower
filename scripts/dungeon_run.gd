class_name DungeonRun
extends RefCounted
## One expedition into the catacombs beneath the tower. Pure logic, no UI.
## Each step the player picks one of three doors; monsters are fought with a
## timing strike (accuracy 0..1). Loot is only kept when the hero retreats;
## dying keeps half the gold and loses all soul shards found.

const MONSTERS := [
	{"id": "rat", "name": "Grave Rat", "hp": 30, "atk": 6},
	{"id": "skeleton", "name": "Skeleton Soldier", "hp": 48, "atk": 9},
	{"id": "ghoul", "name": "Hungry Ghoul", "hp": 62, "atk": 12},
	{"id": "banshee", "name": "Wailing Banshee", "hp": 54, "atk": 16},
	{"id": "knight", "name": "Headless Knight", "hp": 90, "atk": 14},
]
const BOSSES := [
	{"id": "warden", "name": "Catacomb Warden", "hp": 160, "atk": 16},
	{"id": "bone_dragon", "name": "Bone Dragon", "hp": 240, "atk": 20},
	{"id": "lich", "name": "Elder Lich", "hp": 320, "atk": 24},
]
const BOSS_EVERY := 5

var depth: int = 1
var room: int = 0
var hp: float = 100.0
var max_hp: float = 100.0
var atk: float = 12.0
var gold: float = 0.0
var shards: int = 0
var state: String = "choose"   # choose | combat | dead | retreated
var doors: Array = []
var monster: Dictionary = {}
var message: String = ""
var rooms_cleared: int = 0
var kills: int = 0
var items: Array = []
var item_pool: Array = []
var bosses_slain: int = 0
var rng := RandomNumberGenerator.new()

func start(start_depth: int, hero_hp: float, hero_atk: float, seed: int = -1, pool: Array = []) -> void:
	item_pool = pool
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()
	depth = maxi(1, start_depth)
	max_hp = hero_hp
	hp = hero_hp
	atk = hero_atk
	room = 0
	gold = 0.0
	shards = 0
	rooms_cleared = 0
	bosses_slain = 0
	kills = 0
	items = []
	message = "You descend into the catacombs, depth %d. Choose a door." % depth
	_new_doors()

func is_boss_room() -> bool:
	return (room + 1) % BOSS_EVERY == 0

func _new_doors() -> void:
	state = "choose"
	doors = []
	if is_boss_room():
		doors.append({"kind": "boss", "known": true})
		return
	for i in range(3):
		var roll := rng.randf()
		var kind := "monster"
		if roll < 0.45:
			kind = "monster"
		elif roll < 0.70:
			kind = "chest"
		elif roll < 0.83:
			kind = "trap"
		elif roll < 0.93:
			kind = "shrine"
		else:
			kind = "relic"
		doors.append({"kind": kind, "known": rng.randf() < 0.55})

func _scale() -> float:
	return 1.0 + 0.35 * float(depth - 1) + 0.06 * float(room)

func choose(index: int) -> void:
	if state != "choose" or index < 0 or index >= doors.size():
		return
	var kind := String(doors[index]["kind"])
	match kind:
		"monster":
			var m: Dictionary = MONSTERS[mini(rng.randi_range(0, 2) + mini(depth - 1, 2), MONSTERS.size() - 1)]
			_begin_combat(m, false)
		"boss":
			var b: Dictionary = BOSSES[mini(depth - 1, BOSSES.size() - 1)]
			_begin_combat(b, true)
		"chest":
			var g := roundf(35.0 * _scale() * rng.randf_range(0.8, 1.4) * float(depth))
			gold += g
			var extra := ""
			if rng.randf() < 0.25:
				shards += 1
				extra = ", 1 Soul Shard"
			var found := _drop(0.6)
			if found != "":
				extra += ", " + found
			message = "An old chest: %d gold%s." % [int(g), extra]
			_advance()
		"trap":
			var dmg := roundf(max_hp * rng.randf_range(0.12, 0.22))
			hp -= dmg
			message = "Spike trap! You lose %d health." % int(dmg)
			if hp <= 0.0:
				_die()
			else:
				_advance()
		"shrine":
			var heal := roundf(max_hp * 0.35)
			hp = minf(max_hp, hp + heal)
			message = "A holy shrine restores %d health." % int(heal)
			_advance()
		"relic":
			shards += 2
			gold += roundf(20.0 * _scale() * float(depth))
			var f2 := _drop(1.0)
			message = "Ancient relic cache! +2 Soul Shards%s." % ((", " + f2) if f2 != "" else "")
			_advance()

func _begin_combat(m: Dictionary, boss: bool) -> void:
	var s := _scale() * (1.0 if not boss else 1.0 + 0.2 * float(depth - 1))
	monster = {
		"id": String(m["id"]), "name": String(m["name"]), "boss": boss,
		"hp": roundf(float(m["hp"]) * s), "max": roundf(float(m["hp"]) * s),
		"atk": roundf(float(m["atk"]) * s),
	}
	state = "combat"
	message = "%s blocks your path!%s" % [String(m["name"]), " (BOSS)" if boss else ""]

## accuracy: 0 = total miss, 1 = perfect strike. Returns damage dealt.
func strike(accuracy: float) -> float:
	if state != "combat":
		return 0.0
	accuracy = clampf(accuracy, 0.0, 1.0)
	var dmg := atk * (0.4 + accuracy)
	var crit := accuracy >= 0.85
	if crit:
		dmg *= 2.0
	if accuracy < 0.15:
		dmg = 0.0
	dmg = roundf(dmg)
	monster["hp"] = float(monster["hp"]) - dmg
	if float(monster["hp"]) <= 0.0:
		_win_combat()
		return dmg
	var taken := roundf(float(monster["atk"]) * (1.25 - accuracy * 0.9))
	hp -= taken
	if dmg == 0.0:
		message = "Miss! %s hits back for %d." % [String(monster["name"]), int(taken)]
	else:
		message = "%s%d damage. %s hits back for %d." % ["CRITICAL! " if crit else "", int(dmg), String(monster["name"]), int(taken)]
	if hp <= 0.0:
		_die()
	return dmg

func _win_combat() -> void:
	var boss := bool(monster["boss"])
	var g := roundf(float(monster["max"]) * (1.2 if not boss else 3.0) * float(depth))
	gold += g
	var sh := 0
	if boss:
		sh = 2 + depth
		bosses_slain += 1
	elif rng.randf() < 0.18:
		sh = 1
	shards += sh
	kills += 1
	var trophy := _drop(0.55 if not boss else 1.0)
	if boss:
		var t2 := _drop(1.0)
		if t2 != "":
			trophy += (", " if trophy != "" else "") + t2
	message = "%s falls! +%d gold%s%s." % [String(monster["name"]), int(g), (", +%d Soul Shards" % sh) if sh > 0 else "", (", " + trophy) if trophy != "" else ""]
	if boss:
		depth += 1
		message += " Stairs to depth %d are open." % depth
	monster = {}
	_advance()

func flee() -> void:
	if state != "combat":
		return
	var taken := roundf(float(monster["atk"]) * 0.8)
	hp -= taken
	monster = {}
	if hp <= 0.0:
		_die()
		return
	message = "You flee, taking %d damage." % int(taken)
	_advance()

func _advance() -> void:
	rooms_cleared += 1
	room += 1
	_new_doors()

func _die() -> void:
	hp = 0.0
	state = "dead"
	gold = roundf(gold * 0.5)
	shards = 0
	items = items.slice(0, items.size() / 2)
	monster = {}
	message = "You fall in the dark. The gargoyles drag you home with half your gold and loot."

func retreat() -> void:
	if state == "choose":
		state = "retreated"
		message = "You return to the tower with all your loot."

## Rolls an item drop from the pool (rarer items deeper). Returns its name.
## Pool entries are [id, rarity, name].
func _drop(chance: float) -> String:
	if item_pool.is_empty() or rng.randf() > chance:
		return ""
	var weights: Array = []
	var total := 0.0
	for e in item_pool:
		var r := int(e[1])
		var w: float = [1.0, 0.35, 0.12, 0.04, 0.012][r] * (1.0 + 0.4 * float(depth - 1) * float(r))
		weights.append(w)
		total += w
	var roll := rng.randf() * total
	for i in range(item_pool.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			items.append(String(item_pool[i][0]))
			return String(item_pool[i][2])
	return ""
