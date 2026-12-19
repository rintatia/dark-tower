class_name Crowd
extends RefCounted
## Living tower: residents and visitors walk, queue for the Bone Lift, ride it,
## visit shops, leave the tower through the gate and come back. The lift is
## demand-driven: it only moves to floors where someone waits or wants to go.

const FLOOR_H := 130.0
const WALK_SPEED := 46.0
const DOOR_TIME := 0.6
const STAIR_PATIENCE := 10.0
const STAIR_SEC_PER_FLOOR := 2.2
const MAX_AGENTS := 120

var rooms_x: float = 100.0
var tower_w: float = 1116.0
var lift_wait_x: float = 116.0
## Shaft edges: folk wait on their own side, so nobody steps into the
## rented home left of the lift except its tenants.
var shaft_l: float = 0.0
var shaft_r: float = 0.0
## World x of the balcony outside rental homes (0 = none).
var balcony_x: float = 0.0
var slot_w: float = 93.0
var lift_gap: float = 0.0
var wing_slots: int = 3

var agents: Array = []
var lift := {"pos": 1.0, "target": -999, "door": 0.0, "riders": [], "calls": {}, "dir": 0}
var _next_id: int = 1
var _sync_acc: float = 0.0
var _visitor_acc: float = 0.0
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 1337

func gate_x() -> float:
	return rooms_x + tower_w

static func floor_y(level: int) -> float:
	return -float(level) * FLOOR_H - 8.0

func lift_capacity() -> int:
	return 6 + 3 * mini(Game.lift_level, 12)

func lift_speed() -> float:
	return 2.4 + 0.7 * float(mini(Game.lift_level, 8))

# ------------------------------------------------------------------ update
func update(dt: float) -> void:
	_sync_acc += dt
	if _sync_acc >= 1.0:
		_sync_acc = 0.0
		_sync_residents()
	_spawn_visitors(dt)
	_update_lift(dt)
	for a in agents:
		_update_agent(a, dt)
		_update_emote(a, dt)
	_update_offers(dt)
	agents = agents.filter(func(a: Dictionary) -> bool: return not bool(a.get("gone", false)))

## Keep one walking resident per tenant (max 3 per home), remove orphans.
func _sync_residents() -> void:
	var by_home := {}
	for a in agents:
		if String(a["kind"]) == "resident":
			by_home[String(a["home"])] = int(by_home.get(String(a["home"]), 0)) + 1
	for a in agents:
		if String(a["kind"]) != "resident":
			continue
		if not Game.rooms.has(String(a["home"])):
			a["gone"] = true
			_drop_from_lift(a)
			continue
		# only the tenant (and family) may live in a rented room
		var lease: Dictionary = Game.lease_of(Game.rooms[String(a["home"])])
		if lease.is_empty() or String(lease["race"]) != String(a["race"]):
			if String(a["state"]) in ["ride", "stairs"]:
				continue
			a["gone"] = true
			_drop_from_lift(a)
			by_home[String(a["home"])] = int(by_home.get(String(a["home"]), 1)) - 1
	for k in Game.rooms:
		var r: Dictionary = Game.rooms[k]
		if not Game.is_finished(r):
			continue
		var d := Game.room_def(String(r["id"]))
		if String(d["cat"]) != "dwelling":
			continue
		var want := beds_for(d)
		if Game.lease_of(r).is_empty():
			want = 0
		var have := int(by_home.get(String(k), 0))
		while have < want and agents.size() < MAX_AGENTS:
			_spawn_resident(String(k), d)
			have += 1

func _room_span(key: String) -> Vector2:
	var r: Dictionary = Game.rooms[key]
	var x0 := rooms_x + float(int(r["slot"])) * slot_w + (lift_gap if int(r["slot"]) >= wing_slots else 0.0)
	var w := float(Game.room_width(String(r["id"]))) * slot_w
	return Vector2(x0 + 12.0, x0 + w - 12.0)

