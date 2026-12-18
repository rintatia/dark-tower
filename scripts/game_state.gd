extends Node
## Dark Tower — simulation core (autoload "Game").
## Pure game logic: economy, utilities, happiness, decay, emergencies,
## construction jobs, quests, rating, offline progress and saving.

signal changed
signal toast(message: String)
signal emergency_started(key: String)
signal job_finished(kind: String, level: int)

const SAVE_PATH := "user://dark_tower_save.json"
const BACKUP_PATH := "user://dark_tower_save.bak"
const PREVIOUS_BACKUP_PATH := "user://dark_tower_save.bak2"
const SCHEMA_VERSION := 1
const AUTOSAVE_INTERVAL_SECONDS := 30.0
const SLOTS := 3
const SIM_STEP := 0.5
const DAY_LENGTH := 180.0
const MAX_OFFLINE_SECONDS := 8.0 * 3600.0
const OFFLINE_RATE := 0.5
const DECAY_PER_SEC := 0.06
const EMERGENCY_CHANCE_PER_SEC := 0.006
const EMERGENCY_TIME := 25.0
const MAX_WORKERS := 8

const EMERGENCIES := {
	"ghoul": "Wabah Ghoul",
	"hellfire": "Api Neraka",
	"poltergeist": "Amukan Poltergeist",
	"blood_leak": "Kebocoran Darah",
}

var rooms_data: Dictionary = {}
var room_order: Array[String] = []

# --- persistent state ---
var gold: float = 2500.0
var shards: int = 3
var top: int = 1
var bottom: int = -1
var rooms: Dictionary = {}
var jobs: Array = []
var workers: int = 2
var lift_level: int = 1
var quest_index: int = 0
var time_of_day: float = 0.35
var play_time: float = 0.0
var stats: Dictionary = {"repairs": 0, "responds": 0, "built": 0, "earned": 0.0}
var shard_timer: float = 0.0
var torches: int = 3
var torch_timer: float = 0.0
var dungeon_best: int = 0

const TORCH_REGEN_SECONDS := 600.0

# --- derived (recomputed every step) ---
var mana_supply: float = 0.0
var mana_demand: float = 0.0
var blood_supply: float = 0.0
var blood_demand: float = 0.0
var residents: int = 0
var visitors: int = 0
var income_rate: float = 0.0
var avg_happy: float = 0.0
var rating: int = 1
var score: float = 0.0
var global_income: float = 0.0
var global_happy: float = 0.0
var ward: float = 0.0
var bonus_workers: int = 0
var room_income: Dictionary = {}

var offline_report: Dictionary = {}
var _acc: float = 0.0
var _save_acc: float = 0.0
var _rng := RandomNumberGenerator.new()
var autosave_enabled: bool = true

func _ready() -> void:
	_rng.randomize()
	_load_data()
	if not load_game():
		new_game()
	recompute()

func _load_data() -> void:
	var f := FileAccess.open("res://data/rooms.json", FileAccess.READ)
	if f == null:
		push_error("rooms.json missing")
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Array):
		push_error("rooms.json invalid")
		return
	rooms_data.clear()
	room_order.clear()
	for entry in parsed:
		var d: Dictionary = entry
		rooms_data[String(d["id"])] = d
		room_order.append(String(d["id"]))

func new_game() -> void:
	gold = 2500.0
	shards = 3
	top = 1
	bottom = -1
	rooms = {}
	jobs = []
	workers = 2
	lift_level = 1
	quest_index = 0
	time_of_day = 0.35
	play_time = 0.0
	stats = {"repairs": 0, "responds": 0, "built": 0, "earned": 0.0}
	torches = 3
	torch_timer = 0.0
	dungeon_best = 0
	# Starter crypt: one mana well and one blood cistern, already finished.
	_put_room("mana_well", -1, 0, false)
	_put_room("blood_cistern", -1, 1, false)
	_put_room("cultist_cell", 1, 0, false)
	recompute()

# ---------------------------------------------------------------- helpers
static func key_of(level: int, slot: int) -> String:
	return "%d:%d" % [level, slot]

func room_def(id: String) -> Dictionary:
	return rooms_data.get(id, {})

func def_num(d: Dictionary, field: String, fallback: float = 0.0) -> float:
	return float(d.get(field, fallback))

func room_width(id: String) -> int:
	return int(room_def(id).get("width", 1))

func floor_label(level: int) -> String:
	if level == 0:
		return "Gerbang"
	if level < 0:
		return "B%d" % (-level)
	return "L%d" % level

