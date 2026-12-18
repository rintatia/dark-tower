extends Node2D
## Pixel-art renderer for the catacomb dungeon. Lives inside a 1/3-scale
## SubViewport; DungeonView copies its state here every frame.

const SCENE := Rect2(0, 150, 720, 640)
const BAR := Rect2(110, 820, 500, 34)

var run: DungeonRun = null
var t: float = 0.0
var mode: String = "lobby"
var marker: float = 0.5
var popups: Array = []
var shake: float = 0.0
var hero_lunge: float = 0.0
var monster_hit: float = 0.0
## Text is drawn crisp at full resolution by DungeonView, not in the pixel view.
var texts: Array = []
var realm: Dictionary = DungeonRun.REALMS[0]
var pressed_door: float = -1.0
var pressed_i: int = -1

func _process(_d: float) -> void:
	queue_redraw()

func _door_rect(i: int, n: int) -> Rect2:
	var w := 170.0
	var h := 260.0
	var gap := 50.0
	var total := float(n) * w + float(n - 1) * gap
	var x0 := 360.0 - total * 0.5
	return Rect2(x0 + float(i) * (w + gap), 470.0, w, h)

func _draw() -> void:
	texts.clear()
	var off := Vector2(sin(t * 60.0), cos(t * 47.0)) * shake * 8.0
	draw_set_transform(off, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2(-40, -40), Vector2(800, 1360)), Color("06040a"))
	_draw_corridor()
	if mode == "lobby":
		_draw_lobby_art()
	elif mode == "run" and run != null:
		if run.state == "choose":
			for i in range(run.doors.size()):
				run.doors[i]["_i"] = i
				_draw_door(_door_rect(i, run.doors.size()), run.doors[i])
			_draw_hero(Vector2(360, 780), 2.4, false)
		elif run.state == "combat":
			_draw_monster(Vector2(470, 700), run.monster)
			_draw_hero(Vector2(200 + hero_lunge * 120.0, 780), 2.8, true)
			_draw_timing_bar()
	elif mode == "summary" and run != null:
		_draw_hero(Vector2(360, 780), 2.8, false)
		var col := Color("ffcc40") if run.state == "retreated" else Color("802030")
		DarkArt.glow(self, Vector2(360, 600), 120.0, col, 0.4)
	for p in popups:
		var life := float(p["life"])
		var pos: Vector2 = p["p"] + Vector2(0, -(1.2 - life) * 80.0)
		var c: Color = p["col"]
		_text(pos + Vector2(-120, 0), String(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, 240, 34, Color(c.r, c.g, c.b, clampf(life, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_corridor() -> void:
	var r := SCENE
	var stone := Color(String(realm["stone"]))
	var wall := Color(String(realm["wall"]))
	var flr := Color(String(realm["floor"]))
	var light := Color(String(realm["light"]))
	draw_rect(r, stone)
	var vanish := Vector2(360, 430)
	# perspective walls
	draw_colored_polygon(PackedVector2Array([r.position, vanish + Vector2(-140, -150), vanish + Vector2(-140, 250), Vector2(r.position.x, r.end.y)]), wall)
	draw_colored_polygon(PackedVector2Array([Vector2(r.end.x, r.position.y), vanish + Vector2(140, -150), vanish + Vector2(140, 250), r.end]), wall)
	draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y), vanish + Vector2(-140, 250), vanish + Vector2(140, 250), r.end]), flr)
	for i in range(8):
		var y := r.position.y + float(i) * 80.0
		draw_line(Vector2(0, y), vanish + Vector2(-140, -150 + float(i) * 50.0), Color(0, 0, 0, 0.4), 1.0)
		draw_line(Vector2(720, y), vanish + Vector2(140, -150 + float(i) * 50.0), Color(0, 0, 0, 0.4), 1.0)
	DarkArt.prop(self, "torch", Vector2(60, 420), 2.2, t, light, 1.0)
	DarkArt.prop(self, "torch", Vector2(660, 420), 2.2, t, light, 2.0)
	DarkArt.glow(self, Vector2(60, 400), 70.0, light, 0.25)
	DarkArt.glow(self, Vector2(660, 400), 70.0, light, 0.25)
	if String(realm["id"]) != "catacombs":
		DarkArt.prop(self, String(realm["prop"]), Vector2(250, 775), 1.8, t, light, 3.0)
		DarkArt.prop(self, String(realm["prop"]), Vector2(480, 775), 1.8, t, light, 4.0)
	DarkArt.prop(self, "chains", Vector2(140, 210), 1.5, t, Color.WHITE, 0.0)
	DarkArt.prop(self, "chains", Vector2(580, 210), 1.5, t, Color.WHITE, 0.0)
	DarkArt.prop(self, "bones", Vector2(110, 770), 1.6, t, Color.WHITE, 0.0)
	DarkArt.prop(self, "skull", Vector2(620, 770), 2.0, t, Color.WHITE, 0.0)
	# drifting dust
	for i in range(14):
		var ph := fmod(t * 0.05 + float(i) * 0.071, 1.0)
		draw_circle(Vector2(fmod(float(i) * 97.0 + t * 8.0, 720.0), r.end.y - ph * r.size.y), 1.5, Color(light.r, light.g, light.b, 0.3 * (1.0 - ph)))
	if String(realm["id"]) != "catacombs":
		var tint := Color(String(realm["tint"]))
		draw_rect(r, Color(tint.r, tint.g, tint.b, 0.08))