func _spawn_resident(home: String, d: Dictionary) -> void:
	var r: Dictionary = Game.rooms[home]
	var span := _room_span(home)
	var accent := Color(String(d.get("accent", "#888888")))
	var used := {}
	for o in agents:
		if String(o["kind"]) == "resident" and String(o["home"]) == home and not bool(o.get("gone", false)):
			used[int(o.get("bed", 0))] = true
	var bed := 0
	while used.has(bed):
		bed += 1
	var lease: Dictionary = Game.lease_of(r)
	var race := String(lease["race"]) if not lease.is_empty() else Races.pick_for_home(String(d.get("base", d.get("id", ""))), rng, Game.tower_level)
	Game.codex["race_" + race] = true
	agents.append({
		"id": _next_id, "kind": "resident", "home": home, "race": race, "nocturnal": bool(d.get("nocturnal", false)),
		"color": accent.darkened(0.4), "level": int(r["level"]), "x": rng.randf_range(span.x, span.y),
		"state": "idle", "timer": rng.randf_range(2.0, 12.0), "target_x": 0.0, "facing": 1.0,
		"dest_level": 0, "dest_x": 0.0, "then": "", "goal": "", "speed": WALK_SPEED * rng.randf_range(0.8, 1.2),
		"bed": bed,
	})
	_next_id += 1

func _spawn_visitors(dt: float) -> void:
	var rate := clampf(float(Game.visitors) / 60.0, 0.05, 0.6)
	_visitor_acc += dt * rate
	if _visitor_acc < 1.0 or agents.size() >= MAX_AGENTS:
		return
	_visitor_acc = 0.0
	var shops := _rooms_of(["commerce", "leisure", "landmark"])
	if shops.is_empty():
		return
	var cols := [Color("4a3a5a"), Color("3a4a3a"), Color("5a3a2a"), Color("2a3a5a"), Color("5a2a3a")]
	var race := Races.pick_visitor(rng, Game.tower_level)
	Game.codex["race_" + race] = true
	var a := {
		"id": _next_id, "kind": "visitor", "home": "", "nocturnal": false, "race": race,
		"color": cols[rng.randi_range(0, cols.size() - 1)], "level": 0, "x": gate_x() + rng.randf_range(380.0, 520.0),
		"state": "walk", "timer": 0.0, "target_x": 0.0, "facing": -1.0,
		"dest_level": 0, "dest_x": 0.0, "then": "", "goal": "", "speed": WALK_SPEED * rng.randf_range(0.8, 1.15),
	}
	_next_id += 1
	agents.append(a)
	var goal := String(shops[rng.randi_range(0, shops.size() - 1)])
	a["goal"] = goal
	_go_to_room(a, goal, "shop")

func _rooms_of(cats: Array) -> Array:
	var out: Array = []
	for k in Game.rooms:
		var r: Dictionary = Game.rooms[k]
		if Game.is_finished(r) and String(Game.room_def(String(r["id"])).get("cat", "")) in cats and String(r["em"]) == "":
			out.append(String(k))
	return out

# ------------------------------------------------------------------ planning
## Walk to x on `level`, using the lift when needed, then enter state `then`.
func _travel(a: Dictionary, level: int, x: float, then: String) -> void:
	a["dest_level"] = level
	a["dest_x"] = x
	a["then"] = then
	if int(a["level"]) == level:
		a["state"] = "walk"
		a["target_x"] = x
	else:
		a["state"] = "to_lift"
		a["target_x"] = _wait_x(float(a["x"]), int(a["level"]))

func _wait_x(from_x: float, level: int) -> float:
	if shaft_r <= shaft_l:
		return lift_wait_x + rng.randf_range(0.0, 22.0)
	if from_x < shaft_l and level != 0:
		return shaft_l - rng.randf_range(8.0, 18.0)
	return shaft_r + rng.randf_range(8.0, 24.0)

## Where to step out of the lift for a destination on that floor.
func _exit_x(dest_x: float, level: int) -> float:
	if shaft_r <= shaft_l:
		return lift_wait_x
	if dest_x < shaft_l and level != 0:
		return shaft_l - 6.0
	return shaft_r + 6.0

## Number of beds (and tenants) in a home: at most 3.
static func beds_for(d: Dictionary) -> int:
	return clampi(int(d.get("residents", 1)), 1, 3)

