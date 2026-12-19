extends Node
## Renders screenshots of a staged tower (README/docs).
## Run: xvfb-run godot --path . res://tests/capture.tscn

var frames := 0
var shots: Array = []

func _ready() -> void:
	Game.autosave_enabled = false
	Season.force = 1
	Season.force_new_year = 1
	Game.new_game()
	Game.gold = 1e9
	Game.add_xp(60000.0)
	Game.top = 12
	Game.bottom = -4
	var layout := {
		1: [["cultist_cell", 0], ["tavern", 3], ["apothecary", 6], ["raven_post", 7]],
		2: [["witch_loft", 0], ["shadow_garden", 3], ["raven_post", 4], ["chapel_ash", 5], ["grimoire_shop", 7]],
		3: [["necro_study", 0], ["alchemy_lab", 3], ["bard_hall", 6], ["apothecary_t3", 9]],
		4: [["vampire_crypt", 0], ["hall_relics", 3], ["raven_post_t2", 9]],
		5: [["wraith_hall", 0], ["blood_bath", 3], ["cursed_smithy", 6], ["shadow_garden_t2", 8]],
		6: [["lich_penthouse", 0], ["throne_bones", 3], ["raven_post_t3", 9]],
		7: [["vampire_crypt_t2", 0], ["soul_bank", 3], ["fighting_pit", 6]],
		8: [["witch_loft", 0], ["sky_crypt_pool", 3]],
		9: [["cultist_cell", 0], ["cursed_smithy", 3], ["grimoire_shop", 5]],
		10: [["necro_study", 0]],
		-1: [["warding_circle", 0], ["gargoyle_roost", 3], ["mana_well", 4]],
		-2: [["soul_forge", 0], ["ossuary_pump", 3], ["mana_well_t2", 5]],
		-3: [["mana_well", 0], ["blood_cistern", 1], ["tavern_t2", 3], ["blood_cistern_t3", 6]],
		-4: [["catacomb_gate", 3]],
	}
	for level in layout:
		for e in layout[level]:
			if not Game.place_room(String(e[0]), int(level), int(e[1])):
				print("PLACE FAIL ", e, " ", Game.can_place(String(e[0]), int(level), int(e[1])))
	Game.jobs.clear()
	for k in Game.rooms:
		Game.rooms[k]["building"] = false
	Game.place_room("cursed_smithy", 11, 3)
	Game.place_room("raven_post", 11, 6)
	Game.jobs[0]["left"] = 4.0
	Game.build_floor()
	Game.rooms[Game.key_of(9, 3)]["cond"] = 20.0
	for id in ["bone", "vampire_fang", "banshee_tear", "lich_crown", "dead_star", "moss_spores", "nightshade_seed"]:
		Game.add_item(id, 3, true)
	Game.craft("bone", "vampire_fang")
	Game.craft("banshee_tear", "lich_crown")
	Game.plant(0, "moss_spores")
	Game.plots[0]["left"] = 0.0
	Game.plant(1, "nightshade_seed")
	Game.plots[1]["left"] = float(Game.plots[1]["total"]) * 0.4
	Game.recompute()
	Game.trigger_emergency(Game.key_of(7, 3), "hellfire")
	Game.time_of_day = 0.9
	Game.gold = 48250.0
	shots = [
		["levelup", -3.0 * 130.0, "levelup"],
		["zoomout", -3.0 * 130.0, ""],
		["gate", -260.0, "gate"],
		["ground", -260.0, ""],
		["mid", -5.5 * 130.0, ""],
		["top", -11.5 * 130.0, ""],
		["crypt", 2.0 * 130.0, ""],
		["build_menu", -3.0 * 130.0, "build"],
		["rooms", -3.0 * 130.0, "rooms"],
		["cauldron", -3.0 * 130.0, "crafted"],
		["bag", -3.0 * 130.0, "bag"],
		["farm", -3.0 * 130.0, "farm"],
		["market", -3.0 * 130.0, "market"],
		["quests", -3.0 * 130.0, "quests"],
		["dungeon", -3.0 * 130.0, "dungeon"],
		["arcade", -3.0 * 130.0, "arcade"],
		["brew", -3.0 * 130.0, "brew"],
		["seeds", -3.0 * 130.0, "seeds"],
		["closeup", -2.5 * 130.0, "closeup"],
		["game_bat_swat", -3.0 * 130.0, "game:bat_swat"],
		["game_soul_catcher", -3.0 * 130.0, "game:soul_catcher"],
		["game_rune_memory", -3.0 * 130.0, "game:rune_memory"],
		["game_coffin_stack", -3.0 * 130.0, "game:coffin_stack"],
		["game_flappy_bat", -3.0 * 130.0, "game:flappy_bat"],
		["game_grave_whack", -3.0 * 130.0, "game:grave_whack"],
		["game_pipe_connect", -3.0 * 130.0, "game:pipe_connect"],
		["game_soul_gems", -3.0 * 130.0, "game:soul_gems"],
		["game_spirit_siege", -3.0 * 130.0, "game:spirit_siege"],
		["game_bone_serpent", -3.0 * 130.0, "game:bone_serpent"],
		["realm_inferno", -3.0 * 130.0, "realm:inferno"],
		["realm_frost", -3.0 * 130.0, "realm:frost"],
		["realm_void", -3.0 * 130.0, "realm:void"],
	]

