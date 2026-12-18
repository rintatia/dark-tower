extends Node
## Renders a few screenshots of a staged tower (used for README/docs).
## Run: xvfb-run godot --path . res://tests/capture.tscn

var frames := 0
var shots := []

func _ready() -> void:
	Game.autosave_enabled = false
	Game.new_game()
	Game.gold = 10_000_000.0
	Game.top = 12
	Game.bottom = -4
	var layout := {
		1: ["cultist_cell", "tavern", "cultist_cell"],
		2: ["witch_loft", "apothecary", "shadow_garden"],
		3: ["alchemy_lab", "necro_study_skip", "bard_hall"],
		4: ["necro_study", "grimoire_shop", "raven_post"],
		5: ["hall_relics"],
		6: ["wraith_hall", "chapel_ash", "vampire_crypt"],
		7: ["blood_bath", "vampire_crypt", "bone_market"],
		8: ["throne_bones"],
		9: ["soul_bank", "lich_penthouse_skip", "cursed_smithy"],
		10: ["lich_penthouse", "fighting_pit", "soul_bank"],
		12: ["sky_crypt_pool"],
		-1: ["mana_well_keep", "blood_cistern_keep", "warding_circle"],
		-2: ["soul_forge", "ossuary_pump", "gargoyle_roost"],
		-3: ["mana_well", "blood_cistern", "tavern"],
		-4: ["catacomb_gate"],
	}
	for level in layout:
		var arr: Array = layout[level]
		for i in range(arr.size()):
			var id := String(arr[i])
			if id.ends_with("_skip") or id.ends_with("_keep"):
				continue
			Game.place_room(id, int(level), i)
	Game.jobs.clear()
	for k in Game.rooms:
		Game.rooms[k]["building"] = false
	Game.place_room("cursed_smithy", 11, 0)
	Game.place_room("raven_post", 11, 1)
	Game.jobs[0]["left"] = 4.0
	Game.build_floor()
	Game.rooms[Game.key_of(9, 0)]["cond"] = 20.0
	Game.recompute()
	Game.trigger_emergency(Game.key_of(7, 2), "hellfire")
	Game.time_of_day = 0.9
	Game.gold = 48_250.0
	shots = [
		["ground", 0.0 * 130.0 - 260.0],
		["mid", -5.5 * 130.0],
		["top", -11.5 * 130.0],
		["crypt", 2.0 * 130.0],
	]

func _process(_d: float) -> void:
	frames += 1
	var tv: Node2D = get_node("Main/TowerView")
	var cam: Camera2D = tv.get_node("Camera")
	if frames == 2:
		get_node("Main/HUD")._close()
	var idx := frames / 40
	if idx < shots.size():
		cam.position.y = float(shots[idx][1])
		if frames % 40 == 39:
			var img := get_viewport().get_texture().get_image()
			img.save_png("res://screenshots/%s.png" % String(shots[idx][0]))
	elif idx == shots.size():
		var hud: Node = get_node("Main/HUD")
		cam.position.y = -3.0 * 130.0
		if frames % 40 == 5:
			hud._open("build", Vector2i(3, 1))
		if frames % 40 == 39:
			get_viewport().get_texture().get_image().save_png("res://screenshots/build_menu.png")
	elif idx == shots.size() + 1:
		var hud2: Node = get_node("Main/HUD")
		if frames % 40 == 5:
			hud2._open("room", Game.key_of(7, 2))
		if frames % 40 == 39:
			get_viewport().get_texture().get_image().save_png("res://screenshots/room_info.png")
	else:
		get_tree().quit()
