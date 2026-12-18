class_name DungeonRun
extends RefCounted
## One expedition into the catacombs beneath the tower. Pure logic, no UI.
## Each step the player picks one of three doors; monsters are fought with a
## timing strike (accuracy 0..1). Loot is only kept when the hero retreats;
## dying keeps half the gold and loses all soul shards found.

const MONSTERS := [
	{"id": "rat", "name": "Tikus Kubur", "hp": 30, "atk": 6},
	{"id": "skeleton", "name": "Prajurit Kerangka", "hp": 48, "atk": 9},
	{"id": "ghoul", "name": "Ghoul Lapar", "hp": 62, "atk": 12},
	{"id": "banshee", "name": "Banshee Meratap", "hp": 54, "atk": 16},
	{"id": "knight", "name": "Ksatria Tanpa Kepala", "hp": 90, "atk": 14},
]
const BOSSES := [
	{"id": "warden", "name": "Penjaga Katakomba", "hp": 160, "atk": 16},
	{"id": "bone_dragon", "name": "Naga Tulang", "hp": 240, "atk": 20},
	{"id": "lich", "name": "Lich Purba", "hp": 320, "atk": 24},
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
var bosses_slain: int = 0
var rng := RandomNumberGenerator.new()

func start(start_depth: int, hero_hp: float, hero_atk: float, seed: int = -1) -> void:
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
	message = "Kau turun ke Katakomba kedalaman %d. Pilih sebuah pintu." % depth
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
				extra = " dan 1 Pecahan Jiwa"
			message = "Peti tua berisi %d emas%s." % [int(g), extra]
			_advance()
		"trap":
			var dmg := roundf(max_hp * rng.randf_range(0.12, 0.22))
			hp -= dmg
			message = "Jebakan duri! Kau kehilangan %d nyawa." % int(dmg)
			if hp <= 0.0:
				_die()
			else:
				_advance()
		"shrine":
			var heal := roundf(max_hp * 0.35)
			hp = minf(max_hp, hp + heal)
			message = "Altar suci memulihkan %d nyawa." % int(heal)
			_advance()
		"relic":
			shards += 2
			gold += roundf(20.0 * _scale() * float(depth))
			message = "Relik kuno! +2 Pecahan Jiwa."
			_advance()

func _begin_combat(m: Dictionary, boss: bool) -> void:
	var s := _scale() * (1.0 if not boss else 1.0 + 0.2 * float(depth - 1))
	monster = {
		"id": String(m["id"]), "name": String(m["name"]), "boss": boss,
		"hp": roundf(float(m["hp"]) * s), "max": roundf(float(m["hp"]) * s),
		"atk": roundf(float(m["atk"]) * s),
	}
	state = "combat"
	message = "%s menghadang!%s" % [String(m["name"]), " (BOS)" if boss else ""]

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
		message = "Meleset! %s membalas %d." % [String(monster["name"]), int(taken)]
	else:
		message = "%s%d kerusakan. %s membalas %d." % ["KRITIS! " if crit else "", int(dmg), String(monster["name"]), int(taken)]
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
	message = "%s tumbang! +%d emas%s." % [String(monster["name"]), int(g), (" +%d Pecahan Jiwa" % sh) if sh > 0 else ""]
	if boss:
		depth += 1
		message += " Tangga turun ke kedalaman %d terbuka." % depth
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
	message = "Kau kabur dan terluka %d." % int(taken)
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
	monster = {}
	message = "Kau tumbang di kegelapan. Gargoyle menyeretmu pulang dengan separuh emas."

func retreat() -> void:
	if state == "choose":
		state = "retreated"
		message = "Kau kembali ke menara membawa semua jarahan."
