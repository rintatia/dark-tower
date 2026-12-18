extends SceneTree
## Headless gameplay smoke test for Dark Tower's simulation core.
## Run: godot --headless --path . --script res://tests/gameplay_smoke.gd

var failures: Array[String] = []
var checks := 0

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)
		printerr("FAIL: " + msg)

func run_steps(g: Node, seconds: float) -> void:
	var n := int(seconds / g.SIM_STEP)
	for i in range(n):
		g.step(g.SIM_STEP)

func _initialize() -> void:
	var g: Node = load("res://scripts/game_state.gd").new()
	g.autosave_enabled = false
	g._rng.seed = 7
	root.add_child(g)
	g._load_data()
	g.new_game()
	g.set_process(false)

	check(g.rooms_data.size() >= 30, "expected 30 room types, got %d" % g.rooms_data.size())
	for id in g.room_order:
		var d: Dictionary = g.room_def(id)
		check(d.has("props") and (d["props"] as Array).size() > 0, "room %s has no art props" % id)
		check(float(d.get("cost", 0)) > 0.0, "room %s has no cost" % id)
	check(g.top == 1 and g.bottom == -1, "starting tower should be B1..L1")
	check(g.mana_supply >= 8.0 and g.blood_supply >= 8.0, "starter utilities should supply mana and blood")
	check(g.residents == 4, "starter cultist cell should house 4 residents")
	check(g.income_rate > 0.0, "starter tower should earn income")

	# placement rules
	check(g.can_place("mana_well", 1, 1) != "", "utility must not be placeable above ground")
	check(g.can_place("apothecary", -1, 2) != "", "apothecary must not be placeable below ground")
	check(g.can_place("cultist_cell", 1, 0) != "", "occupied slot must be rejected")
	check(g.can_place("necro_study", 1, 1) != "", "min_level rule must be enforced")
	check(g.can_place("hall_relics", 1, 0) != "", "landmark min level must be enforced")

	# build a tavern next to the cultist cell -> synergy
	var gold_before: float = g.gold
	check(g.place_room("tavern", 1, 1), "tavern should be placeable on L1 slot 2")
	check(g.gold < gold_before, "placing a room should cost gold")
	check(g.jobs.size() == 1, "placing a room should queue a job")
	run_steps(g, 12.0)
	check(g.jobs.is_empty(), "tavern job should finish within its build time")
	var cell: Dictionary = g.rooms[g.key_of(1, 0)]
	var tav: Dictionary = g.rooms[g.key_of(1, 1)]
	check(g.synergy_count(cell) == 1 and g.synergy_count(tav) == 1, "cultist cell and tavern should be synergy neighbours")

	# floors and crypts
	g.gold = 1_000_000.0
	check(g.build_floor(), "should start a new floor")
	check(not g.build_floor(), "only one floor job at a time")
	check(g.dig_crypt(), "should start digging a crypt")
	run_steps(g, 40.0)
	check(g.top == 2, "floor L2 should be finished, top=%d" % g.top)
	check(g.bottom == -2, "crypt B2 should be finished, bottom=%d" % g.bottom)
	check(g.place_room("soul_forge", -2, 0), "soul forge should be allowed at B2")
	check(g.place_room("shadow_garden", 2, 0), "shadow garden on L2")

	# worker limit: queue three jobs with 2 workers
	check(g.place_room("apothecary", 2, 1), "apothecary on L2")
	check(g.place_room("witch_loft", 2, 2), "witch loft on L2")
	var waiting_left: float = float(g.jobs[2]["left"])
	g.step(g.SIM_STEP)
	check(is_equal_approx(float(g.jobs[2]["left"]), waiting_left), "third job should wait for a free worker")
	run_steps(g, 30.0)
	check(g.jobs.is_empty(), "all jobs should complete eventually")
	check(g.mana_supply >= 38.0, "soul forge should add mana")

	# utility shortage lowers income
	g.recompute()
	var healthy: float = g.income_rate
	var forge: Dictionary = g.rooms[g.key_of(-2, 0)]
	var well: Dictionary = g.rooms[g.key_of(-1, 0)]
	g.rooms.erase(g.key_of(-2, 0))
	g.rooms.erase(g.key_of(-1, 0))
	g.recompute()
	check(g.utility_efficiency() < 0.01, "no mana should drop utility efficiency to 0")
	check(g.income_rate < healthy * 0.1, "income should collapse without mana")
	g.rooms[g.key_of(-2, 0)] = forge
	g.rooms[g.key_of(-1, 0)] = well
	g.recompute()

	# emergencies
	var key: String = g.key_of(1, 1)
	g.trigger_emergency(key, "hellfire")
	check(g.active_emergencies().has(key), "emergency should be active")
	g.recompute()
	check(float(g.room_income[key]) == 0.0, "room under emergency earns nothing")
	check(g.respond_emergency(key), "responding should succeed")
	check(not g.active_emergencies().has(key), "emergency cleared after response")
	g.trigger_emergency(key, "ghoul")
	run_steps(g, g.EMERGENCY_TIME + 1.0)
	check(float(g.rooms[key]["cond"]) <= 15.0, "ignored emergency should wreck room condition")
	check(int(g.stats["responds"]) == 1, "respond stat counted")

	# repair & upgrade
	check(g.repair_room(key), "repair should succeed")
	check(float(g.rooms[key]["cond"]) == 100.0, "repair restores condition")
	check(g.upgrade_room(key), "upgrade should start")
	run_steps(g, 30.0)
	check(int(g.rooms[key]["lvl"]) == 2, "upgrade should raise room level")

	# lift and workers
	check(g.upgrade_lift(), "lift upgrade")
	check(g.hire_worker(), "hire worker")
	check(g.total_workers() == 3, "three workers after hire")

	# decay over time
	var c0: float = float(g.rooms[g.key_of(1, 0)]["cond"])
	run_steps(g, 100.0)
	check(float(g.rooms[g.key_of(1, 0)]["cond"]) < c0, "rooms should decay over time")

	# landmark uniqueness and width
	g.top = 8
	check(g.place_room("hall_relics", 5, 0), "hall of relics on L5")
	check(g.occupant(5, 2) == g.key_of(5, 0), "landmark should cover all 3 slots")
	check(g.can_place("hall_relics", 6, 0) != "", "landmark should be unique")

	# quests advance
	check(g.quest_index >= 1, "early quests should complete during play, index=%d" % g.quest_index)


	# dungeon mini game: resources come from inside the tower
	var torches_before: int = g.torches
	check(g.use_torch(), "should spend a torch")
	check(g.torches == torches_before - 1, "torch consumed")
	var dr := DungeonRun.new()
	dr.start(1, g.hero_max_hp(), g.hero_attack(), 11)
	check(dr.doors.size() == 3 and dr.state == "choose", "dungeon starts with 3 doors")
	var guard := 0
	while dr.state != "dead" and dr.bosses_slain == 0 and guard < 200:
		guard += 1
		if dr.state == "choose":
			dr.choose(0)
		elif dr.state == "combat":
			dr.strike(0.9)
	check(dr.bosses_slain == 1 or dr.state == "dead", "run should reach a boss or end")
	if dr.state != "dead":
		check(dr.depth == 2, "slaying the boss opens depth 2")
		check(dr.shards >= 3, "boss drops soul shards")
		dr.retreat()
		check(dr.state == "retreated", "retreat from door choice")
		var gold_pre: float = g.gold
		var sh_pre: int = g.shards
		g.bank_dungeon(dr)
		check(g.gold > gold_pre and g.shards > sh_pre, "dungeon loot banked into tower")
		check(int(g.stats["bosses"]) == 1, "boss stat recorded")
	var dr2 := DungeonRun.new()
	dr2.start(3, 30.0, 5.0, 3)
	var guard2 := 0
	while dr2.state != "dead" and guard2 < 400:
		guard2 += 1
		if dr2.state == "choose":
			dr2.choose(0)
		elif dr2.state == "combat":
			dr2.strike(0.0)
	check(dr2.state == "dead" and dr2.shards == 0, "a weak hero dies and loses shards")
	g.torches = 0
	g.torch_timer = 0.0
	run_steps(g, g.TORCH_REGEN_SECONDS + 1.0)
	check(g.torches >= 1, "torches regenerate over time")

	# save round-trip + offline income
	var snap: Dictionary = g.serialize()
	var text := JSON.stringify(snap)
	var parsed: Variant = JSON.parse_string(text)
	check(parsed is Dictionary, "save payload should be valid JSON")
	var p: Dictionary = parsed
	p["saved_unix"] = Time.get_unix_time_from_system() - 3600.0
	var rate: float = g.income_rate
	var gold_snap: float = float(p["gold"])
	check(g.deserialize(p), "deserialize should accept its own payload")
	check(g.rooms.size() == snap["rooms"].size(), "rooms survive round-trip")
	check(g.gold > gold_snap + rate * 3600.0 * 0.4, "offline income should be granted for one hour away")
	check(not g.offline_report.is_empty(), "offline report should be filled")
	var bad := {"schema_version": 99}
	check(not g.deserialize(bad), "wrong schema should be rejected")

	print("GAMEPLAY SMOKE: %s (%d checks, %d failures)" % ["PASS" if failures.is_empty() else "FAIL", checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