func bed_x(a: Dictionary) -> float:
	var hk := String(a["home"])
	if not Game.rooms.has(hk):
		return float(a["x"])
	var span := _room_span(hk)
	var n := beds_for(Game.room_def(String(Game.rooms[hk]["id"])))
	return span.x + (span.y - span.x) * (float(int(a.get("bed", 0)) % n) + 0.5) / float(n)

func _go_to_room(a: Dictionary, key: String, then: String) -> void:
	if not Game.rooms.has(key):
		_leave(a)
		return
	var r: Dictionary = Game.rooms[key]
	var span := _room_span(key)
	a["goal"] = key
	_travel(a, int(r["level"]), rng.randf_range(span.x, span.y), then)

func _leave(a: Dictionary) -> void:
	_travel(a, 0, gate_x() - 6.0, "exit")

func _decide(a: Dictionary) -> void:
	var night := Game.is_night()
	# tenants sleep at home in their rest hours (day for nocturnal folk)
	if String(a["kind"]) == "resident" and night != bool(a["nocturnal"]) and rng.randf() < 0.65:
		var hk := String(a["home"])
		if Game.rooms.has(hk) and int(a["level"]) == int(Game.rooms[hk]["level"]):
			a["state"] = "to_bed"
			a["goal"] = hk
			a["target_x"] = bed_x(a)
			return
		_idle_in(a, hk)
		return
	var roll := rng.randf()
	var active := 0.3 if (night == bool(a["nocturnal"])) else 0.12
	if roll > active:
		_idle_in(a, String(a["home"]))
		return
	var roll2 := rng.randf()
	if roll2 < 0.55:
		var shops := _rooms_of(["commerce", "leisure", "landmark"])
		if not shops.is_empty():
			_go_to_room(a, String(shops[rng.randi_range(0, shops.size() - 1)]), "shop")
			return
	elif roll2 < 0.85:
		_leave(a)
		return
	_idle_in(a, String(a["home"]))

func _idle_in(a: Dictionary, key: String) -> void:
	if not Game.rooms.has(key):
		_leave(a)
		return
	var r: Dictionary = Game.rooms[key]
	if int(a["level"]) != int(r["level"]):
		_go_to_room(a, key, "idle")
		return
	var span := _room_span(key)
	a["state"] = "idle"
	a["goal"] = key
	a["target_x"] = rng.randf_range(span.x, span.y)
	a["timer"] = rng.randf_range(10.0, 28.0)
	# rental homes have a balcony outside the left wall
	if String(a["kind"]) == "resident" and key == String(a["home"]) and balcony_x != 0.0 and int(Game.rooms[key]["slot"]) == 0 and int(Game.rooms[key]["level"]) > 0 and rng.randf() < 0.25:
		a["target_x"] = balcony_x + rng.randf_range(-12.0, 12.0)

# ------------------------------------------------------------------ agents
func _update_agent(a: Dictionary, dt: float) -> void:
	match String(a["state"]):
		"idle":
			_step_toward(a, float(a["target_x"]), dt * 0.5)
			if absf(float(a["x"]) - float(a["target_x"])) < 1.0 and rng.randf() < dt * 0.4:
				var span := _room_span(String(a["goal"])) if Game.rooms.has(String(a["goal"])) else Vector2(float(a["x"]), float(a["x"]))
				a["target_x"] = rng.randf_range(span.x, span.y)
			a["timer"] = float(a["timer"]) - dt
			if float(a["timer"]) <= 0.0:
				if String(a["kind"]) == "visitor":
					_leave(a)
				else:
					_decide(a)
		"walk":
			if _step_toward(a, float(a["target_x"]), dt):
				_arrive(a)
		"to_lift":
			if _step_toward(a, float(a["target_x"]), dt):
				a["state"] = "wait_lift"
				a["timer"] = 0.0
				var calls: Dictionary = lift["calls"]
				calls[int(a["level"])] = true
		"wait_lift":
			a["timer"] = float(a.get("timer", 0.0)) + dt
			if float(a["timer"]) > STAIR_PATIENCE:
				# too slow: take the stairwell beside the lift
				a["state"] = "stairs"
				emote(a, "angry")
				a["timer"] = STAIR_SEC_PER_FLOOR * float(absi(int(a["dest_level"]) - int(a["level"])))
		"stairs":
			a["timer"] = float(a["timer"]) - dt
			if float(a["timer"]) <= 0.0:
				a["level"] = int(a["dest_level"])
				a["x"] = _exit_x(float(a["dest_x"]), int(a["level"]))
				a["state"] = "walk"
				a["target_x"] = float(a["dest_x"])
		"ride":
			pass
		"to_bed":
			if _step_toward(a, float(a["target_x"]), dt * 0.7):
				a["state"] = "sleep"
				a["x"] = bed_x(a)
				a["timer"] = rng.randf_range(18.0, 40.0)
		"sleep":
			a["timer"] = float(a["timer"]) - dt
			if float(a["timer"]) <= 0.0:
				_decide(a)
		"outside":
			if _step_toward(a, float(a["target_x"]), dt):
				a["state"] = "away"
				a["timer"] = rng.randf_range(15.0, 45.0)
		"away":
			if String(a["kind"]) == "visitor":
				a["gone"] = true
				return
			a["timer"] = float(a["timer"]) - dt
			if float(a["timer"]) <= 0.0:
				a["state"] = "return"
				a["target_x"] = gate_x() - 10.0
		"return":
			if _step_toward(a, float(a["target_x"]), dt):
				_idle_in(a, String(a["home"]))