func _draw_lobby_art() -> void:
	var gate := Vector2(360, 760)
	DarkArt.prop(self, "gate", gate, 2.6, t, Color("b0ff6a"), 0.0)
	for i in range(Game.max_torches()):
		var x := 360.0 + (float(i) - float(Game.max_torches() - 1) * 0.5) * 70.0
		var lit := i < Game.torches
		draw_rect(Rect2(x - 6, 270, 12, 40), DarkArt.WOOD_DARK)
		if lit:
			DarkArt.flame(self, Vector2(x, 270), 2.2, t, float(i))
		else:
			draw_circle(Vector2(x, 268), 6.0, Color("2a2a2a"))

func _draw_door(r: Rect2, door: Dictionary) -> void:
	var kind := String(door["kind"])
	var known := bool(door["known"])
	var arch_c := Vector2(r.get_center().x, r.position.y + r.size.x * 0.5)
	var light := Color(String(realm["light"]))
	# stone arch with blocks and a moonlit edge
	var frame := Color("5a5478")
	draw_circle(arch_c, r.size.x * 0.5 + 14.0, Color("0c0a14"))
	draw_rect(Rect2(r.position.x - 14.0, arch_c.y, r.size.x + 28.0, r.end.y - arch_c.y), Color("0c0a14"))
	draw_circle(arch_c, r.size.x * 0.5 + 11.0, frame)
	draw_rect(Rect2(r.position.x - 11.0, arch_c.y, r.size.x + 22.0, r.end.y - arch_c.y), frame)
	draw_rect(Rect2(r.position.x - 11.0, arch_c.y, 3.0, r.end.y - arch_c.y), Color("8a82b8"))
	for k in range(5):
		var yy := arch_c.y + 10.0 + float(k) * (r.end.y - arch_c.y) / 5.0
		draw_rect(Rect2(r.position.x - 11.0, yy, 11.0, 2.0), Color("3a3456"))
		draw_rect(Rect2(r.end.x, yy + 14.0, 11.0, 2.0), Color("3a3456"))
	var wood := Color("6a4228") if kind != "boss" else Color("6a1a24")
	var wood_d := wood.darkened(0.35)
	draw_circle(arch_c, r.size.x * 0.5, wood_d)
	draw_rect(Rect2(r.position.x, arch_c.y, r.size.x, r.end.y - arch_c.y), wood_d)
	draw_circle(arch_c, r.size.x * 0.5 - 4.0, wood)
	draw_rect(Rect2(r.position.x + 4.0, arch_c.y, r.size.x - 8.0, r.end.y - arch_c.y), wood)
	for i in range(5):
		var x := r.position.x + 4.0 + float(i) * (r.size.x - 8.0) / 5.0
		draw_rect(Rect2(x, r.position.y + 14.0, 2.0, r.end.y - r.position.y - 14.0), wood.lightened(0.15))
		draw_rect(Rect2(x - 2.0, r.position.y + 14.0, 2.0, r.end.y - r.position.y - 14.0), wood_d)
	for y in [r.position.y + 110.0, r.end.y - 50.0]:
		draw_rect(Rect2(r.position.x + 2.0, y, r.size.x - 4.0, 12.0), DarkArt.IRON_DARK)
		draw_rect(Rect2(r.position.x + 2.0, y, r.size.x - 4.0, 3.0), Color("7a7488"))
		for sx in range(3):
			draw_rect(Rect2(r.position.x + 18.0 + float(sx) * (r.size.x - 40.0) / 2.0, y + 4.0, 4.0, 4.0), Color("b0a8c0"))
	# ring handle
	draw_arc(Vector2(r.end.x - 26.0, r.end.y - 90.0), 8.0, 0.0, TAU, 12, Color("c8a040"), 3.0)
	# tap feedback
	if pressed_door >= 0.0 and int(door.get("_i", -1)) == pressed_i:
		draw_circle(arch_c, r.size.x * 0.5, Color(light.r, light.g, light.b, 0.35 * pressed_door))
		draw_rect(Rect2(r.position.x, arch_c.y, r.size.x, r.end.y - arch_c.y), Color(light.r, light.g, light.b, 0.35 * pressed_door))
	var pulse := 0.6 + 0.4 * sin(t * 3.0 + r.position.x)
	var icon_c := arch_c + Vector2(0, 30)
	var col := Color("b0a0c0")
	if known or kind == "boss":
		match kind:
			"monster":
				col = Color("ff5060")
				DarkArt.prop(self, "skull", icon_c + Vector2(0, 22), 3.0, t, col, 0.0)
			"boss":
				col = Color("ff2040")
				DarkArt.prop(self, "skull", icon_c + Vector2(0, 26), 4.0, t, col, 0.0)
				_text(Vector2(r.position.x, r.end.y + 34.0), "BOSS", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 26, col)
			"chest":
				col = Color("ffcc40")
				draw_rect(Rect2(icon_c + Vector2(-24, -8), Vector2(48, 30)), DarkArt.WOOD)
				draw_rect(Rect2(icon_c + Vector2(-26, -14), Vector2(52, 10)), Color("8a5a2a"))
				draw_rect(Rect2(icon_c + Vector2(-5, -6), Vector2(10, 10)), col)
			"trap":
				col = Color("c0c0d0")
				for i in range(5):
					var bx := icon_c.x - 30.0 + float(i) * 15.0
					draw_colored_polygon(PackedVector2Array([Vector2(bx - 6, icon_c.y + 20), Vector2(bx, icon_c.y - 16), Vector2(bx + 6, icon_c.y + 20)]), col)
			"shrine":
				col = Color("70e090")
				draw_rect(Rect2(icon_c + Vector2(-4, -26), Vector2(8, 52)), col)
				draw_rect(Rect2(icon_c + Vector2(-18, -12), Vector2(36, 8)), col)
			"relic":
				col = Color("7affd0")
				DarkArt.prop(self, "crystal", icon_c + Vector2(0, 30), 1.6, t, col, 0.0)
		DarkArt.glow(self, icon_c, 40.0, col, 0.35 * pulse)
	else:
		_text(icon_c + Vector2(-40, 22), "?", HORIZONTAL_ALIGNMENT_CENTER, 80, 72, Color(0.85, 0.75, 1.0, 0.5 + 0.3 * pulse))