func floor_exists(level: int) -> bool:
	return level >= bottom and level <= top

## Returns the room key occupying a slot, or "" if empty.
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

func is_night() -> bool:
	return time_of_day < 0.22 or time_of_day > 0.78

func total_workers() -> int:
	return workers + bonus_workers

func lift_reach() -> int:
	return 4 + lift_level * 5

# ---------------------------------------------------------------- costs
func floor_cost() -> int:
	return int(round(300.0 * pow(1.32, float(top))))

func crypt_cost() -> int:
	return int(round(600.0 * pow(1.6, float(-bottom))))

func worker_cost() -> int:
	return int(round(1000.0 * pow(2.2, float(workers - 2))))

func lift_cost() -> int:
	return int(round(2000.0 * pow(3.0, float(lift_level - 1))))

func upgrade_cost(r: Dictionary) -> int:
	return int(round(def_num(room_def(String(r["id"])), "cost") * 0.8 * float(int(r["lvl"]))))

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

# ---------------------------------------------------------------- placement
func can_place(id: String, level: int, slot: int) -> String:
	var d := room_def(id)
	if d.is_empty():
		return "Ruangan tidak dikenal"
	if level == 0:
		return "Lantai gerbang tidak bisa diubah"
	if not floor_exists(level):
		return "Lantai belum dibangun"
	var zone := String(d.get("zone", "above"))
	if zone == "above" and level < 0:
		return "Hanya bisa di atas tanah"
	if zone == "below" and level > 0:
		return "Hanya bisa di ruang bawah tanah"
	if d.has("min_level") and level < int(d["min_level"]):
		return "Butuh lantai L%d ke atas" % int(d["min_level"])
	if d.has("max_level") and level > int(d["max_level"]):
		return "Butuh kedalaman B%d ke bawah" % (-int(d["max_level"]))
	var w := room_width(id)
	if slot + w > SLOTS:
		return "Ruangan terlalu lebar"
	for s in range(slot, slot + w):
		if occupant(level, s) != "":
			return "Slot sudah terisi"
	if bool(d.get("unique", false)) and count_rooms(id) > 0:
		return "Landmark ini sudah ada"
	if gold < def_num(d, "cost"):
		return "Emas tidak cukup"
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
		toast.emit("Lantai baru sedang dibangun")
		return false
	var c := floor_cost()
	if gold < c:
		toast.emit("Emas tidak cukup (%d)" % c)
		return false
	gold -= c
	var t := floor_time()
	jobs.append({"kind": "floor", "level": top + 1, "slot": -1, "left": t, "total": t})
	changed.emit()
	return true

func dig_crypt() -> bool:
	if floor_job_active("crypt"):
		toast.emit("Penggalian sedang berjalan")
		return false
	var c := crypt_cost()
	if gold < c:
		toast.emit("Emas tidak cukup (%d)" % c)
		return false
	gold -= c
	var t := crypt_time()
	jobs.append({"kind": "crypt", "level": bottom - 1, "slot": -1, "left": t, "total": t})
	changed.emit()
	return true

func hire_worker() -> bool:
	if workers >= MAX_WORKERS:
		toast.emit("Pekerja sudah maksimal")
		return false
	var c := worker_cost()
	if gold < c:
		toast.emit("Emas tidak cukup (%d)" % c)
		return false
	gold -= c
	workers += 1
	toast.emit("Gargoyle baru siap bekerja")
	changed.emit()
	return true

func upgrade_lift() -> bool:
	if lift_level >= 5:
		toast.emit("Lift sudah maksimal")
		return false
	var c := lift_cost()
	if gold < c:
		toast.emit("Emas tidak cukup (%d)" % c)
		return false
	gold -= c
	lift_level += 1
	toast.emit("Lift Tulang naik ke level %d" % lift_level)
	recompute()
	changed.emit()
	return true

func upgrade_room(key: String) -> bool:
	if not rooms.has(key):
		return false
	var r: Dictionary = rooms[key]
	if not is_finished(r):
		toast.emit("Masih dibangun")
		return false
	if int(r["lvl"]) >= 3:
		toast.emit("Level maksimal")
		return false
	var c := upgrade_cost(r)
	if gold < c:
		toast.emit("Emas tidak cukup (%d)" % c)
		return false
	gold -= c
	r["building"] = true
	var t := def_num(room_def(String(r["id"])), "time") * (1.0 + float(int(r["lvl"])))
	jobs.append({"kind": "upgrade", "level": int(r["level"]), "slot": int(r["slot"]), "left": t, "total": t})
	recompute()
	changed.emit()
	return true