# ------------------------------------------------------------------ moods
## Little speech bubbles: heart, sad, confused, angry, note, coin, wow.
const EMOTE_TIME := 2.6

func emote(a: Dictionary, kind: String) -> void:
	a["emote"] = kind
	a["emote_t"] = EMOTE_TIME

func _update_emote(a: Dictionary, dt: float) -> void:
	if a.has("emote_t"):
		a["emote_t"] = float(a["emote_t"]) - dt
		if float(a["emote_t"]) <= 0.0:
			a.erase("emote")
			a.erase("emote_t")
		return
	var st := String(a["state"])
	if st in ["ride", "away", "sleep", "stairs"]:
		return
	if rng.randf() > dt * 0.05:
		return
	match st:
		"wait_lift":
			emote(a, "angry" if float(a.get("timer", 0.0)) > 5.0 else "confused")
		"idle":
			if String(a["kind"]) == "visitor":
				emote(a, ["coin", "wow", "note"][rng.randi_range(0, 2)])
			else:
				var hk := String(a["home"])
				var happy := float(Game.rooms[hk].get("happy", 50.0)) if Game.rooms.has(hk) else 50.0
				if happy >= 65.0:
					emote(a, ["happy", "note", "happy"][rng.randi_range(0, 2)])
				elif happy < 35.0:
					emote(a, ["sad", "angry"][rng.randi_range(0, 1)])
				else:
					emote(a, ["note", "confused", "happy"][rng.randi_range(0, 2)])
		"walk":
			if rng.randf() < 0.3:
				emote(a, "note")

## Now and then someone has a request for you ("!" above their head).
var _offer_acc: float = 20.0

func offer_agent() -> Dictionary:
	for a in agents:
		if bool(a.get("offer", false)):
			return a
	return {}

func _update_offers(dt: float) -> void:
	var cur := offer_agent()
	if not cur.is_empty():
		if String(cur["state"]) in ["away", "ride", "stairs"] or bool(cur.get("gone", false)):
			cur.erase("offer")
		return
	_offer_acc -= dt
	if _offer_acc > 0.0:
		return
	_offer_acc = rng.randf_range(35.0, 70.0)
	var pool: Array = []
	for a in agents:
		if String(a["state"]) in ["idle", "walk"] and int(a["level"]) >= 0:
			pool.append(a)
	if not pool.is_empty():
		var who: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		who["offer"] = true
		if String(who["state"]) == "idle":
			who["timer"] = maxf(float(who["timer"]), 40.0)

func _step_toward(a: Dictionary, x: float, dt: float) -> bool:
	var cur := float(a["x"])
	var d := x - cur
	if absf(d) < 0.5:
		a["x"] = x
		return true
	a["facing"] = signf(d)
	a["x"] = cur + signf(d) * minf(absf(d), float(a["speed"]) * dt)
	return absf(x - float(a["x"])) < 0.5

