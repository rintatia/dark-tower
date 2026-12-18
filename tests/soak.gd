extends Node
var frames := 0
func _ready() -> void:
	Game.autosave_enabled = false
	Game.new_game()
	Game.gold = 1e12
	Game.add_xp(200000.0)
	Game.top = 14
	Game.bottom = -5
	var ids: Array = Game.unlocked_room_ids(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for level in range(-5, 15):
		if level == 0:
			continue
		var slot := 0
		while slot < Game.SLOTS:
			var id := String(ids[rng.randi_range(0, ids.size() - 1)])
			if Game.can_place(id, level, slot) == "":
				Game.place_room(id, level, slot)
				slot += Game.room_width(id)
			else:
				slot += 1
	print("rooms placed: ", Game.rooms.size())
func _process(_d: float) -> void:
	frames += 1
	var tv = get_node("Main/PixelView/World/TowerView")
	var hud = get_node("Main/HUD")
	Engine.time_scale = 8.0
	if frames % 50 == 0:
		var kinds := ["build","rooms","lift","workers","quests","report","menu","bag","cauldron","farm","market","collection"]
		var k: String = kinds[(frames / 50) % kinds.size()]
		if k == "build":
			hud._open(k, Vector2i(3, 0))
		elif k == "quests":
			hud._open(k, 0)
		else:
			hud._open(k)
	if frames % 50 == 25:
		hud._close()
	if frames % 300 == 0:
		hud.open_dungeon()
	if frames % 300 == 40 and hud.dungeon != null:
		hud.dungeon._enter()
		for i in range(6):
			if hud.dungeon.run != null and hud.dungeon.run.state == "choose":
				hud.dungeon._on_door(0)
			elif hud.dungeon.run != null and hud.dungeon.run.state == "combat":
				hud.dungeon._strike()
	if frames % 300 == 80 and hud.dungeon != null:
		hud.dungeon.closed.emit()
	if frames % 120 == 0:
		tv.zoom_at(0.7 if (frames / 120) % 2 == 0 else 1.4, Vector2(360, 640), Vector2(720, 1280))
		tv.drag_screen(Vector2(-300, 200))
	if frames == 2400:
		print("agents: ", tv.crowd.agents.size(), " lift riders: ", tv.crowd.lift["riders"].size(), " level ", Game.tower_level, " quests done ", Game.quests_done)
		var states := {}
		for a in tv.crowd.agents:
			states[a["state"]] = int(states.get(a["state"], 0)) + 1
		print(states)
		get_tree().quit()