func _draw_hero(p: Vector2, s: float, fighting: bool) -> void:
	var hurt := run != null and run.hp < run.max_hp * 0.3
	DarkArt.glow(self, p + Vector2(0, -30) * s, 22.0 * s, Color("ffb060"), 0.25)
	DarkArt.resident(self, p, s, t, Color("5a2a6a") if not hurt else Color("6a2a2a"), 1.0, false)
	# sword
	var hand := p + Vector2(7, -14) * s
	var ang := -0.9 + (hero_lunge * 1.6 if fighting else sin(t * 2.0) * 0.1)
	var tip := hand + Vector2(cos(ang), sin(ang)) * 26.0 * s
	draw_line(hand, tip, Color("d0d0e0"), 2.5 * s * 0.5)
	draw_line(hand + Vector2(-4, 3) * s * 0.5, hand + Vector2(4, -3) * s * 0.5, Color("c09030"), 2.0)
	if run != null and mode == "run":
		var bar := Rect2(p + Vector2(-60, 14), Vector2(120, 12))
		draw_rect(bar, Color(0, 0, 0, 0.7))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(run.hp / run.max_hp, 0.0, 1.0), bar.size.y)), Color("60d070") if not hurt else Color("e03030"))

func _draw_monster(p: Vector2, m: Dictionary) -> void:
	if m.is_empty():
		return
	var id := String(m["id"])
	var flash := monster_hit > 0.0 and fmod(t * 20.0, 1.0) < 0.5
	var bob := sin(t * 2.2) * 6.0
	var c := p + Vector2(monster_hit * 30.0, bob)
	var boss := bool(m["boss"])
	DarkArt.glow(self, c + Vector2(0, -90), 90.0, Color("ff2040") if boss else Color("8040a0"), 0.3)
	var tint := Color.WHITE if flash else Color(1, 1, 1, 1)
	match id:
		"rat": _m_rat(c, tint, flash)
		"skeleton", "warden": _m_skeleton(c, 1.0 if id == "skeleton" else 1.4, flash, id == "warden")
		"ghoul": _m_ghoul(c, flash)
		"banshee": _m_banshee(c, flash)
		"knight": _m_knight(c, flash)
		"bone_dragon": _m_dragon(c, flash)
		"lich": _m_lich(c, flash)
		_: _m_ghoul(c, flash)
	# hp bar & name
	var bar := Rect2(p + Vector2(-110, -330), Vector2(220, 16))
	draw_rect(bar, Color(0, 0, 0, 0.75))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(m["hp"]) / float(m["max"]), 0.0, 1.0), bar.size.y)), Color("e03040"))
	draw_rect(bar, Color("ff8090"), false, 1.5)
	_text(bar.position + Vector2(-40, -8), String(m["name"]), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x + 80.0, 22, Color("ffd0d8"))