func repair_room(key: String) -> bool:
	if not rooms.has(key):
		return false
	var r: Dictionary = rooms[key]
	if float(r["cond"]) >= 99.5:
		toast.emit("Ruangan masih bersih dari kutukan")
		return false
	var c := repair_cost(r)
	if gold < c:
		toast.emit("Emas tidak cukup (%d)" % c)
		return false
	gold -= c
	r["cond"] = 100.0
	stats["repairs"] = int(stats.get("repairs", 0)) + 1
	toast.emit("Kutukan disucikan")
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
		toast.emit("Emas tidak cukup (%d)" % c)
		return false
	gold -= c
	r["em"] = ""
	r["em_left"] = 0.0
	r["happy"] = minf(100.0, float(r["happy"]) + 10.0)
	stats["responds"] = int(stats.get("responds", 0)) + 1
	if _rng.randf() < 0.35:
		shards += 1
		toast.emit("Darurat teratasi! +1 Pecahan Jiwa")
	else:
		toast.emit("Darurat teratasi!")
	recompute()
	changed.emit()
	return true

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
	toast.emit("Dirobohkan (+%d emas)" % int(refund))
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
		toast.emit("Pecahan Jiwa tidak cukup (%d)" % c)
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

func synergy_count(r: Dictionary) -> int:
	var d := room_def(String(r["id"]))
	var likes: Array = d.get("likes", [])
	var n := 0
	for k in neighbour_keys(r):
		var o: Dictionary = rooms[k]
		if not is_finished(o):
			continue
		var oid := String(o["id"])
		var od := room_def(oid)
		var o_likes: Array = od.get("likes", [])
		if likes.has(oid) or o_likes.has(String(r["id"])):
			n += 1
	return n

func leisure_bonus(r: Dictionary) -> float:
	var b := 0.0
	for k in neighbour_keys(r):
		var o: Dictionary = rooms[k]
		if is_finished(o) and String(o["em"]) == "":
			b += def_num(room_def(String(o["id"])), "happy")
	return b

# ---------------------------------------------------------------- simulation
func recompute() -> void:
	mana_supply = 0.0
	mana_demand = 0.0
	blood_supply = 0.0
	blood_demand = 0.0
	residents = 0
	visitors = 5
	global_income = 0.0
	global_happy = 0.0
	ward = 0.0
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
		mana_supply += def_num(d, "mana_prod") * (1.0 + 0.5 * (lvl - 1.0)) * cond_f * em_f
		blood_supply += def_num(d, "blood_prod") * (1.0 + 0.5 * (lvl - 1.0)) * cond_f * em_f
		mana_demand += def_num(d, "mana")
		blood_demand += def_num(d, "blood")
		ward += def_num(d, "ward")
		bonus_workers += int(def_num(d, "workers"))
		global_income += def_num(d, "global_income")
		global_happy += def_num(d, "global_happy")
		visitors += int(def_num(d, "visitors"))
		var cat := String(d.get("cat", ""))
		if cat == "dwelling":
			residents += int(def_num(d, "residents") * (1.0 + 0.5 * (lvl - 1.0)))
			happy_sum += float(r["happy"])
			happy_n += 1
		elif cat == "commerce":
			commerce += 1
		elif cat == "landmark":
			landmarks += 1
	ward = minf(ward, 0.75)
	avg_happy = happy_sum / float(happy_n) if happy_n > 0 else 0.0
	var mana_eff := 1.0 if mana_demand <= mana_supply or mana_demand <= 0.0 else mana_supply / mana_demand
	var blood_eff := 1.0 if blood_demand <= blood_supply or blood_demand <= 0.0 else blood_supply / blood_demand
	var util_eff := minf(mana_eff, blood_eff)
	var customers := float(residents + visitors)
	var cust_f := clampf(0.25 + customers / maxf(1.0, float(commerce) * 6.0), 0.25, 1.6)
	income_rate = 0.0
	room_income.clear()
	for k in rooms:
		var r: Dictionary = rooms[k]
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
			var res := def_num(d, "residents") * (1.0 + 0.5 * (lvl - 1.0))
			inc = res * def_num(d, "rent") * (0.5 + float(r["happy"]) / 100.0) * syn
			if bool(d.get("nocturnal", false)) and is_night():
				inc *= 1.5
		elif cat == "commerce":
			inc = def_num(d, "income") * cust_f * syn
		else:
			inc = def_num(d, "income") * syn
		inc *= lvl_mult * cond_f * util_eff * (1.0 + global_income)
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
	_advance_jobs(dt, false)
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
	recompute()
	var earned := income_rate * dt
	gold += earned
	stats["earned"] = float(stats.get("earned", 0.0)) + earned
	_maybe_emergency(dt)
	_shard_income(dt)
	_regen_torches(dt)
	_check_quest()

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
		toast.emit("Lantai %s selesai" % floor_label(level))
	elif kind == "crypt":
		bottom = mini(bottom, level)
		toast.emit("Ruang bawah %s selesai digali" % floor_label(level))
	else:
		var k := key_of(level, int(j["slot"]))
		if rooms.has(k):
			var r: Dictionary = rooms[k]
			r["building"] = false
			if kind == "upgrade":
				r["lvl"] = int(r["lvl"]) + 1
				r["cond"] = 100.0
				toast.emit("%s naik ke level %d" % [String(room_def(String(r["id"]))["name"]), int(r["lvl"])])
			else:
				stats["built"] = int(stats.get("built", 0)) + 1
				toast.emit("%s selesai dibangun" % String(room_def(String(r["id"]))["name"]))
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
	toast.emit("DARURAT: %s di %s!" % [String(EMERGENCIES[kind]), floor_label(int(r["level"]))])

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
	toast.emit("Darurat tidak ditangani — %s rusak parah" % floor_label(int(r["level"])))