func _process(_d: float) -> void:
	frames += 1
	var tv: Node2D = get_node("Main/PixelView/World/TowerView")
	var hud: Node = get_node("Main/HUD")
	var cam: Camera2D = tv.get_node("Camera")
	if frames == 3:
		for i in range(400):
			tv.crowd.update(0.25)
	var idx := frames / 45
	if idx >= shots.size():
		get_tree().quit()
		return
	var s: Array = shots[idx]
	var f := frames % 45
	if f == 1:
		hud._queue_popups.clear()
		hud._close()
		if hud._levelup != null:
			hud._levelup.queue_free()
			hud._levelup = null
		if hud.dungeon != null:
			hud.dungeon.queue_free()
			hud.dungeon = null
		if hud.arcade != null:
			hud.arcade.queue_free()
			hud.arcade = null
		Game.arcade_tokens = 5
		var want := 0.42 / 2.0 if String(s[0]) == "zoomout" else 1.0 / 2.0
		cam.zoom = Vector2(want, want)
		cam.position.y = float(s[1])
		cam.position.x = 1180.0 if String(s[2]) == "gate" else (700.0 if String(s[0]) == "zoomout" else 360.0)
		match String(s[2]):
			"build": hud._open("build", Vector2i(3, 9))
			"rooms": hud._open("rooms")
			"crafted":
				for k in Game.codex:
					if not String(k).begins_with("seen_") and not String(k).begins_with("race_"):
						hud._last_craft = Game.item_def(String(Game.codex[k]))
				hud._open("crafted")
			"bag": hud._open("bag")
			"farm": hud._open("farm")
			"market": hud._open("market")
			"quests": hud._open("quests", 0)
			"dungeon": hud.open_dungeon()
			"arcade": hud.open_arcade()
			"brew":
				hud._brew_tab = "alchemy"
				hud._open("cauldron")
			"seeds":
				hud._market_tab = "seeds"
				hud._open("market")
			"closeup":
				cam.zoom = Vector2(1.0, 1.0)
				cam.position = Vector2(150, -2.0 * 130.0)
				for ag in tv.crowd.agents:
					if String(ag["state"]) == "idle":
						tv.crowd.emote(ag, ["happy", "sad", "confused", "angry", "note", "coin"][int(ag["id"]) % 6])
				if not tv.crowd.agents.is_empty():
					tv.crowd.agents[0]["offer"] = true
			"levelup":
				Game.ensure_endless(36)
				hud._show_levelup({"level": 36, "unlocked": ["lv36_0", "lv36_1", "witch_loft_t3", "tavern_t4"]})
	var kind := String(s[2])
	if f == 2 and kind.begins_with("game:"):
		hud.open_arcade()
	if f == 4 and kind.begins_with("game:"):
		hud.arcade._start(kind.substr(5))
	if f > 4 and f < 40 and kind.begins_with("game:") and hud.arcade != null and hud.arcade.game != null:
		var gm = hud.arcade.game
		gm.tap(Vector2(120.0 + float((f * 97) % 480), 300.0 + float((f * 61) % 700)))
		if kind == "game:flappy_bat" and f % 4 != 0:
			pass
	if f == 2 and kind.begins_with("realm:"):
		Game.tower_level = 30
		Game.realm = kind.substr(6)
		hud.open_dungeon()
	if f == 20 and kind.begins_with("realm:"):
		hud.dungeon._enter()
		hud.dungeon._on_door(0)
	if f == 20 and String(s[2]) == "dungeon":
		hud.dungeon._enter()
		hud.dungeon._on_door(0)
	if f == 44:
		get_viewport().get_texture().get_image().save_png("res://screenshots/%s.png" % String(s[0]))