func _col(base: Color, flash: bool) -> Color:
	return Color.WHITE if flash else base

func _m_rat(c: Vector2, _tint: Color, flash: bool) -> void:
	var body := _col(Color("5a4a48"), flash)
	draw_circle(c + Vector2(0, -40), 45.0, body)
	draw_circle(c + Vector2(-50, -60), 26.0, body)
	draw_circle(c + Vector2(-62, -84), 12.0, _col(Color("8a6a68"), flash))
	draw_circle(c + Vector2(-58, -64), 5.0, Color("ff3030"))
	draw_line(c + Vector2(40, -30), c + Vector2(110, -70 + sin(t * 4.0) * 10.0), _col(Color("8a6a68"), flash), 5.0)
	for i in range(3):
		draw_line(c + Vector2(-72, -54), c + Vector2(-100, -60 + i * 6), Color("c0b0a0"), 1.5)

func _m_skeleton(c: Vector2, s: float, flash: bool, crowned: bool) -> void:
	var bone := _col(DarkArt.BONE, flash)
	var w := 4.0 * s
	var hip := c + Vector2(0, -70) * s
	var neck := c + Vector2(0, -150) * s
	draw_line(hip, neck, bone, w * 1.5)
	for i in range(4):
		var y := -95.0 - float(i) * 13.0
		draw_line(c + Vector2(-22, y) * s, c + Vector2(22, y) * s, bone, w)
	draw_line(hip, c + Vector2(-20, 0) * s, bone, w)
	draw_line(hip, c + Vector2(20, 0) * s, bone, w)
	draw_line(neck + Vector2(0, 10) * s, c + Vector2(-40, -90) * s, bone, w)
	draw_line(neck + Vector2(0, 10) * s, c + Vector2(40, -110) * s, bone, w)
	draw_line(c + Vector2(40, -110) * s, c + Vector2(60, -190) * s, Color("b8b8c8"), w)
	DarkArt.prop(self, "skull", neck + Vector2(0, 4) * s, 3.4 * s, t, Color.WHITE, 0.0)
	draw_circle(neck + Vector2(-8, -20) * s, 3.0 * s, Color("ff4040"))
	draw_circle(neck + Vector2(8, -20) * s, 3.0 * s, Color("ff4040"))
	if crowned:
		var top := neck + Vector2(0, -40) * s
		draw_colored_polygon(PackedVector2Array([top + Vector2(-20, 10), top + Vector2(-20, -10), top + Vector2(-10, 0), top + Vector2(0, -16), top + Vector2(10, 0), top + Vector2(20, -10), top + Vector2(20, 10)]), Color("e0b040"))