func active_emergencies() -> Array[String]:
	var out: Array[String] = []
	for k in rooms:
		var r: Dictionary = rooms[k]
		if String(r["em"]) != "":
			out.append(String(k))
	return out

# ---------------------------------------------------------------- dungeon
## All non-construction resources come from inside the tower: rents, shops,
## quests, emergencies and the catacomb dungeon below. There are no ads or
## purchases anywhere in the game.
func max_torches() -> int:
	return 3 + count_rooms("catacomb_gate", true) * 2 + count_rooms("chapel_ash", true)

func hero_max_hp() -> float:
	return 100.0 + 20.0 * float(count_rooms("chapel_ash", true)) + 15.0 * float(count_rooms("blood_bath", true)) + 10.0 * float(count_rooms("shadow_garden", true))

func hero_attack() -> float:
	return 12.0 + 4.0 * float(count_rooms("fighting_pit", true)) + 3.0 * float(count_rooms("cursed_smithy", true)) + 2.0 * float(count_rooms("alchemy_lab", true))

func dungeon_max_depth() -> int:
	return maxi(1, -bottom)

func use_torch() -> bool:
	if torches <= 0:
		toast.emit("Obor habis — tunggu obor menyala kembali")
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
	stats["earned"] = float(stats.get("earned", 0.0)) + run.gold
	stats["dungeon_rooms"] = int(stats.get("dungeon_rooms", 0)) + run.rooms_cleared
	stats["bosses"] = int(stats.get("bosses", 0)) + run.bosses_slain
	dungeon_best = maxi(dungeon_best, run.depth)
	recompute()
	changed.emit()

# ---------------------------------------------------------------- quests
const QUESTS := [
	{"text": "Bangun hingga lantai L2", "type": "top", "target": 2, "gold": 500, "shards": 0},
	{"text": "Tampung 8 penghuni", "type": "residents", "target": 8, "gold": 800, "shards": 1},
	{"text": "Bangun Kedai Jiwa Tersesat", "type": "room", "id": "tavern", "target": 1, "gold": 1000, "shards": 0},
	{"text": "Gali hingga kedalaman B2", "type": "depth", "target": 2, "gold": 1500, "shards": 2},
	{"text": "Jelajahi 5 ruangan Dungeon Katakomba", "type": "dungeon_rooms", "target": 5, "gold": 1500, "shards": 2},
	{"text": "Capai pendapatan 20 emas/detik", "type": "income", "target": 20, "gold": 2000, "shards": 0},
	{"text": "Miliki 3 pekerja gargoyle", "type": "workers", "target": 3, "gold": 2000, "shards": 1},
	{"text": "Sucikan 1 ruangan dari kutukan", "type": "repairs", "target": 1, "gold": 1000, "shards": 1},
	{"text": "Tangani 3 keadaan darurat", "type": "responds", "target": 3, "gold": 3000, "shards": 2},
	{"text": "Bangun hingga lantai L6", "type": "top", "target": 6, "gold": 5000, "shards": 0},
	{"text": "Naikkan Lift Tulang ke level 2", "type": "lift", "target": 2, "gold": 6000, "shards": 1},
	{"text": "Kalahkan bos Penjaga Katakomba", "type": "bosses", "target": 1, "gold": 8000, "shards": 3},
	{"text": "Bangun landmark Aula Relik Kuno", "type": "room", "id": "hall_relics", "target": 1, "gold": 10000, "shards": 5},
	{"text": "Tampung 40 penghuni", "type": "residents", "target": 40, "gold": 15000, "shards": 2},
	{"text": "Bangun hingga lantai L10", "type": "top", "target": 10, "gold": 25000, "shards": 5},
	{"text": "Bangun Singgasana Tulang", "type": "room", "id": "throne_bones", "target": 1, "gold": 50000, "shards": 10},
	{"text": "Raih rating menara 4 bintang", "type": "rating", "target": 4, "gold": 80000, "shards": 5},
	{"text": "Bangun Altar Bulan Darah", "type": "room", "id": "blood_moon_altar", "target": 1, "gold": 300000, "shards": 25},
]

