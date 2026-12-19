extends Node
## Dark Tower — simulation core (autoload "Game").
## Economy, utilities, happiness, decay, emergencies, construction, Tower
## Level & unlocks, materials, farming, alchemy, market, endless quests,
## dungeon torches, offline progress and saving. No ads, no purchases:
## every resource is earned inside the tower.

signal changed
signal toast(message: String)
signal emergency_started(key: String)
signal job_finished(kind: String, level: int)
signal level_up(level: int, unlocked: Array)
signal quest_completed(quest: Dictionary)
signal item_gained(id: String, count: int)

const SAVE_PATH := "user://dark_tower_save.json"
const BACKUP_PATH := "user://dark_tower_save.bak"
const PREVIOUS_BACKUP_PATH := "user://dark_tower_save.bak2"
const SCHEMA_VERSION := 2
const AUTOSAVE_INTERVAL_SECONDS := 30.0
const SLOTS := 12
const SIM_STEP := 0.5
const DAY_LENGTH := 180.0
const MAX_OFFLINE_SECONDS := 8.0 * 3600.0
const OFFLINE_RATE := 0.5
const DECAY_PER_SEC := 0.06
const EMERGENCY_CHANCE_PER_SEC := 0.006
const EMERGENCY_TIME := 25.0
const MAX_WORKERS := 8
const TORCH_REGEN_SECONDS := 600.0
const HARVEST_INTERVAL := 45.0
const MARKET_REFRESH := 600.0
const ACTIVE_QUESTS := 3
const RARITY_VALUE := [20.0, 120.0, 600.0, 3000.0, 15000.0]

const EMERGENCIES := {
	"ghoul": "Ghoul Outbreak",
	"hellfire": "Hellfire",
	"poltergeist": "Poltergeist Rampage",
	"blood_leak": "Blood Leak",
}

var rooms_data: Dictionary = {}
var room_order: Array[String] = []
var items_data: Dictionary = {}
var base_item_ids: Array[String] = []
var _base_rooms: Array = []
var _endless_done: int = DarkContent.ENDLESS_FROM - 1

# --- persistent state ---
var gold: float = 2500.0
var shards: int = 3
var top: int = 1
var bottom: int = -1
var rooms: Dictionary = {}
var jobs: Array = []
var workers: int = 2
var lift_level: int = 1
var time_of_day: float = 0.35
var play_time: float = 0.0
var stats: Dictionary = {}
var shard_timer: float = 0.0
var torches: int = 3
var torch_timer: float = 0.0
var dungeon_best: int = 0
var arcade_tokens: int = 5
var arcade_timer: float = 0.0
var arcade_best: Dictionary = {}
var realm: String = "catacombs"
var xmas_year: int = 0
var side_quests: Array = []
var tower_level: int = 1
var xp: float = 0.0
var inventory: Dictionary = {}
var custom_items: Dictionary = {}
var custom_rooms: Dictionary = {}
var codex: Dictionary = {}
var relics: Array = []
var buffs: Array = []
var plots: Array = []
var market_stock: Array = []
var market_timer: float = 0.0
var market_demand: Dictionary = {}
var quests: Array = []
var prologue_index: int = 0
var quests_done: int = 0
var harvest_timer: float = 0.0
var collection_claimed: Dictionary = {}

# --- derived (recomputed every step) ---
var mana_supply: float = 0.0
var mana_demand: float = 0.0
var blood_supply: float = 0.0
var blood_demand: float = 0.0
var residents: int = 0
var visitors: int = 0
var income_rate: float = 0.0
## Average rent per second from leases (paid as bills, shown with income).
var rent_rate: float = 0.0
var avg_happy: float = 0.0
var rating: int = 1
var score: float = 0.0
var global_income: float = 0.0
var global_happy: float = 0.0
var ward: float = 0.0
var bonus_workers: int = 0
var room_income: Dictionary = {}
var mods: Dictionary = {}

var offline_report: Dictionary = {}
var _acc: float = 0.0
var _save_acc: float = 0.0
var _rng := RandomNumberGenerator.new()
var autosave_enabled: bool = true

func _ready() -> void:
	if OS.has_feature("nogame"):
		return
	_rng.randomize()
	_load_data()
	if not load_game():
		new_game()
	recompute()
	festival_gift.call_deferred()

## Winter Festival: one gift per season, from 1 Dec to 6 Jan (device date).
func festival_gift() -> bool:
	if not Season.festive() or xmas_year == Season.festival_year():
		return false
	xmas_year = Season.festival_year()
	var g := roundf(2000.0 + 600.0 * float(tower_level))
	gold += g
	shards += 5
	torches = maxi(torches, max_torches())
	arcade_tokens = maxi(arcade_tokens, max_arcade_tokens())
	var hello := ("Happy New Year %d!" % Season.new_year_number()) if Season.new_year() else "Merry Christmas!"
	toast.emit("%s The tower leaves you a gift: +%d gold, +5 Soul Shards, torches and tokens refilled" % [hello, int(g)])
	changed.emit()
	return true

func _load_data() -> void:
	rooms_data.clear()
	room_order.clear()
	_endless_done = DarkContent.ENDLESS_FROM - 1
	items_data.clear()
	base_item_ids.clear()
	var base: Array = _read_json("res://data/rooms.json")
	for entry in base:
		var d: Dictionary = entry
		d["unlock"] = int(DarkContent.BASE_UNLOCK.get(String(d["id"]), 1))
		d["tier"] = 1
		d["base"] = String(d["id"])
		_register_room(d)
	for d in DarkContent.generate_tiers(base):
		_register_room(d)
	_base_rooms = base
	for entry in _read_json("res://data/items.json"):
		var it: Dictionary = entry
		items_data[String(it["id"])] = it
		base_item_ids.append(String(it["id"]))

## Makes sure endless-level buildings exist up to (level + 3) for previews.
func ensure_endless(level: int) -> void:
	while _endless_done < level + 3:
		_endless_done += 1
		for d in DarkContent.endless_rooms(_endless_done, _base_rooms):
			_register_room(d)

func _register_room(d: Dictionary) -> void:
	var id := String(d["id"])
	# every rental home is the same 3-unit size
	if String(d.get("cat", "")) == "dwelling":
		d["width"] = HOME_WIDTH
	if not rooms_data.has(id):
		room_order.append(id)
	rooms_data[id] = d