func _m_ghoul(c: Vector2, flash: bool) -> void:
	var skin := _col(Color("4a6a3a"), flash)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-40, 0), c + Vector2(-50, -120), c + Vector2(50, -130), c + Vector2(40, 0)]), _col(Color("2a2a22"), flash))
	draw_circle(c + Vector2(10, -150), 34.0, skin)
	draw_circle(c + Vector2(-2, -156), 6.0, Color("ffe060"))
	draw_circle(c + Vector2(22, -156), 6.0, Color("ffe060"))
	draw_rect(Rect2(c + Vector2(-8, -136), Vector2(36, 8)), Color("200808"))
	for i in range(4):
		draw_line(c + Vector2(-4 + i * 9, -136), c + Vector2(-2 + i * 9, -130), Color.WHITE, 2.0)
	var claw := sin(t * 3.0) * 10.0
	draw_line(c + Vector2(-40, -100), c + Vector2(-90, -60 + claw), skin, 12.0)
	draw_line(c + Vector2(45, -100), c + Vector2(95, -70 - claw), skin, 12.0)

func _m_banshee(c: Vector2, flash: bool) -> void:
	var col := _col(Color(0.7, 0.85, 1.0, 0.75), flash)
	var top := c + Vector2(0, -190)
	DarkArt.glow(self, top + Vector2(0, 60), 80.0, Color("b9d6ff"), 0.4)
	var pts := PackedVector2Array([top + Vector2(-40, 30), top + Vector2(40, 30)])
	for i in range(7):
		var x := 60.0 - float(i) * 20.0
		pts.append(top + Vector2(x, 180.0 + sin(t * 3.0 + float(i)) * 14.0 + float(i % 2) * 20.0))
	draw_colored_polygon(pts, col)
	draw_circle(top + Vector2(0, 20), 38.0, col)
	draw_line(top + Vector2(-34, 0), top + Vector2(-60, 90), Color(0.9, 0.9, 1.0, 0.6), 6.0)
	draw_line(top + Vector2(34, 0), top + Vector2(60, 90), Color(0.9, 0.9, 1.0, 0.6), 6.0)
	draw_circle(top + Vector2(-12, 16), 7.0, Color("101020"))
	draw_circle(top + Vector2(12, 16), 7.0, Color("101020"))
	draw_circle(top + Vector2(0, 40), 10.0 + sin(t * 8.0) * 3.0, Color("101020"))

func _m_knight(c: Vector2, flash: bool) -> void:
	var steel := _col(Color("5a5a6a"), flash)
	draw_rect(Rect2(c + Vector2(-45, -170), Vector2(90, 110)), steel)
	draw_rect(Rect2(c + Vector2(-35, -60), Vector2(25, 60)), steel)
	draw_rect(Rect2(c + Vector2(10, -60), Vector2(25, 60)), steel)
	draw_rect(Rect2(c + Vector2(-50, -175), Vector2(100, 14)), _col(Color("3a3a48"), flash))
	# no head: green flame from the neck
	DarkArt.flame(self, c + Vector2(0, -175), 4.0, t, 3.0, Color("60ff80"))
	draw_rect(Rect2(c + Vector2(-95, -160), Vector2(40, 70)), _col(Color("6a1a20"), flash))
	draw_line(c + Vector2(50, -120), c + Vector2(110, -240), Color("c8c8d8"), 7.0)
	# carried head under arm
	DarkArt.prop(self, "skull", c + Vector2(60, -95), 2.4, t, Color.WHITE, 0.0)