func current_quest() -> Dictionary:
	if quest_index < QUESTS.size():
		return QUESTS[quest_index]
	var t := maxi(top + 5, 20 + (quest_index - QUESTS.size()) * 5)
	return {"text": "Bangun hingga lantai L%d" % t, "type": "top", "target": t, "gold": 20000 * (quest_index - QUESTS.size() + 1), "shards": 3}

func quest_progress(q: Dictionary) -> float:
	var t := String(q["type"])
	match t:
		"top": return float(top)
		"depth": return float(-bottom)
		"residents": return float(residents)
		"income": return income_rate
		"workers": return float(workers)
		"repairs": return float(int(stats.get("repairs", 0)))
		"responds": return float(int(stats.get("responds", 0)))
		"lift": return float(lift_level)
		"rating": return float(rating)
		"room": return float(count_rooms(String(q["id"]), true))
		"dungeon_rooms": return float(int(stats.get("dungeon_rooms", 0)))
		"bosses": return float(int(stats.get("bosses", 0)))
	return 0.0

func _check_quest() -> void:
	var q := current_quest()
	if quest_progress(q) >= float(q["target"]):
		gold += float(q["gold"])
		shards += int(q["shards"])
		quest_index += 1
		toast.emit("Misi selesai: %s (+%d emas)" % [String(q["text"]), int(q["gold"])])

# ---------------------------------------------------------------- save / load
func serialize() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"saved_unix": Time.get_unix_time_from_system(),
		"gold": gold, "shards": shards, "top": top, "bottom": bottom,
		"rooms": rooms, "jobs": jobs, "workers": workers, "lift_level": lift_level,
		"quest_index": quest_index, "time_of_day": time_of_day, "play_time": play_time,
		"stats": stats, "shard_timer": shard_timer, "income_rate": income_rate,
		"torches": torches, "torch_timer": torch_timer, "dungeon_best": dungeon_best,
	}

func deserialize(p: Dictionary) -> bool:
	if int(p.get("schema_version", 0)) != SCHEMA_VERSION:
		return false
	if not (p.get("rooms") is Dictionary) or not (p.get("jobs") is Array):
		return false
	gold = float(p.get("gold", 2500.0))
	shards = int(p.get("shards", 0))
	top = int(p.get("top", 1))
	bottom = int(p.get("bottom", -1))
	workers = int(p.get("workers", 2))
	lift_level = int(p.get("lift_level", 1))
	quest_index = int(p.get("quest_index", 0))
	time_of_day = float(p.get("time_of_day", 0.35))
	play_time = float(p.get("play_time", 0.0))
	shard_timer = float(p.get("shard_timer", 0.0))
	torches = int(p.get("torches", 3))
	torch_timer = float(p.get("torch_timer", 0.0))
	dungeon_best = int(p.get("dungeon_best", 0))
	var st: Variant = p.get("stats", {})
	stats = st if st is Dictionary else {}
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
	jobs = []
	for j in p["jobs"]:
		var jd: Dictionary = j
		jd["level"] = int(jd["level"])
		jd["slot"] = int(jd["slot"])
		jobs.append(jd)
	recompute()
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
	time_of_day = fmod(time_of_day + seconds / DAY_LENGTH, 1.0)
	recompute()
	_regen_torches(seconds)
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
