extends Node
## Screenshot of every sleep style (one home of each kind, everyone asleep).
var frames := 0
func _ready() -> void:
	Game.autosave_enabled = false
	Season.force = 0
	Game.new_game()
	Game.gold = 1e12
	Game.add_xp(9e6)
	Game.top = 12
	var homes := ["cultist_cell", "witch_loft", "vampire_crypt", "necro_study", "wraith_hall", "lich_penthouse"]
	var lv := 1
	for h in homes:
		var key := Game.key_of(lv, 0)
		if Game.rooms.has(key):
			Game.rooms.erase(key)
		var minl := int(Game.room_def(h).get("min_level", 1))
		Game._put_room(h, maxi(lv, minl) if false else lv, 0, false)
		lv += 1
	Game.jobs.clear()
	Game.time_of_day = 0.95
	Game.recompute()
func _process(_d: float) -> void:
	frames += 1
	var tv: Node2D = get_node("Main/PixelView/World/TowerView")
	var cam: Camera2D = tv.get_node("Camera")
	if frames >= 4:
		var hud: Node = get_node("Main/HUD")
		hud._close()
		hud._queue_popups.clear()
	if frames == 5:
		for i in range(40):
			tv.crowd.update(0.5)
		for a in tv.crowd.agents:
			if String(a["kind"]) == "resident":
				a["level"] = int(Game.rooms[String(a["home"])]["level"])
				a["state"] = "sleep"
				a["timer"] = 999.0
				a["x"] = tv.crowd.bed_x(a)
			else:
				a["gone"] = true
		cam.zoom = Vector2(1.0, 1.0)
		cam.position = Vector2(200, -3.5 * 130.0)
	if frames == 40:
		get_viewport().get_texture().get_image().save_png("res://screenshots/sleep_styles.png")
		cam.position = Vector2(200, -5.0 * 130.0)
	if frames == 70:
		get_viewport().get_texture().get_image().save_png("res://screenshots/sleep_styles2.png")
		get_tree().quit()