func _arrive(a: Dictionary) -> void:
	match String(a["then"]):
		"shop":
			a["state"] = "idle"
			a["timer"] = rng.randf_range(8.0, 18.0)
			a["target_x"] = float(a["x"])
			if String(a["kind"]) == "resident":
				a["timer"] = rng.randf_range(6.0, 12.0)
				a["kind_next"] = "home"
		"exit":
			a["state"] = "outside"
			a["target_x"] = gate_x() + rng.randf_range(420.0, 620.0)
		"idle":
			_idle_in(a, String(a["home"]) if String(a["kind"]) == "resident" else String(a["goal"]))
		_:
			a["state"] = "idle"
			a["timer"] = 4.0

# ------------------------------------------------------------------ lift
func _drop_from_lift(a: Dictionary) -> void:
	var riders: Array = lift["riders"]
	riders.erase(int(a["id"]))

func _agent_by_id(id: int) -> Dictionary:
	for a in agents:
		if int(a["id"]) == id:
			return a
	return {}

func _update_lift(dt: float) -> void:
	var pos := float(lift["pos"])
	var riders: Array = lift["riders"]
	var calls: Dictionary = lift["calls"]
	pos = clampf(pos, float(Game.bottom), float(Game.top))
	if float(lift["door"]) > 0.0:
		lift["door"] = float(lift["door"]) - dt
		if float(lift["door"]) <= 0.0:
			_choose_target()
		lift["pos"] = pos
		return
	var target := int(lift["target"])
	if target == -999:
		_choose_target()
		lift["pos"] = pos
		return
	var d := float(target) - pos
	var step := lift_speed() * dt
	if absf(d) <= step:
		pos = float(target)
		lift["pos"] = pos
		_stop_at(target)
	else:
		pos += signf(d) * step
		lift["dir"] = int(signf(d))
		lift["pos"] = pos
		for id in riders:
			var r := _agent_by_id(int(id))
			if not r.is_empty():
				r["level"] = int(roundf(pos))

func _stop_at(level: int) -> void:
	var riders: Array = lift["riders"]
	var calls: Dictionary = lift["calls"]
	calls.erase(level)
	lift["door"] = DOOR_TIME
	lift["target"] = -999
	# unload
	for id in riders.duplicate():
		var a := _agent_by_id(int(id))
		if a.is_empty():
			riders.erase(id)
			continue
		if int(a["dest_level"]) == level:
			riders.erase(id)
			a["level"] = level
			a["x"] = _exit_x(float(a["dest_x"]), level)
			a["state"] = "walk"
			a["target_x"] = float(a["dest_x"])
	# load
	for a in agents:
		if riders.size() >= lift_capacity():
			calls[level] = true
			break
		if String(a["state"]) == "wait_lift" and int(a["level"]) == level:
			a["state"] = "ride"
			riders.append(int(a["id"]))

func _choose_target() -> void:
	var stops := {}
	for lv in lift["calls"]:
		stops[int(lv)] = true
	for id in lift["riders"]:
		var a := _agent_by_id(int(id))
		if not a.is_empty():
			stops[int(a["dest_level"])] = true
	if stops.is_empty():
		lift["target"] = -999
		lift["dir"] = 0
		return
	var pos := float(lift["pos"])
	var dir := int(lift["dir"])
	var best := -999
	var best_d := 1e9
	# keep going the same way if anything is ahead (elevator algorithm)
	for lv in stops:
		var dd := float(lv) - pos
		if dir != 0 and signf(dd) != float(dir) and absf(dd) > 0.01:
			continue
		if absf(dd) < best_d:
			best_d = absf(dd)
			best = int(lv)
	if best == -999:
		for lv in stops:
			var dd2 := absf(float(lv) - pos)
			if dd2 < best_d:
				best_d = dd2
				best = int(lv)
	if absf(float(best) - pos) < 0.01:
		_stop_at(best)
		return
	lift["target"] = best

func waiting_count(level: int) -> int:
	var n := 0
	for a in agents:
		if String(a["state"]) == "wait_lift" and int(a["level"]) == level:
			n += 1
	return n