func _read_json(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("missing " + path)
		return []
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Array else []

func new_game() -> void:
	for id in custom_rooms:
		rooms_data.erase(id)
		room_order.erase(id)
	for id in custom_items:
		items_data.erase(id)
	gold = 2500.0
	shards = 3
	top = 1
	bottom = -1
	rooms = {}
	jobs = []
	workers = 2
	lift_level = 1
	time_of_day = 0.35
	play_time = 0.0
	stats = {}
	torches = 3
	torch_timer = 0.0
	dungeon_best = 0
	arcade_tokens = 5
	arcade_timer = 0.0
	arcade_best = {}
	realm = "catacombs"
	tower_level = 1
	xp = 0.0
	ensure_endless(1)
	inventory = {"moss_spores": 3, "mandrake_seed": 1, "bone": 2, "black_wax": 2}
	custom_items = {}
	custom_rooms = {}
	codex = {}
	relics = []
	buffs = []
	plots = []
	for i in range(2):
		plots.append({"seed": "", "left": 0.0, "total": 0.0})
	market_timer = 0.0
	harvest_timer = 0.0
	collection_claimed = {}
	quests = []
	prologue_index = 0
	quests_done = 0
	_put_room("mana_well", -1, 0, false)
	_put_room("blood_cistern", -1, 1, false)
	_put_room("cultist_cell", 1, 0, false)
	recompute()
	_refresh_market()
	_fill_quests()

# ---------------------------------------------------------------- helpers
static func key_of(level: int, slot: int) -> String:
	return "%d:%d" % [level, slot]

func room_def(id: String) -> Dictionary:
	return rooms_data.get(id, {})

func item_def(id: String) -> Dictionary:
	return items_data.get(id, {})

func def_num(d: Dictionary, field: String, fallback: float = 0.0) -> float:
	return float(d.get(field, fallback))

func room_width(id: String) -> int:
	return int(room_def(id).get("width", 1))

func floor_label(level: int) -> String:
	if level == 0:
		return "Gate"
	if level < 0:
		return "B%d" % (-level)
	return "L%d" % level

func floor_exists(level: int) -> bool:
	return level >= bottom and level <= top

func occupant(level: int, slot: int) -> String:
	for s in range(slot, -1, -1):
		var k := key_of(level, s)
		if rooms.has(k):
			var r: Dictionary = rooms[k]
			if s + room_width(String(r["id"])) > slot:
				return k
			return ""
	return ""

func is_finished(r: Dictionary) -> bool:
	return not bool(r.get("building", false))

func count_rooms(id: String, finished_only: bool = false) -> int:
	var n := 0
	for k in rooms:
		var r: Dictionary = rooms[k]
		if String(r["id"]) == id and (not finished_only or is_finished(r)):
			n += 1
	return n

## Counts finished rooms of an archetype across all tiers (e.g. every Chapel).
func count_family(base_id: String) -> int:
	var n := 0
	for k in rooms:
		var r: Dictionary = rooms[k]
		if is_finished(r) and String(room_def(String(r["id"])).get("base", "")) == base_id:
			n += 1
	return n

func is_night() -> bool:
	return time_of_day < 0.22 or time_of_day > 0.78

func total_workers() -> int:
	return workers + bonus_workers

func lift_reach() -> int:
	return 4 + lift_level * 5

func is_unlocked(id: String) -> bool:
	return tower_level >= int(room_def(id).get("unlock", 1))

func unlocked_room_ids(include_landmarks: bool) -> Array:
	var out: Array = []
	for id in room_order:
		var d := room_def(id)
		if not is_unlocked(id):
			continue
		if not include_landmarks and String(d["cat"]) == "landmark":
			continue
		out.append(id)
	return out

func stat_add(name: String, amount: float = 1.0) -> void:
	stats[name] = float(stats.get(name, 0.0)) + amount

func stat_value(name: String) -> float:
	match name:
		"top": return float(top)
		"depth": return float(-bottom)
		"residents": return float(residents)
		"income": return income_rate + rent_rate
		"level": return float(tower_level)
	return float(stats.get(name, 0.0))

# ---------------------------------------------------------------- costs
func floor_cost() -> int:
	return int(round(300.0 * pow(1.2, float(top))))

func crypt_cost() -> int:
	return int(round(600.0 * pow(1.45, float(-bottom))))

# ---- caps that open up as the tower (player) levels up
## Room upgrade cap: level 2 at first, +1 every 4 tower levels.
func max_room_lvl() -> int:
	return mini(MAX_STARS, 2 + tower_level / 4)

const MAX_STARS := 5

## Bone Lift cap: +1 every 5 tower levels (hard cap 12).
func max_lift_level() -> int:
	return mini(12, 2 + tower_level / 5)

## Gargoyle worker cap: +1 every 3 tower levels (hard cap 30).
func max_workers() -> int:
	return mini(30, 2 + tower_level / 3)

## The next tower level that raises a cap ("" when none soon).
static func _next_step(level: int, every: int) -> int:
	return (level / every + 1) * every

func worker_cost() -> int:
	return int(round(1000.0 * pow(2.2, float(workers - 2))))

func lift_cost() -> int:
	return int(round(2000.0 * pow(3.0, float(lift_level - 1))))

func upgrade_cost(r: Dictionary) -> int:
	var l := float(int(r["lvl"]))
	return int(round(def_num(room_def(String(r["id"])), "cost") * 0.8 * l * (1.0 + 0.15 * (l - 1.0))))

func repair_cost(r: Dictionary) -> int:
	var d := room_def(String(r["id"]))
	var missing := 1.0 - float(r["cond"]) / 100.0
	return maxi(10, int(round(def_num(d, "cost") * 0.25 * missing * float(int(r["lvl"])))))

func respond_cost(r: Dictionary) -> int:
	return 40 + absi(int(r["level"])) * 12

func floor_time() -> float:
	return minf(60.0, 8.0 + 2.0 * float(top))

func crypt_time() -> float:
	return minf(90.0, 12.0 + 6.0 * float(-bottom))

# ---------------------------------------------------------------- leases
## Dwellings are rented to one tenant (and their family). Rent is billed on
## a schedule you pick per room; luxury rooms cost more. A tenant who can't
## pay builds up debt: you may evict them, and after 3 missed bills they
## flee. Vacant rooms get applicants you choose from.
const RENT_SCHEDULES := [
	{"name": "Every 2 min", "secs": 120.0, "mult": 1.0, "risk": 0.0},
	{"name": "Every 5 min", "secs": 300.0, "mult": 1.08, "risk": 0.04},
	{"name": "Every 10 min", "secs": 600.0, "mult": 1.18, "risk": 0.09},
]
## Asking price when you open a room for rent: cheaper draws applicants
## faster, pricier draws fewer but richer ones.
const RENT_ASKS := [
	{"name": "Cheap", "mult": 0.85, "every": 12.0},
	{"name": "Fair", "mult": 1.0, "every": 22.0},
	{"name": "Pricey", "mult": 1.3, "every": 40.0},
]
const MAX_APPLICANTS := 4
const NAME_A := ["Mor", "Vel", "Ash", "Grim", "Lun", "Sel", "Kra", "Bel", "Ny", "Orr", "Thal", "Zan", "Ebb", "Quill", "Rav", "Sil", "Dra", "Fen", "Mal", "Vey"]
const NAME_B := ["dred", "wyn", "ora", "thus", "mire", "eth", "gast", "ina", "ix", "aster", "olm", "dris", "ewyn", "ok", "elle", "us", "mara", "rin", "ghast", "veil"]

func is_dwelling(r: Dictionary) -> bool:
	return String(room_def(String(r["id"])).get("cat", "")) == "dwelling"

func lease_of(r: Dictionary) -> Dictionary:
	var l = r.get("lease", {})
	if not (l is Dictionary) or not (l as Dictionary).has("due"):
		return {}
	return l

## Gold per second the room is worth before any lease (used for rent price).
func rent_base(r: Dictionary) -> float:
	var d := room_def(String(r["id"]))
	var lvl := float(int(r["lvl"]))
	var res := def_num(d, "residents") * (1.0 + 0.5 * (lvl - 1.0))
	var inc := res * def_num(d, "rent") * (0.5 + float(r.get("happy", 50.0)) / 100.0) * (1.0 + 0.25 * float(synergy_count(r)))
	inc *= (1.0 + 0.6 * (lvl - 1.0)) * (1.0 + mod("income_dwelling")) * (1.0 + global_income + mod("income"))
	return inc

func rent_amount(r: Dictionary) -> int:
	var l := lease_of(r)
	if l.is_empty():
		return 0
	var sch: Dictionary = RENT_SCHEDULES[clampi(int(l.get("sched", 0)), 0, RENT_SCHEDULES.size() - 1)]
	return maxi(1, int(round(rent_base(r) * float(sch["secs"]) * float(l["offer"]) * float(sch["mult"]))))

func _tenant_name() -> String:
	return String(NAME_A[_rng.randi_range(0, NAME_A.size() - 1)]) + String(NAME_B[_rng.randi_range(0, NAME_B.size() - 1)])

func _make_applicant(r: Dictionary) -> Dictionary:
	var d := room_def(String(r["id"]))
	var luxury := clampf(float(int(d.get("tier", 1)) - 1) * 0.08 + float(int(r["lvl"]) - 1) * 0.03, 0.0, 0.25)
	var ask: float = float(RENT_ASKS[clampi(int(r.get("ask", 1)), 0, RENT_ASKS.size() - 1)]["mult"])
	var offer := snappedf(ask * _rng.randf_range(0.9, 1.15), 0.05)
	var trust := clampf(_rng.randf_range(0.55, 0.98) + luxury - (offer - 1.0) * 0.35, 0.35, 0.99)
	return {"race": Races.pick_for_home(String(d.get("base", d.get("id", ""))), _rng, tower_level), "name": _tenant_name(),
		"offer": offer, "trust": snappedf(trust, 0.01)}

func applicants(key: String) -> Array:
	var r: Dictionary = rooms[key]
	var apps = r.get("apps", [])
	if not (apps is Array):
		apps = []
		r["apps"] = apps
	return apps

## Put a vacant room on the market at an asking price.
func open_for_rent(key: String, ask: int) -> void:
	var r: Dictionary = rooms[key]
	r["listed"] = true
	r["ask"] = clampi(ask, 0, RENT_ASKS.size() - 1)
	r["seek"] = float(RENT_ASKS[int(r["ask"])]["every"]) * 0.5
	toast.emit("Room listed for rent (%s). Applicants will come by" % String(RENT_ASKS[int(r["ask"])]["name"]))
	changed.emit()

func close_rent(key: String) -> void:
	rooms[key]["listed"] = false
	rooms[key]["apps"] = []
	changed.emit()

func advertise_cost() -> int:
	return 50 * tower_level

## Paid notice board: one applicant right away.
func advertise(key: String) -> bool:
	var c := advertise_cost()
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	var r: Dictionary = rooms[key]
	var apps := applicants(key)
	if apps.size() >= MAX_APPLICANTS:
		apps.pop_front()
	gold -= c
	r["listed"] = true
	apps.append(_make_applicant(r))
	changed.emit()
	return true

func decline_applicant(key: String, index: int) -> void:
	var apps := applicants(key)
	if index >= 0 and index < apps.size():
		apps.remove_at(index)
	changed.emit()

func accept_tenant(key: String, index: int) -> bool:
	var r: Dictionary = rooms[key]
	var apps := applicants(key)
	if index < 0 or index >= apps.size():
		return false
	var a: Dictionary = apps[index]
	r["lease"] = {"race": String(a["race"]), "name": String(a["name"]), "offer": float(a["offer"]), "trust": float(a["trust"]),
		"sched": int(lease_of(r).get("sched", r.get("sched", 0))), "due": 0.0, "late": 0, "owed": 0, "paid": 0}
	r["lease"]["due"] = float(RENT_SCHEDULES[int(r["lease"]["sched"])]["secs"])
	r["apps"] = []
	r["listed"] = false
	codex["race_" + String(a["race"])] = true
	toast.emit("%s the %s moves in" % [String(a["name"]), String(Races.info(String(a["race"]))["name"])])
	recompute()
	changed.emit()
	return true

func set_rent_schedule(key: String, sched: int) -> void:
	var r: Dictionary = rooms[key]
	r["sched"] = clampi(sched, 0, RENT_SCHEDULES.size() - 1)
	var l := lease_of(r)
	if not l.is_empty():
		l["sched"] = r["sched"]
		l["due"] = minf(float(l["due"]), float(RENT_SCHEDULES[int(l["sched"])]["secs"]))
	changed.emit()

func evict(key: String) -> bool:
	var r: Dictionary = rooms[key]
	var l := lease_of(r)
	if l.is_empty() or int(l["late"]) <= 0:
		toast.emit("You can only evict a tenant who owes rent")
		return false
	toast.emit("%s is evicted. The room is free to rent" % String(l["name"]))
	r["lease"] = {}
	r["apps"] = []
	recompute()
	changed.emit()
	return true

func _bill(key: String, r: Dictionary, l: Dictionary, quiet: bool) -> float:
	var sch: Dictionary = RENT_SCHEDULES[int(l["sched"])]
	l["due"] = float(l["due"]) + float(sch["secs"])
	var rent := rent_amount(r)
	var chance := float(l["trust"]) - float(sch["risk"])
	chance *= 0.65 + 0.35 * float(r.get("happy", 50.0)) / 100.0
	if float(r["cond"]) < 40.0:
		chance -= 0.1
	if _rng.randf() < chance:
		var total := rent + int(l["owed"])
		gold += float(total)
		stat_add("earned", float(total))
		stat_add("rent_paid", float(total))
		l["owed"] = 0
		l["late"] = 0
		l["paid"] = int(l["paid"]) + 1
		if not quiet:
			toast.emit("%s paid rent: +%d gold" % [String(l["name"]), total])
		return float(total)
	l["late"] = int(l["late"]) + 1
	l["owed"] = int(l["owed"]) + rent
	if int(l["late"]) >= 3:
		if not quiet:
			toast.emit("%s fled without paying %d gold! The room is vacant" % [String(l["name"]), int(l["owed"])])
		r["lease"] = {}
		r["apps"] = []
	elif not quiet:
		toast.emit("%s could not pay rent (%d gold owed). You may evict them" % [String(l["name"]), int(l["owed"])])
	return 0.0

func _tick_leases(dt: float, quiet: bool = false) -> float:
	var got := 0.0
	for k in rooms:
		var r: Dictionary = rooms[k]
		if not is_finished(r) or not is_dwelling(r):
			continue
		var l := lease_of(r)
		if l.is_empty():
			# listed vacant rooms attract applicants over time
			if bool(r.get("listed", false)):
				var apps := applicants(k)
				r["seek"] = float(r.get("seek", 10.0)) - dt
				while float(r["seek"]) <= 0.0:
					r["seek"] = float(r["seek"]) + float(RENT_ASKS[clampi(int(r.get("ask", 1)), 0, 2)]["every"]) * _rng.randf_range(0.7, 1.3)
					if apps.size() < MAX_APPLICANTS:
						apps.append(_make_applicant(r))
						if not quiet and apps.size() == 1:
							toast.emit("Someone wants to rent your %s" % String(room_def(String(r["id"]))["name"]))
			continue
		l["due"] = float(l["due"]) - dt
		var guard := 0
		while float(l["due"]) <= 0.0 and not lease_of(r).is_empty() and guard < 500:
			got += _bill(k, r, l, quiet)
			guard += 1
	return got

## Every dwelling starts with a tenant (old saves and newly built rooms).
func _ensure_lease(r: Dictionary) -> void:
	if not is_dwelling(r) or r.has("lease"):
		return
	var a := _make_applicant(r)
	a["trust"] = maxf(float(a["trust"]), 0.8)
	r["lease"] = {"race": String(a["race"]), "name": String(a["name"]), "offer": 1.0, "trust": float(a["trust"]),
		"sched": 0, "due": float(RENT_SCHEDULES[0]["secs"]), "late": 0, "owed": 0, "paid": 0}

func leases_unpaid() -> int:
	var n := 0
	for k in rooms:
		var l := lease_of(rooms[k])
		if not l.is_empty() and int(l["late"]) > 0:
			n += 1
	return n

# ---------------------------------------------------------------- folk requests
## A character with "!" offers a mini-game challenge or a side quest
## (bring an item or a cooked dish). Accept or decline.
const OFFER_GAMES := ["rock_paper_scissors", "tic_tac_toe", "bat_swat", "soul_gems", "rune_memory"]
const MAX_SIDE := 3

func make_offer(race: String) -> Dictionary:
	var who := "%s the %s" % [_tenant_name(), String(Races.info(race)["name"])]
	var roll := _rng.randf()
	var reward_gold := roundf(250.0 + (income_rate + rent_rate) * 30.0 + 60.0 * float(tower_level))
	var reward_xp := roundf(DarkContent.xp_needed(tower_level) * 0.05)
	if roll < 0.4:
		var games: Array = []
		for gid in OFFER_GAMES:
			if tower_level >= ArcadeGames.unlock_level(String(gid)) or String(gid) == "rock_paper_scissors":
				games.append(gid)
		var gid := String(games[_rng.randi_range(0, games.size() - 1)])
		var gname := String(ArcadeGames.info(gid)["name"])
		return {"kind": "game", "who": who, "race": race, "game": gid, "gold": reward_gold, "xp": reward_xp,
			"text": "Play %s with me! Win or lose, I'll pay %d gold for the fun." % [gname, int(reward_gold)]}
	var item := ""
	var count := 1
	var kind := "deliver"
	if roll < 0.75:
		kind = "cook"
		var dishes: Array = []
		for did in recipes():
			if recipe_reachable(String(did)):
				dishes.append(did)
		item = String(dishes[_rng.randi_range(0, dishes.size() - 1)]) if not dishes.is_empty() else "witch_bread"
		reward_gold *= 1.6
	else:
		var pool: Array = []
		for id in base_item_ids:
			var it := item_def(id)
			if String(it.get("kind", "")) in ["material", "crop"] and int(it["rarity"]) <= 1 + tower_level / 8:
				pool.append(id)
		item = String(pool[_rng.randi_range(0, pool.size() - 1)])
		count = _rng.randi_range(2, 3 + tower_level / 6)
	var iname := String(item_def(item)["name"])
	var t := ("Could you cook me %s? I'm starving..." % iname) if kind == "cook" else ("I need %d %s. Can you bring them?" % [count, iname])
	return {"kind": kind, "who": who, "race": race, "item": item, "count": count, "gold": roundf(reward_gold), "xp": reward_xp, "text": t}

## Accept: games return their id to launch; requests become side quests.
func accept_offer(o: Dictionary) -> String:
	if String(o["kind"]) == "game":
		return String(o["game"])
	if side_quests.size() >= MAX_SIDE:
		toast.emit("Your side quest list is full (%d)" % MAX_SIDE)
		return ""
	side_quests.append(o.duplicate())
	toast.emit("Side quest accepted: %s" % String(o["who"]))
	changed.emit()
	return "ok"

func side_quest_ready(i: int) -> bool:
	if i < 0 or i >= side_quests.size():
		return false
	var q: Dictionary = side_quests[i]
	return item_count(String(q["item"])) >= int(q["count"])

func deliver_side(i: int) -> bool:
	if not side_quest_ready(i):
		toast.emit("You don't have it yet")
		return false
	var q: Dictionary = side_quests[i]
	remove_item(String(q["item"]), int(q["count"]))
	gold += float(q["gold"])
	stat_add("earned", float(q["gold"]))
	stat_add("side_quests")
	add_xp(float(q["xp"]))
	if _rng.randf() < 0.3:
		shards += 1
	side_quests.remove_at(i)
	toast.emit("%s is delighted! +%d gold" % [String(q["who"]), int(q["gold"])])
	changed.emit()
	return true

func drop_side(i: int) -> void:
	if i >= 0 and i < side_quests.size():
		side_quests.remove_at(i)
		changed.emit()

func challenge_reward(o: Dictionary) -> void:
	gold += float(o["gold"])
	stat_add("earned", float(o["gold"]))
	add_xp(float(o["xp"]))
	toast.emit("%s had fun! +%d gold" % [String(o["who"]), int(o["gold"])])
	changed.emit()

# ---------------------------------------------------------------- arcade
const ARCADE_REGEN_SECONDS := 150.0
## Score that counts as a "good" run for each arcade game.
const ARCADE_PAR := {"bat_swat": 300.0, "soul_catcher": 400.0, "rune_memory": 300.0,
	"coffin_stack": 200.0, "flappy_bat": 15.0, "grave_whack": 300.0, "pipe_connect": 300.0,
	"soul_gems": 700.0, "spirit_siege": 500.0, "bone_serpent": 120.0,
	"tic_tac_toe": 300.0, "chess": 500.0, "rock_paper_scissors": 250.0}

func max_arcade_tokens() -> int:
	return 5 + tower_level / 10

func _regen_arcade(dt: float) -> void:
	if arcade_tokens >= max_arcade_tokens():
		arcade_timer = 0.0
		return
	arcade_timer += dt
	while arcade_timer >= ARCADE_REGEN_SECONDS and arcade_tokens < max_arcade_tokens():
		arcade_timer -= ARCADE_REGEN_SECONDS
		arcade_tokens += 1

func arcade_eta() -> float:
	if arcade_tokens >= max_arcade_tokens():
		return 0.0
	return ARCADE_REGEN_SECONDS - arcade_timer

func use_arcade_token() -> bool:
	if arcade_tokens <= 0:
		toast.emit("No arcade tokens left. A new one comes soon")
		return false
	arcade_tokens -= 1
	changed.emit()
	return true

## Pays out an arcade run. Returns {gold, xp, shards, item, best}.
func arcade_finish(game_id: String, score: int) -> Dictionary:
	var par := float(ARCADE_PAR.get(game_id, 300.0))
	var perf := clampf(float(maxi(score, 0)) / par, 0.0, 2.0)
	var lvl := float(tower_level)
	var out := {"gold": 0.0, "xp": 0.0, "shards": 0, "item": "", "best": false}
	out["gold"] = roundf(perf * (120.0 + 70.0 * lvl))
	out["xp"] = roundf(perf * DarkContent.xp_needed(tower_level) * 0.025)
	if perf >= 1.6:
		out["shards"] = 2
	elif perf >= 1.0:
		out["shards"] = 1
	if perf >= 0.7 and _rng.randf() < 0.35 + 0.25 * perf:
		var table := dungeon_loot_table(maxi(1, 1 + tower_level / 6))
		if not table.is_empty():
			var pick: Array = table[_rng.randi_range(0, table.size() - 1)]
			out["item"] = String(pick[0])
			add_item(String(pick[0]), 1, true)
	if score > int(arcade_best.get(game_id, 0)):
		out["best"] = int(arcade_best.get(game_id, 0)) > 0
		arcade_best[game_id] = score
	gold += float(out["gold"])
	shards += int(out["shards"])
	stat_add("earned", float(out["gold"]))
	stat_add("arcade", 1.0)
	add_xp(float(out["xp"]))
	changed.emit()
	return out

# ---------------------------------------------------------------- realms
func realm_unlocked(id: String) -> bool:
	return tower_level >= int(DungeonRun.realm(id).get("unlock", 1))

func unlocked_realms() -> Array:
	var out: Array = []
	for r in DungeonRun.REALMS:
		if tower_level >= int(r["unlock"]):
			out.append(String(r["id"]))
	return out

# ---------------------------------------------------------------- xp & level
func add_xp(amount: float) -> void:
	xp += amount
	while xp >= DarkContent.xp_needed(tower_level):
		xp -= DarkContent.xp_needed(tower_level)
		tower_level += 1
		ensure_endless(tower_level)
		var unlocked: Array = []
		for id in room_order:
			if int(room_def(id).get("unlock", 1)) == tower_level:
				unlocked.append(id)
		gold += 400.0 * float(tower_level)
		shards += 1 + (2 if tower_level % 5 == 0 else 0)
		torches = maxi(torches, max_torches())
		if tower_level % 4 == 0 and plots.size() < 8:
			plots.append({"seed": "", "left": 0.0, "total": 0.0})
		level_up.emit(tower_level, unlocked)
		if tower_level % 4 == 0:
			toast.emit("Rooms can now be upgraded to level %d" % max_room_lvl())
		if tower_level % 5 == 0 and max_lift_level() > 2 and tower_level / 5 + 2 <= 12:
			toast.emit("The Bone Lift can now reach level %d" % max_lift_level())
		if tower_level % 3 == 0 and max_workers() <= 30:
			toast.emit("Room for another gargoyle worker (%d max)" % max_workers())
		for ag in ArcadeGames.unlocked_at(tower_level):
			toast.emit("New arcade game unlocked: %s" % String(ag))
		for rd in DungeonRun.REALMS:
			if int(rd["unlock"]) == tower_level:
				toast.emit("New dungeon realm opened: %s" % String(rd["name"]))
		var folk := Races.unlocked_at(tower_level)
		if not folk.is_empty():
			var fn := PackedStringArray()
			for fid in folk:
				fn.append(String(Races.info(String(fid))["name"]))
			toast.emit("New folk arrive at the tower: " + ", ".join(fn))

# ---------------------------------------------------------------- placement
## The lift splits each floor 1:3. Left wing (3 units): one rental home.
## Right wing (9 units, above ground): shops, leisure and landmarks.
const WING := 3
const HOME_WIDTH := 3

func wing_rule(id: String, level: int, slot: int) -> String:
	var d := room_def(id)
	var w := room_width(id)
	if slot < WING and slot + w > WING:
		return "Rooms cannot cross the lift"
	if String(d.get("cat", "")) == "dwelling":
		if slot + w > WING:
			return "Homes for rent go left of the lift"
	elif level >= 1 and slot < WING:
		return "Left of the lift is for rental homes"
	return ""

func can_place(id: String, level: int, slot: int) -> String:
	var d := room_def(id)
	if d.is_empty():
		return "Unknown room"
	if not is_unlocked(id):
		return "Unlocks at Tower Level %d" % int(d.get("unlock", 1))
	if level == 0:
		return "The gate floor cannot change"
	if not floor_exists(level):
		return "Floor not built yet"
	var zone := String(d.get("zone", "above"))
	if zone == "above" and level < 0:
		return "Above ground only"
	if zone == "below" and level > 0:
		return "Underground only"
	if d.has("min_level") and level < int(d["min_level"]):
		return "Needs floor L%d or higher" % int(d["min_level"])
	if d.has("max_level") and level > int(d["max_level"]):
		return "Needs depth B%d or deeper" % (-int(d["max_level"]))
	var w := room_width(id)
	if slot + w > SLOTS:
		return "Too wide for this slot"
	var wr := wing_rule(id, level, slot)
	if wr != "":
		return wr
	for s in range(slot, slot + w):
		if occupant(level, s) != "":
			return "Slot is taken"
	if bool(d.get("unique", false)) and count_rooms(id) > 0:
		return "This landmark already exists"
	if gold < def_num(d, "cost"):
		return "Not enough gold"
	return ""

func place_room(id: String, level: int, slot: int) -> bool:
	var err := can_place(id, level, slot)
	if err != "":
		toast.emit(err)
		return false
	var d := room_def(id)
	gold -= def_num(d, "cost")
	_put_room(id, level, slot, true)
	jobs.append({"kind": "room", "level": level, "slot": slot, "left": def_num(d, "time"), "total": def_num(d, "time")})
	recompute()
	changed.emit()
	return true

func _put_room(id: String, level: int, slot: int, building: bool) -> void:
	rooms[key_of(level, slot)] = {
		"id": id, "level": level, "slot": slot, "lvl": 1,
		"cond": 100.0, "happy": 60.0, "building": building,
		"em": "", "em_left": 0.0,
	}

func floor_job_active(kind: String) -> bool:
	for j in jobs:
		if String(j["kind"]) == kind:
			return true
	return false

func build_floor() -> bool:
	if floor_job_active("floor"):
		toast.emit("A new floor is already rising")
		return false
	var c := floor_cost()
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= c
	var t := floor_time()
	jobs.append({"kind": "floor", "level": top + 1, "slot": -1, "left": t, "total": t})
	changed.emit()
	return true

func dig_crypt() -> bool:
	if floor_job_active("crypt"):
		toast.emit("Digging is already underway")
		return false
	var c := crypt_cost()
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= c
	var t := crypt_time()
	jobs.append({"kind": "crypt", "level": bottom - 1, "slot": -1, "left": t, "total": t})
	changed.emit()
	return true

func hire_worker() -> bool:
	if workers >= max_workers():
		toast.emit("Worker limit reached. Reach tower level %d for another gargoyle" % _next_step(tower_level, 3))
		return false
	var c := worker_cost()
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= c
	workers += 1
	toast.emit("A new gargoyle reports for duty")
	changed.emit()
	return true

func upgrade_lift() -> bool:
	if lift_level >= max_lift_level():
		toast.emit("Lift limit reached. Reach tower level %d to upgrade further" % _next_step(tower_level, 5) if lift_level < 12 else "Lift is maxed")
		return false
	var c := lift_cost()
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= c
	lift_level += 1
	toast.emit("Bone Lift upgraded to level %d" % lift_level)
	recompute()
	changed.emit()
	return true

func upgrade_room(key: String) -> bool:
	if not rooms.has(key):
		return false
	var r: Dictionary = rooms[key]
	if not is_finished(r):
		toast.emit("Still under construction")
		return false
	if int(r["lvl"]) >= max_room_lvl():
		toast.emit("Room level limit reached. Reach tower level %d to upgrade further" % _next_step(tower_level, 4))
		return false
	var c := upgrade_cost(r)
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= c
	r["building"] = true
	var t := def_num(room_def(String(r["id"])), "time") * (1.0 + float(int(r["lvl"])))
	jobs.append({"kind": "upgrade", "level": int(r["level"]), "slot": int(r["slot"]), "left": t, "total": t})
	recompute()
	changed.emit()
	return true

## Cleanse every cursed or worn room you can afford, worst first.
func cleanse_all_cost() -> int:
	var c := 0
	for k in rooms:
		var r: Dictionary = rooms[k]
		if is_finished(r) and float(r["cond"]) < 99.5:
			c += repair_cost(r)
	return c

func cleanse_all() -> int:
	var keys: Array = []
	for k in rooms:
		var r: Dictionary = rooms[k]
		if is_finished(r) and float(r["cond"]) < 99.5:
			keys.append(k)
	keys.sort_custom(func(a, b) -> bool: return float(rooms[a]["cond"]) < float(rooms[b]["cond"]))
	var n := 0
	for k in keys:
		var r: Dictionary = rooms[k]
		var c := repair_cost(r)
		if gold < c:
			break
		gold -= c
		r["cond"] = 100.0
		stat_add("repairs")
		n += 1
	if n > 0:
		add_xp(5.0 * float(n))
		toast.emit("%d rooms cleansed" % n if n == keys.size() else "%d of %d rooms cleansed (not enough gold for the rest)" % [n, keys.size()])
		recompute()
		changed.emit()
	elif keys.is_empty():
		toast.emit("Every room is free of curses")
	else:
		toast.emit("Not enough gold to cleanse")
	return n

func repair_room(key: String) -> bool:
	if not rooms.has(key):
		return false
	var r: Dictionary = rooms[key]
	if float(r["cond"]) >= 99.5:
		toast.emit("This room is free of curses")
		return false
	var c := repair_cost(r)
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= c
	r["cond"] = 100.0
	stat_add("repairs")
	add_xp(5.0)
	toast.emit("Curse cleansed")
	recompute()
	changed.emit()
	return true

func respond_emergency(key: String) -> bool:
	if not rooms.has(key):
		return false
	var r: Dictionary = rooms[key]
	if String(r["em"]) == "":
		return false
	var c := respond_cost(r)
	if gold < c:
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= c
	r["em"] = ""
	r["em_left"] = 0.0
	r["happy"] = minf(100.0, float(r["happy"]) + 10.0)
	stat_add("responds")
	add_xp(10.0)
	if _rng.randf() < 0.35:
		shards += 1
		toast.emit("Emergency handled! +1 Soul Shard")
	else:
		toast.emit("Emergency handled!")
	recompute()
	changed.emit()
	return true

## Older saves: homes became 3 units wide and the lift now splits the floor.
## Rooms that no longer fit are moved to a free valid spot, else refunded.
func _migrate_layout() -> void:
	var moved := 0
	var refunded := 0.0
	var keys := rooms.keys()
	keys.sort_custom(func(a, b) -> bool: return room_width(String(rooms[a]["id"])) > room_width(String(rooms[b]["id"])))
	var placed := {}
	var pending: Array = []
	for k in keys:
		var r: Dictionary = rooms[k]
		r["lvl"] = mini(int(r["lvl"]), MAX_STARS)
		pending.append(r)
	rooms.clear()
	for r in pending:
		var id := String(r["id"])
		var lvl := int(r["level"])
		var sl := int(r["slot"])
		if _spot_free(id, lvl, sl):
			rooms[key_of(lvl, sl)] = r
			continue
		var spot := _find_spot(id, lvl)
		if spot.x != 99999:
			r["level"] = spot.x
			r["slot"] = spot.y
			r["building"] = false
			rooms[key_of(spot.x, spot.y)] = r
			moved += 1
		else:
			refunded += def_num(room_def(id), "cost") * float(int(r["lvl"]))
	if refunded > 0.0:
		gold += refunded
	if moved > 0 or refunded > 0.0:
		layout_note = "The tower was rebuilt around the new central lift: %d rooms moved%s." % [moved, (", %d gold refunded" % int(refunded)) if refunded > 0.0 else ""]

var layout_note: String = ""

func _spot_free(id: String, level: int, slot: int) -> bool:
	if level == 0 or not floor_exists(level) or slot < 0 or slot + room_width(id) > SLOTS:
		return false
	if wing_rule(id, level, slot) != "":
		return false
	var zone := String(room_def(id).get("zone", "above"))
	if (zone == "above" and level < 0) or (zone == "below" and level > 0):
		return false
	for s in range(slot, slot + room_width(id)):
		if occupant(level, s) != "":
			return false
	return true

func _find_spot(id: String, prefer: int) -> Vector2i:
	var levels: Array = [prefer]
	for dlv in range(1, 200):
		levels.append(prefer + dlv)
		levels.append(prefer - dlv)
	for lv in levels:
		if int(lv) < bottom or int(lv) > top:
			continue
		for sl in range(SLOTS):
			if _spot_free(id, int(lv), sl):
				return Vector2i(int(lv), sl)
	return Vector2i(99999, 0)

func demolish_room(key: String) -> bool:
	if not rooms.has(key):
		return false
	var r: Dictionary = rooms[key]
	var refund := def_num(room_def(String(r["id"])), "cost") * 0.4
	for i in range(jobs.size() - 1, -1, -1):
		var j: Dictionary = jobs[i]
		if (String(j["kind"]) == "room" or String(j["kind"]) == "upgrade") and int(j["level"]) == int(r["level"]) and int(j["slot"]) == int(r["slot"]):
			jobs.remove_at(i)
	rooms.erase(key)
	gold += refund
	toast.emit("Demolished (+%d gold)" % int(refund))
	recompute()
	changed.emit()
	return true

func rush_cost(job: Dictionary) -> int:
	return maxi(1, int(ceil(float(job["left"]) / 30.0)))

func rush_job(index: int) -> bool:
	if index < 0 or index >= jobs.size():
		return false
	var j: Dictionary = jobs[index]
	var c := rush_cost(j)
	if shards < c:
		toast.emit("Not enough Soul Shards (%d)" % c)
		return false
	shards -= c
	j["left"] = 0.0
	_advance_jobs(0.0, true)
	recompute()
	changed.emit()
	return true

# ---------------------------------------------------------------- neighbours
func neighbour_keys(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var level := int(r["level"])
	var slot := int(r["slot"])
	var w := room_width(String(r["id"]))
	var left := occupant(level, slot - 1) if slot > 0 else ""
	var right := occupant(level, slot + w) if slot + w < SLOTS else ""
	for k in [left, right]:
		if k != "" and not out.has(k):
			out.append(k)
	for dl in [-1, 1]:
		for s in range(slot, slot + w):
			var k2 := occupant(level + dl, s)
			if k2 != "" and not out.has(k2):
				out.append(k2)
	return out

func _likes_of(id: String) -> Array:
	var d := room_def(id)
	var likes: Array = d.get("likes", [])
	return likes

func synergy_count(r: Dictionary) -> int:
	var my_id := String(r["id"])
	var my_base := String(room_def(my_id).get("base", my_id))
	var likes := _likes_of(my_id)
	var n := 0
	for k in neighbour_keys(r):
		var o: Dictionary = rooms[k]
		if not is_finished(o):
			continue
		var oid := String(o["id"])
		var obase := String(room_def(oid).get("base", oid))
		if likes.has(obase) or _likes_of(oid).has(my_base):
			n += 1
	return n

func leisure_bonus(r: Dictionary) -> float:
	var b := 0.0
	for k in neighbour_keys(r):
		var o: Dictionary = rooms[k]
		if is_finished(o) and String(o["em"]) == "":
			b += def_num(room_def(String(o["id"])), "happy")
	return b

# ---------------------------------------------------------------- modifiers
## Sums relic and buff effects into one dictionary.
func _compute_mods() -> void:
	mods = {}
	for rid in relics:
		var it := item_def(String(rid))
		if it.has("effect"):
			var e: Dictionary = it["effect"]
			mods[String(e["stat"])] = float(mods.get(String(e["stat"]), 0.0)) + float(e["value"])
	for b in buffs:
		mods[String(b["stat"])] = float(mods.get(String(b["stat"]), 0.0)) + float(b["value"])

func mod(stat: String) -> float:
	return float(mods.get(stat, 0.0))

func relic_slots() -> int:
	return 3 + 2 * count_rooms("hall_relics", true)

# ---------------------------------------------------------------- simulation
func recompute() -> void:
	_compute_mods()
	mana_supply = 0.0
	mana_demand = 0.0
	blood_supply = 0.0
	blood_demand = 0.0
	residents = 0
	visitors = 5
	global_income = 0.0
	global_happy = 0.0
	ward = mod("ward")
	bonus_workers = 0
	var commerce := 0
	var landmarks := 0
	var happy_sum := 0.0
	var happy_n := 0
	for k in rooms:
		var r: Dictionary = rooms[k]
		if not is_finished(r):
			continue
		var d := room_def(String(r["id"]))
		var lvl := float(int(r["lvl"]))
		var cond_f := 1.0 if float(r["cond"]) >= 40.0 else 0.5
		var em_f := 0.0 if String(r["em"]) != "" else 1.0
		mana_supply += def_num(d, "mana_prod") * (1.0 + 0.5 * (lvl - 1.0)) * cond_f * em_f * (1.0 + mod("mana"))
		blood_supply += def_num(d, "blood_prod") * (1.0 + 0.5 * (lvl - 1.0)) * cond_f * em_f * (1.0 + mod("blood"))
		mana_demand += def_num(d, "mana")
		blood_demand += def_num(d, "blood")
		ward += def_num(d, "ward")
		bonus_workers += int(def_num(d, "workers"))
		global_income += def_num(d, "global_income")
		global_happy += def_num(d, "global_happy")
		visitors += int(def_num(d, "visitors"))
		var cat := String(d.get("cat", ""))
		if cat == "dwelling" and not lease_of(r).is_empty():
			residents += int(def_num(d, "residents") * (1.0 + 0.5 * (lvl - 1.0)))
			happy_sum += float(r["happy"])
			happy_n += 1
		elif cat == "commerce":
			commerce += 1
		elif cat == "landmark":
			landmarks += 1
	ward = minf(ward, 0.75)
	avg_happy = happy_sum / float(happy_n) if happy_n > 0 else 0.0
	var util_eff := utility_efficiency()
	var customers := float(residents + visitors)
	var cust_f := clampf(0.25 + customers / maxf(1.0, float(commerce) * 6.0), 0.25, 1.6)
	var buff_income := 1.0 + global_income + mod("income")
	income_rate = 0.0
	rent_rate = 0.0
	room_income.clear()
	for k in rooms:
		var r: Dictionary = rooms[k]
		if is_finished(r) and not r.has("lease"):
			_ensure_lease(r)
		if not is_finished(r) or String(r["em"]) != "":
			room_income[k] = 0.0
			continue
		var d := room_def(String(r["id"]))
		var lvl := float(int(r["lvl"]))
		var lvl_mult := 1.0 + 0.6 * (lvl - 1.0)
		var cond_f := 1.0 if float(r["cond"]) >= 40.0 else 0.5
		var syn := 1.0 + 0.25 * float(synergy_count(r))
		var cat := String(d.get("cat", ""))
		var inc := 0.0
		if cat == "dwelling":
			# rent arrives as bills (see leases); show the average per second
			var l := lease_of(r)
			if l.is_empty():
				room_income[k] = 0.0
				continue
			var sch: Dictionary = RENT_SCHEDULES[clampi(int(l.get("sched", 0)), 0, RENT_SCHEDULES.size() - 1)]
			room_income[k] = rent_base(r) * float(l["offer"]) * float(sch["mult"]) * cond_f * util_eff
			rent_rate += float(room_income[k])
			continue
		elif cat == "commerce":
			inc = def_num(d, "income") * cust_f * syn * (1.0 + mod("income_commerce"))
		elif cat == "leisure":
			inc = def_num(d, "income") * syn * (1.0 + mod("income_leisure"))
		else:
			inc = def_num(d, "income") * syn
		inc *= lvl_mult * cond_f * util_eff * buff_income
		room_income[k] = inc
		income_rate += inc
	score = float(top) * 3.0 + float(-bottom) * 2.0 + float(residents) * 0.6 + avg_happy * 0.4 + float(landmarks) * 20.0
	var thresholds := [40.0, 110.0, 250.0, 500.0]
	rating = 1
	for t in thresholds:
		if score >= float(t):
			rating += 1

func utility_efficiency() -> float:
	var m := 1.0 if mana_demand <= mana_supply or mana_demand <= 0.0 else mana_supply / mana_demand
	var b := 1.0 if blood_demand <= blood_supply or blood_demand <= 0.0 else blood_supply / blood_demand
	return minf(m, b)

func _process(delta: float) -> void:
	if OS.has_feature("nogame"):
		return
	_acc += delta
	var stepped := false
	while _acc >= SIM_STEP:
		_acc -= SIM_STEP
		step(SIM_STEP)
		stepped = true
	if stepped:
		changed.emit()
	if autosave_enabled:
		_save_acc += delta
		if _save_acc >= AUTOSAVE_INTERVAL_SECONDS:
			_save_acc = 0.0
			save_game()

func step(dt: float) -> void:
	play_time += dt
	time_of_day = fmod(time_of_day + dt / DAY_LENGTH, 1.0)
	_advance_jobs(dt * (1.0 + mod("build")), false)
	var util_eff := utility_efficiency()
	var reach := lift_reach()
	for k in rooms:
		var r: Dictionary = rooms[k]
		if not is_finished(r):
			continue
		r["cond"] = maxf(0.0, float(r["cond"]) - DECAY_PER_SEC * dt * (1.0 - ward))
		if String(r["em"]) != "":
			r["em_left"] = float(r["em_left"]) - dt
			if float(r["em_left"]) <= 0.0:
				_emergency_failed(k)
		var d := room_def(String(r["id"]))
		if String(d.get("cat", "")) == "dwelling":
			var target := 50.0 + leisure_bonus(r) + 10.0 * float(synergy_count(r)) + global_happy
			target -= maxf(0.0, float(absi(int(r["level"])) - reach)) * 4.0
			if float(r["cond"]) < 40.0:
				target -= 30.0
			target -= (1.0 - util_eff) * 45.0
			if String(r["em"]) != "":
				target -= 25.0
			target = clampf(target, 0.0, 100.0)
			r["happy"] = move_toward(float(r["happy"]), target, 2.0 * dt)
	_tick_buffs(dt)
	_tick_leases(dt)
	recompute()
	var earned := income_rate * dt
	gold += earned
	stat_add("earned", earned)
	_maybe_emergency(dt)
	_shard_income(dt)
	_regen_torches(dt)
	_regen_arcade(dt)
	_tick_farm(dt)
	_tick_harvest(dt)
	_tick_market(dt)
	_check_quests()

func _tick_buffs(dt: float) -> void:
	for i in range(buffs.size() - 1, -1, -1):
		var b: Dictionary = buffs[i]
		b["left"] = float(b["left"]) - dt
		if float(b["left"]) <= 0.0:
			buffs.remove_at(i)
			toast.emit("%s has worn off" % String(b["name"]))

func _shard_income(dt: float) -> void:
	var per_min := 0.0
	for k in rooms:
		var r: Dictionary = rooms[k]
		if is_finished(r):
			per_min += def_num(room_def(String(r["id"])), "shards_per_min")
	if per_min <= 0.0:
		return
	shard_timer += dt * per_min
	while shard_timer >= 60.0:
		shard_timer -= 60.0
		shards += 1

func _advance_jobs(dt: float, instant_only: bool) -> void:
	var active := 0
	var finished: Array = []
	for j in jobs:
		if active >= total_workers():
			break
		active += 1
		if not instant_only:
			j["left"] = float(j["left"]) - dt
		if float(j["left"]) <= 0.0:
			finished.append(j)
	for j in finished:
		jobs.erase(j)
		_finish_job(j)

func _finish_job(j: Dictionary) -> void:
	var kind := String(j["kind"])
	var level := int(j["level"])
	if kind == "floor":
		top = maxi(top, level)
		add_xp(15.0 + 2.0 * float(level))
		toast.emit("Floor %s complete" % floor_label(level))
	elif kind == "crypt":
		bottom = mini(bottom, level)
		add_xp(25.0 + 4.0 * float(-level))
		toast.emit("Crypt %s excavated" % floor_label(level))
	else:
		var k := key_of(level, int(j["slot"]))
		if rooms.has(k):
			var r: Dictionary = rooms[k]
			var d := room_def(String(r["id"]))
			r["building"] = false
			if kind == "upgrade":
				r["lvl"] = int(r["lvl"]) + 1
				r["cond"] = 100.0
				stat_add("upgrades")
				add_xp(10.0 + sqrt(def_num(d, "cost")) * 0.3)
				toast.emit("%s reached level %d" % [String(d["name"]), int(r["lvl"])])
			else:
				stat_add("built")
				stat_add("built_cat_" + String(d["cat"]))
				stat_add("built_" + String(d["id"]))
				if d.has("base") and String(d["base"]) != String(d["id"]):
					stat_add("built_" + String(d["base"]))
				add_xp(10.0 + sqrt(def_num(d, "cost")) * 0.5)
				toast.emit("%s is open" % String(d["name"]))
				_ensure_lease(r)
	recompute()
	job_finished.emit(kind, level)

func _maybe_emergency(dt: float) -> void:
	var finished_keys: Array = []
	for k in rooms:
		var r: Dictionary = rooms[k]
		if is_finished(r) and String(r["em"]) == "":
			finished_keys.append(k)
	if finished_keys.size() < 3:
		return
	var chance := EMERGENCY_CHANCE_PER_SEC * dt * (1.0 - ward)
	if _rng.randf() >= chance:
		return
	trigger_emergency(String(finished_keys[_rng.randi_range(0, finished_keys.size() - 1)]))

func trigger_emergency(key: String, kind: String = "") -> void:
	if not rooms.has(key):
		return
	var r: Dictionary = rooms[key]
	if kind == "":
		var options: Array = ["ghoul", "hellfire", "poltergeist"]
		if int(r["level"]) < 0:
			options.append("blood_leak")
		kind = String(options[_rng.randi_range(0, options.size() - 1)])
	r["em"] = kind
	r["em_left"] = EMERGENCY_TIME
	emergency_started.emit(key)
	toast.emit("EMERGENCY: %s on %s!" % [String(EMERGENCIES[kind]), floor_label(int(r["level"]))])

func _emergency_failed(key: String) -> void:
	var r: Dictionary = rooms[key]
	r["em"] = ""
	r["em_left"] = 0.0
	r["cond"] = minf(float(r["cond"]), 15.0)
	r["happy"] = maxf(0.0, float(r["happy"]) - 35.0)
	for k in neighbour_keys(r):
		var o: Dictionary = rooms[k]
		o["happy"] = maxf(0.0, float(o["happy"]) - 15.0)
		o["cond"] = maxf(0.0, float(o["cond"]) - 20.0)
	toast.emit("Emergency ignored. %s is badly damaged" % floor_label(int(r["level"])))

func active_emergencies() -> Array[String]:
	var out: Array[String] = []
	for k in rooms:
		var r: Dictionary = rooms[k]
		if String(r["em"]) != "":
			out.append(String(k))
	return out

# ---------------------------------------------------------------- inventory
func add_item(id: String, count: int = 1, quiet: bool = false) -> void:
	if not items_data.has(id) or count <= 0:
		return
	inventory[id] = int(inventory.get(id, 0)) + count
	if String(item_def(id).get("kind", "")) != "seed":
		stat_add("collected", float(count))
	codex["seen_" + id] = true
	if not quiet:
		item_gained.emit(id, count)

func remove_item(id: String, count: int = 1) -> bool:
	if int(inventory.get(id, 0)) < count:
		return false
	inventory[id] = int(inventory[id]) - count
	if int(inventory[id]) <= 0:
		inventory.erase(id)
	return true

func item_count(id: String) -> int:
	return int(inventory.get(id, 0))

func item_value(id: String) -> float:
	var it := item_def(id)
	var v: float = RARITY_VALUE[clampi(int(it.get("rarity", 0)), 0, 4)]
	var kind := String(it.get("kind", ""))
	if kind == "seed":
		v *= 0.4
	elif kind == "crop":
		v *= 0.8
	elif kind == "food":
		v *= 2.6
	elif kind != "material":
		v *= 1.5
	return v

# ---------------------------------------------------------------- seeds & cooking
## Seeds sold at the Seed Shop (always in stock), unlocked by tower level.
func shop_seeds() -> Array:
	var out: Array = []
	for id in base_item_ids:
		var it := item_def(id)
		if String(it.get("kind", "")) == "seed":
			out.append(id)
	return out

func seed_unlocked(id: String) -> bool:
	return int(item_def(id).get("rarity", 0)) <= 1 + tower_level / 6

func seed_price(id: String) -> int:
	return int(round(item_value(id) * 3.0 * (1.0 + 0.04 * float(tower_level))))

func buy_seed(id: String, count: int = 1) -> bool:
	if not seed_unlocked(id):
		toast.emit("Reach a higher tower level to buy this seed")
		return false
	var c := seed_price(id) * count
	if gold < float(c):
		toast.emit("Not enough gold (%d)" % c)
		return false
	gold -= float(c)
	add_item(id, count, true)
	stat_add("bought", float(count))
	toast.emit("Bought %d %s" % [count, String(item_def(id)["name"])])
	changed.emit()
	return true

## A dish can be cooked when the seeds for its ingredients can be bought.
func recipe_reachable(id: String) -> bool:
	for ing in item_def(id).get("recipe", []):
		var ok := false
		for sid in shop_seeds():
			if String(item_def(sid).get("grows", "")) == String(ing) and seed_unlocked(sid):
				ok = true
		if not ok:
			return false
	return true

func recipes() -> Array:
	var out: Array = []
	for id in base_item_ids:
		if String(item_def(id).get("kind", "")) == "food":
			out.append(id)
	return out

func recipe_for(a: String, b: String) -> String:
	for id in recipes():
		var r: Array = item_def(id)["recipe"]
		if (String(r[0]) == a and String(r[1]) == b) or (String(r[0]) == b and String(r[1]) == a):
			return id
	return ""

func can_cook(id: String) -> bool:
	var r: Array = item_def(id).get("recipe", [])
	if r.size() != 2:
		return false
	if String(r[0]) == String(r[1]):
		return item_count(String(r[0])) >= 2
	return item_count(String(r[0])) >= 1 and item_count(String(r[1])) >= 1

func cook(id: String) -> bool:
	if not can_cook(id):
		toast.emit("Missing ingredients")
		return false
	var r: Array = item_def(id)["recipe"]
	remove_item(String(r[0]))
	remove_item(String(r[1]))
	add_item(id, 1, true)
	stat_add("cooked")
	stat_add("cooked_" + id)
	codex["seen_" + id] = true
	add_xp(6.0 + 6.0 * float(int(item_def(id).get("rarity", 0))))
	toast.emit("You cooked %s" % String(item_def(id)["name"]))
	changed.emit()
	return true

func pick_item_by_rarity(pool: Array, luck: float) -> String:
	if pool.is_empty():
		return ""
	var weights: Array = []
	for id in pool:
		var r := int(item_def(String(id)).get("rarity", 0))
		weights.append([1.0, 0.35, 0.12, 0.04, 0.012][r] * (1.0 + luck * float(r)))
	var total := 0.0
	for w in weights:
		total += float(w)
	var roll := _rng.randf() * total
	for i in range(pool.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return String(pool[i])
	return String(pool[0])

## Rooms produce materials from their yield list over time.
func _tick_harvest(dt: float) -> void:
	harvest_timer += dt
	if harvest_timer < HARVEST_INTERVAL:
		return
	harvest_timer -= HARVEST_INTERVAL
	var gained := 0
	for k in rooms:
		var r: Dictionary = rooms[k]
		if not is_finished(r) or String(r["em"]) != "" or float(r["cond"]) < 40.0:
			continue
		var d := room_def(String(r["id"]))
		var pool: Array = d.get("yields", [])
		if pool.is_empty() or _rng.randf() > 0.3:
			continue
		var id := pick_item_by_rarity(pool, 0.4 * float(int(d.get("tier", 1)) - 1) + 0.2 * float(int(r["lvl"]) - 1))
		add_item(id, 1, true)
		gained += 1
	if gained > 0:
		toast.emit("Your rooms produced %d material%s" % [gained, "s" if gained > 1 else ""])

# ---------------------------------------------------------------- farming
func farm_speed() -> float:
	return 1.0 + 0.15 * float(count_family("shadow_garden"))

func plant(plot_index: int, seed_id: String) -> bool:
	if plot_index < 0 or plot_index >= plots.size():
		return false
	var p: Dictionary = plots[plot_index]
	if String(p["seed"]) != "":
		toast.emit("This plot is already growing")
		return false
	var s := item_def(seed_id)
	if String(s.get("kind", "")) != "seed" or not remove_item(seed_id):
		toast.emit("You have no such seed")
		return false
	p["seed"] = seed_id
	p["total"] = float(s["grow_time"])
	p["left"] = float(s["grow_time"])
	stat_add("planted")
	changed.emit()
	return true

func _tick_farm(dt: float) -> void:
	for p in plots:
		if String(p["seed"]) != "" and float(p["left"]) > 0.0:
			p["left"] = maxf(0.0, float(p["left"]) - dt * farm_speed())

func harvest_plot(plot_index: int) -> bool:
	if plot_index < 0 or plot_index >= plots.size():
		return false
	var p: Dictionary = plots[plot_index]
	if String(p["seed"]) == "" or float(p["left"]) > 0.0:
		return false
	var s := item_def(String(p["seed"]))
	var amount := int(s["yield"]) + (1 if _rng.randf() < 0.25 else 0)
	add_item(String(s["grows"]), amount)
	if _rng.randf() < 0.35:
		add_item(String(s["id"]), 1, true)
	stat_add("harvested", float(amount))
	add_xp(4.0 + 6.0 * float(int(s["rarity"])))
	p["seed"] = ""
	p["left"] = 0.0
	toast.emit("Harvested %d %s" % [amount, String(item_def(String(s["grows"]))["name"])])
	changed.emit()
	return true

# ---------------------------------------------------------------- market
func _refresh_market() -> void:
	market_stock = []
	var pool: Array = []
	for id in base_item_ids:
		var it := item_def(id)
		if int(it["rarity"]) <= mini(4, 1 + int(float(tower_level) / 5.0)):
			pool.append(id)
	for i in range(6):
		var id := String(pool[_rng.randi_range(0, pool.size() - 1)])
		var price := roundf(item_value(id) * _rng.randf_range(1.3, 2.2))
		market_stock.append({"id": id, "price": price, "qty": _rng.randi_range(1, 4)})
	market_demand = {}
	for i in range(4):
		market_demand[String(base_item_ids[_rng.randi_range(0, base_item_ids.size() - 1)])] = snappedf(_rng.randf_range(1.4, 2.5), 0.1)

func _tick_market(dt: float) -> void:
	market_timer += dt
	if market_timer >= MARKET_REFRESH:
		market_timer = 0.0
		_refresh_market()
		toast.emit("The Black Market has new wares")

func market_eta() -> float:
	return MARKET_REFRESH - market_timer

func sell_price(id: String) -> float:
	var bonus := 1.0 + 0.1 * float(count_family("bone_market")) + 0.1 * float(count_family("soul_bank"))
	return roundf(item_value(id) * float(market_demand.get(id, 1.0)) * bonus)

func sell_item(id: String, count: int = 1) -> bool:
	if relics.has(id) and item_count(id) <= count:
		relics.erase(id)
	if not remove_item(id, count):
		return false
	var got := sell_price(id) * float(count)
	gold += got
	stat_add("sold", float(count))
	toast.emit("Sold for %d gold" % int(got))
	recompute()
	changed.emit()
	return true

func buy_item(index: int) -> bool:
	if index < 0 or index >= market_stock.size():
		return false
	var s: Dictionary = market_stock[index]
	if int(s["qty"]) <= 0:
		toast.emit("Sold out")
		return false
	if gold < float(s["price"]):
		toast.emit("Not enough gold (%d)" % int(s["price"]))
		return false
	gold -= float(s["price"])
	s["qty"] = int(s["qty"]) - 1
	add_item(String(s["id"]), 1)
	stat_add("bought")
	changed.emit()
	return true

# ---------------------------------------------------------------- alchemy
func alchemy_luck() -> float:
	return 0.04 * float(count_family("alchemy_lab")) + mod("luck")

func preview_craft(a: String, b: String) -> Dictionary:
	var key := Alchemy.pair_key(a, b)
	if codex.has(key):
		return item_def(String(codex[key]))
	return {}

func craft(a: String, b: String) -> Dictionary:
	if a == b and item_count(a) < 2:
		toast.emit("You need two of that item")
		return {}
	var dish := recipe_for(a, b)
	if dish != "":
		if cook(dish):
			return item_def(dish)
		return {}
	if item_count(a) < 1 or item_count(b) < 1:
		toast.emit("Missing ingredients")
		return {}
	var da := item_def(a)
	var db := item_def(b)
	var cost := Alchemy.craft_cost(da, db)
	if gold < cost:
		toast.emit("Not enough gold (%d)" % cost)
		return {}
	gold -= cost
	remove_item(a)
	remove_item(b)
	if relics.has(a) and item_count(a) == 0:
		relics.erase(a)
	if relics.has(b) and item_count(b) == 0:
		relics.erase(b)
	var key := Alchemy.pair_key(a, b)
	var result: Dictionary
	if codex.has(key) and items_data.has(String(codex[key])):
		result = item_def(String(codex[key]))
	else:
		result = Alchemy.combine(da, db, alchemy_luck())
		custom_items[String(result["id"])] = result
		items_data[String(result["id"])] = result
		codex[key] = String(result["id"])
		stat_add("discoveries")
	add_item(String(result["id"]), 1, true)
	stat_add("crafted")
	for r in range(int(result["rarity"]) + 1):
		stat_add("crafted_r%d" % r)
	add_xp(8.0 + 12.0 * float(int(result["rarity"])) * float(int(result["rarity"]) + 1))
	recompute()
	changed.emit()
	return result

## Use a crafted item: drink a potion, equip a relic, or learn a blueprint.
func use_item(id: String) -> bool:
	var it := item_def(id)
	match String(it.get("kind", "")):
		"food":
			if not remove_item(id):
				return false
			var mins := 2.0 + float(int(it.get("rarity", 0)))
			buffs.append({"stat": "income", "value": 0.05 + 0.05 * float(int(it.get("rarity", 0))), "left": mins * 60.0, "name": String(it["name"])})
			toast.emit("Delicious! %s boosts income for %d min" % [String(it["name"]), int(mins)])
		"potion":
			if not remove_item(id):
				return false
			var e: Dictionary = it["effect"]
			buffs.append({"stat": String(e["stat"]), "value": float(e["value"]), "left": float(e["duration"]), "name": String(it["name"])})
			toast.emit("The %s takes hold" % String(it["name"]))
		"relic":
			if relics.has(id):
				relics.erase(id)
				toast.emit("Relic unequipped")
			else:
				if item_count(id) < 1:
					return false
				if relics.size() >= relic_slots():
					toast.emit("All relic slots are full (%d)" % relic_slots())
					return false
				relics.append(id)
				toast.emit("Relic equipped")
		"blueprint":
			if not remove_item(id):
				return false
			var room: Dictionary = (it["room"] as Dictionary).duplicate(true)
			custom_rooms[String(room["id"])] = room
			_register_room(room)
			add_xp(40.0)
			toast.emit("New building learned: %s" % String(room["name"]))
		_:
			return false
	recompute()
	changed.emit()
	return true

# ---------------------------------------------------------------- collection
func collection_sets() -> Array:
	var sets: Array = []
	for r in range(5):
		var ids: Array = []
		for id in base_item_ids:
			var it := item_def(id)
			if int(it["rarity"]) == r and String(it["kind"]) == "material":
				ids.append(id)
		sets.append({"key": "set_r%d" % r, "name": "%s Collection" % Alchemy.RARITY_NAMES[r], "ids": ids, "gold": 1000.0 * pow(4.0, float(r)), "shards": 2 + 3 * r})
	return sets

func collection_progress(s: Dictionary) -> int:
	var n := 0
	for id in s["ids"]:
		if codex.has("seen_" + String(id)):
			n += 1
	return n

func claim_collection(s: Dictionary) -> bool:
	var key := String(s["key"])
	if collection_claimed.has(key) or collection_progress(s) < (s["ids"] as Array).size():
		return false
	collection_claimed[key] = true
	gold += float(s["gold"])
	shards += int(s["shards"])
	add_xp(100.0)
	toast.emit("%s complete! +%d gold" % [String(s["name"]), int(s["gold"])])
	changed.emit()
	return true

# ---------------------------------------------------------------- dungeon
func max_torches() -> int:
	return 3 + count_rooms("catacomb_gate", true) * 2 + count_family("chapel_ash") + int(mod("torches"))

func hero_max_hp() -> float:
	var hp := 100.0 + 20.0 * float(count_family("chapel_ash")) + 15.0 * float(count_family("blood_bath")) + 10.0 * float(count_family("shadow_garden")) + 4.0 * float(tower_level)
	return roundf(hp * (1.0 + mod("hero_hp")))

func hero_attack() -> float:
	var atk := 12.0 + 4.0 * float(count_family("fighting_pit")) + 3.0 * float(count_family("cursed_smithy")) + 2.0 * float(count_family("alchemy_lab")) + float(tower_level)
	var flat := mod("hero_atk")
	if flat >= 1.0:
		atk += flat
	else:
		atk *= 1.0 + flat
	return roundf(atk)

func dungeon_max_depth() -> int:
	return maxi(1, -bottom)

func dungeon_loot_pool(depth: int) -> Array:
	var pool: Array = []
	for id in base_item_ids:
		var it := item_def(id)
		if String(it["kind"]) == "seed" and int(it["rarity"]) <= depth:
			pool.append(id)
		elif String(it["kind"]) == "material" and int(it["rarity"]) <= depth + 1:
			pool.append(id)
	return pool

## Loot table for DungeonRun: [id, rarity, name] entries.
func dungeon_loot_table(depth: int) -> Array:
	var out: Array = []
	for id in dungeon_loot_pool(depth):
		var it := item_def(String(id))
		out.append([String(id), int(it["rarity"]), String(it["name"])])
	return out

func use_torch() -> bool:
	if torches <= 0:
		toast.emit("No torches left. Wait for one to relight")
		return false
	torches -= 1
	changed.emit()
	return true

func _regen_torches(dt: float) -> void:
	if torches >= max_torches():
		torch_timer = 0.0
		return
	torch_timer += dt
	while torch_timer >= TORCH_REGEN_SECONDS and torches < max_torches():
		torch_timer -= TORCH_REGEN_SECONDS
		torches += 1

func torch_eta() -> float:
	if torches >= max_torches():
		return 0.0
	return TORCH_REGEN_SECONDS - torch_timer

func bank_dungeon(run: DungeonRun) -> void:
	gold += run.gold
	shards += run.shards
	for id in run.items:
		add_item(String(id), 1, true)
	stat_add("earned", run.gold)
	stat_add("dungeon_rooms", float(run.rooms_cleared))
	stat_add("bosses", float(run.bosses_slain))
	stat_add("hunted", float(run.kills))
	dungeon_best = maxi(dungeon_best, run.depth)
	add_xp(5.0 * float(run.rooms_cleared) + 50.0 * float(run.bosses_slain))
	recompute()
	changed.emit()

# ---------------------------------------------------------------- quests
func _fill_quests() -> void:
	while quests.size() < ACTIVE_QUESTS:
		if prologue_index < QuestGen.PROLOGUE.size():
			quests.append(QuestGen.from_prologue(prologue_index, self))
			prologue_index += 1
		else:
			var avoid: Array = []
			for q in quests:
				avoid.append(String(q.get("kind", "")))
			quests.append(QuestGen.generate(self, _rng, avoid))

func quest_progress(q: Dictionary) -> float:
	var v := stat_value(String(q["stat"]))
	if String(q["type"]) == "stat":
		return v - float(q.get("base", 0.0))
	return v

func _check_quests() -> void:
	var completed := false
	for i in range(quests.size() - 1, -1, -1):
		var q: Dictionary = quests[i]
		if quest_progress(q) >= float(q["target"]):
			quests.remove_at(i)
			gold += float(q["gold"])
			shards += int(q["shards"])
			quests_done += 1
			add_xp(float(q["xp"]))
			if _rng.randf() < 0.5:
				var pool := dungeon_loot_pool(1 + int(float(tower_level) / 5.0))
				add_item(pick_item_by_rarity(pool, 0.3), 1, true)
			quest_completed.emit(q)
			completed = true
	if completed or quests.size() < ACTIVE_QUESTS:
		_fill_quests()

# ---------------------------------------------------------------- save / load
func serialize() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"saved_unix": Time.get_unix_time_from_system(),
		"gold": gold, "shards": shards, "top": top, "bottom": bottom,
		"rooms": rooms, "jobs": jobs, "workers": workers, "lift_level": lift_level,
		"time_of_day": time_of_day, "play_time": play_time,
		"stats": stats, "shard_timer": shard_timer, "income_rate": income_rate,
		"torches": torches, "torch_timer": torch_timer, "dungeon_best": dungeon_best,
		"xmas_year": xmas_year, "side_quests": side_quests, "arcade_tokens": arcade_tokens, "arcade_timer": arcade_timer, "arcade_best": arcade_best, "realm": realm,
		"tower_level": tower_level, "xp": xp, "inventory": inventory,
		"custom_items": custom_items, "custom_rooms": custom_rooms, "codex": codex,
		"relics": relics, "buffs": buffs, "plots": plots,
		"market_stock": market_stock, "market_timer": market_timer, "market_demand": market_demand,
		"quests": quests, "prologue_index": prologue_index, "quests_done": quests_done,
		"harvest_timer": harvest_timer, "collection_claimed": collection_claimed,
	}

func deserialize(p: Dictionary) -> bool:
	if int(p.get("schema_version", 0)) != SCHEMA_VERSION:
		return false
	if not (p.get("rooms") is Dictionary) or not (p.get("jobs") is Array):
		return false
	_load_data()
	custom_items = p.get("custom_items", {})
	for id in custom_items:
		items_data[String(id)] = custom_items[id]
	custom_rooms = p.get("custom_rooms", {})
	for id in custom_rooms:
		_register_room(custom_rooms[id])
	gold = float(p.get("gold", 2500.0))
	shards = int(p.get("shards", 0))
	top = int(p.get("top", 1))
	bottom = int(p.get("bottom", -1))
	workers = int(p.get("workers", 2))
	lift_level = int(p.get("lift_level", 1))
	time_of_day = float(p.get("time_of_day", 0.35))
	play_time = float(p.get("play_time", 0.0))
	shard_timer = float(p.get("shard_timer", 0.0))
	torches = int(p.get("torches", 3))
	torch_timer = float(p.get("torch_timer", 0.0))
	dungeon_best = int(p.get("dungeon_best", 0))
	arcade_tokens = int(p.get("arcade_tokens", 5))
	xmas_year = int(p.get("xmas_year", 0))
	var sq = p.get("side_quests", [])
	side_quests = sq if sq is Array else []
	arcade_timer = float(p.get("arcade_timer", 0.0))
	var ab = p.get("arcade_best", {})
	arcade_best = ab if ab is Dictionary else {}
	realm = String(p.get("realm", "catacombs"))
	if not realm_unlocked(realm):
		realm = "catacombs"
	tower_level = int(p.get("tower_level", 1))
	ensure_endless(tower_level)
	xp = float(p.get("xp", 0.0))
	stats = p.get("stats", {})
	inventory = {}
	var inv: Dictionary = p.get("inventory", {})
	for id in inv:
		if items_data.has(String(id)):
			inventory[String(id)] = int(inv[id])
	codex = p.get("codex", {})
	relics = p.get("relics", [])
	buffs = p.get("buffs", [])
	plots = p.get("plots", [])
	market_stock = p.get("market_stock", [])
	market_timer = float(p.get("market_timer", 0.0))
	market_demand = p.get("market_demand", {})
	quests = p.get("quests", [])
	prologue_index = int(p.get("prologue_index", 0))
	quests_done = int(p.get("quests_done", 0))
	harvest_timer = float(p.get("harvest_timer", 0.0))
	collection_claimed = p.get("collection_claimed", {})
	rooms = {}
	var raw_rooms: Dictionary = p["rooms"]
	for k in raw_rooms:
		var r: Dictionary = raw_rooms[k]
		if not rooms_data.has(String(r.get("id", ""))):
			continue
		r["level"] = int(r["level"])
		r["slot"] = int(r["slot"])
		r["lvl"] = int(r.get("lvl", 1))
		rooms[String(k)] = r
		if is_finished(r):
			_ensure_lease(r)
	_migrate_layout()
	jobs = []
	for j in p["jobs"]:
		var jd: Dictionary = j
		jd["level"] = int(jd["level"])
		jd["slot"] = int(jd["slot"])
		jobs.append(jd)
	if market_stock.is_empty():
		_refresh_market()
	recompute()
	_fill_quests()
	var saved_unix := float(p.get("saved_unix", 0.0))
	var away := clampf(Time.get_unix_time_from_system() - saved_unix, 0.0, MAX_OFFLINE_SECONDS)
	apply_offline(away, float(p.get("income_rate", 0.0)))
	return true

func apply_offline(seconds: float, rate: float) -> void:
	offline_report = {}
	if seconds < 60.0:
		return
	var earned := rate * seconds * OFFLINE_RATE
	gold += earned
	var done_before := jobs.size()
	var remaining := seconds
	while remaining > 0.0 and jobs.size() > 0:
		var chunk := minf(remaining, 5.0)
		_advance_jobs(chunk, false)
		remaining -= chunk
	for k in rooms:
		var r: Dictionary = rooms[k]
		if is_finished(r):
			r["cond"] = maxf(0.0, float(r["cond"]) - DECAY_PER_SEC * seconds * 0.5 * (1.0 - ward))
	_tick_farm(seconds)
	for b in buffs:
		b["left"] = float(b["left"]) - seconds
	buffs = buffs.filter(func(b: Dictionary) -> bool: return float(b["left"]) > 0.0)
	time_of_day = fmod(time_of_day + seconds / DAY_LENGTH, 1.0)
	recompute()
	_regen_torches(seconds)
	_regen_arcade(seconds)
	var rent := _tick_leases(seconds, true)
	earned += rent
	offline_report = {"seconds": seconds, "gold": earned, "jobs": done_before - jobs.size()}

func save_game() -> bool:
	var text := JSON.stringify(serialize())
	if FileAccess.file_exists(BACKUP_PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(BACKUP_PATH), ProjectSettings.globalize_path(PREVIOUS_BACKUP_PATH))
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH))
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true

func _read_payload(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return null
	return parsed

func load_game() -> bool:
	for path in [SAVE_PATH, BACKUP_PATH, PREVIOUS_BACKUP_PATH]:
		var payload: Variant = _read_payload(path)
		if payload is Dictionary and deserialize(payload):
			return true
	return false

func reset_game() -> void:
	for path in [SAVE_PATH, BACKUP_PATH, PREVIOUS_BACKUP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	new_game()
	changed.emit()

func _notification(what: int) -> void:
	if not autosave_enabled:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()