func _m_dragon(c: Vector2, flash: bool) -> void:
	var bone := _col(DarkArt.BONE, flash)
	var wing := sin(t * 2.0) * 20.0
	draw_colored_polygon(PackedVector2Array([c + Vector2(-20, -140), c + Vector2(-200, -260 - wing), c + Vector2(-120, -120)]), Color(0.3, 0.1, 0.15, 0.8))
	draw_colored_polygon(PackedVector2Array([c + Vector2(20, -140), c + Vector2(200, -260 - wing), c + Vector2(120, -120)]), Color(0.3, 0.1, 0.15, 0.8))
	for i in range(6):
		draw_circle(c + Vector2(-60 + i * 22, -80 - sin(float(i)) * 20.0), 16.0, bone)
	draw_line(c + Vector2(-60, -80), c + Vector2(-150, -20), bone, 8.0)
	draw_line(c + Vector2(60, -100), c + Vector2(60, -200), bone, 12.0)
	var head := c + Vector2(60, -220)
	draw_colored_polygon(PackedVector2Array([head + Vector2(-30, -20), head + Vector2(60, 0), head + Vector2(-30, 25)]), bone)
	draw_circle(head + Vector2(0, -4), 6.0, Color("ff3030"))
	DarkArt.flame(self, head + Vector2(70, 10), 3.0, t, 1.0, Color("a040ff"))

func _m_lich(c: Vector2, flash: bool) -> void:
	var robe := _col(Color("2a1a3a"), flash)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-70, 0), c + Vector2(-40, -200), c + Vector2(40, -200), c + Vector2(70, 0)]), robe)
	DarkArt.prop(self, "skull", c + Vector2(0, -200), 4.0, t, Color.WHITE, 0.0)
	draw_circle(c + Vector2(-9, -228), 4.0, Color("7affd0"))
	draw_circle(c + Vector2(9, -228), 4.0, Color("7affd0"))
	var top := c + Vector2(0, -250)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-26, 10), top + Vector2(-26, -12), top + Vector2(-13, 0), top + Vector2(0, -20), top + Vector2(13, 0), top + Vector2(26, -12), top + Vector2(26, 10)]), Color("c49bff"))
	draw_line(c + Vector2(80, 0), c + Vector2(80, -260), DarkArt.WOOD, 6.0)
	DarkArt.prop(self, "crystal", c + Vector2(80, -250), 1.8, t, Color("c49bff"), 0.0)

func _draw_timing_bar() -> void:
	draw_rect(BAR.grow(4.0), Color("2a1a34"))
	draw_rect(BAR, Color("0a070c"))
	var good := Rect2(BAR.position.x + BAR.size.x * 0.25, BAR.position.y, BAR.size.x * 0.5, BAR.size.y)
	draw_rect(good, Color(0.5, 0.3, 0.1, 0.5))
	var crit := Rect2(BAR.position.x + BAR.size.x * 0.4625, BAR.position.y, BAR.size.x * 0.075, BAR.size.y)
	draw_rect(crit, Color(1.0, 0.8, 0.2, 0.85))
	var mx := BAR.position.x + marker * BAR.size.x
	draw_rect(Rect2(mx - 4.0, BAR.position.y - 10.0, 8.0, BAR.size.y + 20.0), Color.WHITE)
	_text(BAR.position + Vector2(0, BAR.size.y + 30.0), "Strike when the marker hits the gold", HORIZONTAL_ALIGNMENT_CENTER, BAR.size.x, 17, Color("e8d8ff"))

var _f: Font = null
func _font() -> Font:
	if _f == null:
		_f = load("res://fonts/Nunito-ExtraBold.woff2")
	return _f

func _text(pos: Vector2, s: String, align: int, width: float, size: int, col: Color) -> void:
	texts.append([pos, s, align, width, size, col])
