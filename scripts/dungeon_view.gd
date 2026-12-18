extends Control
## Full-screen catacomb dungeon mini game. Spend a torch, pick doors, strike
## monsters with a timing bar, and bring the loot back up to the tower.

signal closed

var run: DungeonRun = null
var t: float = 0.0
var mode: String = "lobby"   # lobby | run | summary
var pick_depth: int = 1
var marker: float = 0.5
var marker_speed: float = 2.6
var popups: Array = []
var shake: float = 0.0
var hero_lunge: float = 0.0
var monster_hit: float = 0.0

var info: Label
var msg: Label
var actions: HBoxContainer
var door_buttons: Array[Button] = []

const SCENE := Rect2(0, 150, 720, 640)
const BAR := Rect2(110, 820, 500, 34)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	info = Label.new()
	info.position = Vector2(20, 20)
	info.size = Vector2(680, 120)
	info.add_theme_font_size_override("font_size", 21)
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	info.add_theme_constant_override("outline_size", 4)
	add_child(info)
	msg = Label.new()
	msg.position = Vector2(30, 880)
	msg.size = Vector2(660, 110)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 20)
	msg.add_theme_color_override("font_color", Color("f0e0c8"))
	msg.add_theme_color_override("font_outline_color", Color.BLACK)
	msg.add_theme_constant_override("outline_size", 4)
	add_child(msg)
	actions = HBoxContainer.new()
	actions.position = Vector2(20, 1000)
	actions.size = Vector2(680, 100)
	actions.add_theme_constant_override("separation", 12)
	add_child(actions)
	for i in range(3):
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		var idx := i
		b.pressed.connect(func() -> void: _on_door(idx))
		add_child(b)
		door_buttons.append(b)
	pick_depth = Game.dungeon_max_depth()
	_show_lobby()

func _process(delta: float) -> void:
	t += delta
	shake = maxf(0.0, shake - delta * 3.0)
	hero_lunge = maxf(0.0, hero_lunge - delta * 4.0)
	monster_hit = maxf(0.0, monster_hit - delta * 3.0)
	if mode == "run" and run != null and run.state == "combat":
		marker = 0.5 + 0.5 * sin(t * marker_speed)
	for p in popups:
		p["life"] = float(p["life"]) - delta
	popups = popups.filter(func(p: Dictionary) -> bool: return float(p["life"]) > 0.0)
	if mode == "lobby":
		_update_lobby_info()
	queue_redraw()

# ------------------------------------------------------------------ UI states
func _btn(text: String, cb: Callable, danger: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_font_size_override("font_size", 22)
	if danger:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("6a0a14")
		sb.border_color = Color("ff6070")
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(12)
		b.add_theme_stylebox_override("normal", sb)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return b

func _set_actions(buttons: Array) -> void:
	for c in actions.get_children():
		c.queue_free()
	for b in buttons:
		actions.add_child(b)

func _layout_doors() -> void:
	var n := 0 if run == null or mode != "run" or run.state != "choose" else run.doors.size()
	for i in range(3):
		var b := door_buttons[i]
		b.visible = i < n
		if i < n:
			var r := _door_rect(i, n)
			b.position = r.position
			b.size = r.size

func _show_lobby() -> void:
	mode = "lobby"
	run = null
	_layout_doors()
	msg.text = "Semua sumber daya menara bisa didapat dari sini — tanpa iklan, tanpa pembelian. Bangun Arena Tulang & Pandai Besi untuk serangan, Kapel & Pemandian Darah untuk nyawa."
	var minus := _btn("−", func() -> void: pick_depth = maxi(1, pick_depth - 1))
	minus.custom_minimum_size = Vector2(80, 76)
	minus.size_flags_horizontal = Control.SIZE_FILL
	var plus := _btn("+", func() -> void: pick_depth = mini(Game.dungeon_max_depth(), pick_depth + 1))
	plus.custom_minimum_size = Vector2(80, 76)
	plus.size_flags_horizontal = Control.SIZE_FILL
	var enter := _btn("Masuk (1 obor)", _enter)
	var back := _btn("Kembali", func() -> void: closed.emit())
	back.custom_minimum_size = Vector2(150, 76)
	back.size_flags_horizontal = Control.SIZE_FILL
	_set_actions([minus, enter, plus, back])

func _update_lobby_info() -> void:
	var eta := Game.torch_eta()
	var eta_txt := "" if eta <= 0.0 else "  (obor berikut %d:%02d)" % [int(eta) / 60, int(eta) % 60]
	info.text = "DUNGEON KATAKOMBA\nObor %d/%d%s\nKedalaman %d / %d   ·   Nyawa %d   ·   Serang %d" % [Game.torches, Game.max_torches(), eta_txt, pick_depth, Game.dungeon_max_depth(), int(Game.hero_max_hp()), int(Game.hero_attack())]

func _enter() -> void:
	if not Game.use_torch():
		Sfx.play("error")
		return
	run = DungeonRun.new()
	run.start(pick_depth, Game.hero_max_hp(), Game.hero_attack())
	mode = "run"
	Sfx.play("build")
	_refresh_run()

func _refresh_run() -> void:
	if run == null:
		return
	msg.text = run.message
	info.text = "Kedalaman %d · Ruang %d%s\nNyawa %d/%d   Serang %d\nJarahan: %d emas · %d Pecahan Jiwa" % [run.depth, run.room + 1, "  (BOS)" if run.is_boss_room() else "", int(run.hp), int(run.max_hp), int(run.atk), int(run.gold), run.shards]
	marker_speed = 2.4 + 0.35 * float(run.depth)
	match run.state:
		"choose":
			_set_actions([_btn("Pulang ke Menara (bawa jarahan)", _retreat)])
		"combat":
			var strike := _btn("SERANG!", _strike, true)
			var flee := _btn("Kabur", func() -> void:
				run.flee()
				shake = 0.6
				_refresh_run())
			flee.custom_minimum_size = Vector2(170, 76)
			flee.size_flags_horizontal = Control.SIZE_FILL
			_set_actions([strike, flee])
		"dead", "retreated":
			_finish()
	_layout_doors()

func _on_door(i: int) -> void:
	if run == null or run.state != "choose":
		return
	Sfx.play("click")
	var before_hp := run.hp
	var before_gold := run.gold
	run.choose(i)
	if run.hp < before_hp:
		shake = 0.8
		_popup(Vector2(360, 600), "-%d" % int(before_hp - maxf(run.hp, 0.0)), Color("ff5060"))
		Sfx.play("error")
	elif run.gold > before_gold:
		_popup(Vector2(360, 560), "+%d emas" % int(run.gold - before_gold), Color("ffcc40"))
		Sfx.play("coin")
	elif run.hp > before_hp:
		_popup(Vector2(360, 560), "+%d nyawa" % int(run.hp - before_hp), Color("70e090"))
		Sfx.play("done")
	if run.state == "combat":
		Sfx.play("alarm")
	_refresh_run()

func _strike() -> void:
	if run == null or run.state != "combat":
		return
	var acc := 1.0 - absf(marker - 0.5) / 0.5
	var hp_before := run.hp
	var dmg := run.strike(acc)
	hero_lunge = 1.0
	if dmg > 0.0:
		monster_hit = 1.0
		_popup(Vector2(470, 430), ("KRITIS %d" if acc >= 0.85 else "%d") % int(dmg), Color("ffe060") if acc >= 0.85 else Color.WHITE)
		Sfx.play("coin" if acc >= 0.85 else "build")
	else:
		_popup(Vector2(470, 430), "Meleset", Color("a0a0b0"))
	if run.hp < hp_before:
		shake = 0.5
		_popup(Vector2(220, 620), "-%d" % int(hp_before - maxf(run.hp, 0.0)), Color("ff5060"))
	_refresh_run()

func _retreat() -> void:
	run.retreat()
	_refresh_run()

func _finish() -> void:
	mode = "summary"
	Game.bank_dungeon(run)
	Sfx.play("done" if run.state == "retreated" else "error")
	info.text = ("EKSPEDISI SELESAI" if run.state == "retreated" else "KAU TUMBANG") + "\nRuang dijelajahi: %d   ·   Bos dikalahkan: %d\nDibawa pulang: %d emas · %d Pecahan Jiwa" % [run.rooms_cleared, run.bosses_slain, int(run.gold), run.shards]
	msg.text = run.message
	_set_actions([_btn("Kembali ke lobi dungeon", _show_lobby), _btn("Ke menara", func() -> void: closed.emit())])
	_layout_doors()

func _popup(p: Vector2, text: String, col: Color) -> void:
	popups.append({"p": p, "text": text, "col": col, "life": 1.2})

# ------------------------------------------------------------------ drawing
func _door_rect(i: int, n: int) -> Rect2:
	var w := 170.0
	var h := 260.0
	var gap := 50.0
	var total := float(n) * w + float(n - 1) * gap
	var x0 := 360.0 - total * 0.5
	return Rect2(x0 + float(i) * (w + gap), 470.0, w, h)

func _draw() -> void:
	var off := Vector2(sin(t * 60.0), cos(t * 47.0)) * shake * 8.0
	draw_set_transform(off, 0.0, Vector2.ONE)
	draw_rect(Rect2(Vector2(-20, -20), size + Vector2(40, 40)), Color("06040a"))
	_draw_corridor()
	if mode == "lobby":
		_draw_lobby_art()
	elif mode == "run" and run != null:
		if run.state == "choose":
			for i in range(run.doors.size()):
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
		draw_string(ThemeDB.fallback_font, pos + Vector2(-120, 0), String(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, 240, 34, Color(c.r, c.g, c.b, clampf(life, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_corridor() -> void:
	var r := SCENE
	var stone := Color("1a1418")
	draw_rect(r, stone)
	var vanish := Vector2(360, 430)
	# perspective walls
	draw_colored_polygon(PackedVector2Array([r.position, vanish + Vector2(-140, -150), vanish + Vector2(-140, 250), Vector2(r.position.x, r.end.y)]), Color("120d12"))
	draw_colored_polygon(PackedVector2Array([Vector2(r.end.x, r.position.y), vanish + Vector2(140, -150), vanish + Vector2(140, 250), r.end]), Color("120d12"))
	draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y), vanish + Vector2(-140, 250), vanish + Vector2(140, 250), r.end]), Color("0e0a0c"))
	for i in range(8):
		var y := r.position.y + float(i) * 80.0
		draw_line(Vector2(0, y), vanish + Vector2(-140, -150 + float(i) * 50.0), Color(0, 0, 0, 0.4), 1.0)
		draw_line(Vector2(720, y), vanish + Vector2(140, -150 + float(i) * 50.0), Color(0, 0, 0, 0.4), 1.0)
	DarkArt.prop(self, "torch", Vector2(60, 420), 2.2, t, Color.ORANGE, 1.0)
	DarkArt.prop(self, "torch", Vector2(660, 420), 2.2, t, Color.ORANGE, 2.0)
	DarkArt.prop(self, "chains", Vector2(140, 210), 1.5, t, Color.WHITE, 0.0)
	DarkArt.prop(self, "chains", Vector2(580, 210), 1.5, t, Color.WHITE, 0.0)
	DarkArt.prop(self, "bones", Vector2(110, 770), 1.6, t, Color.WHITE, 0.0)
	DarkArt.prop(self, "skull", Vector2(620, 770), 2.0, t, Color.WHITE, 0.0)
	# drifting dust
	for i in range(14):
		var ph := fmod(t * 0.05 + float(i) * 0.071, 1.0)
		draw_circle(Vector2(fmod(float(i) * 97.0 + t * 8.0, 720.0), r.end.y - ph * r.size.y), 1.5, Color(1, 0.9, 0.7, 0.25 * (1.0 - ph)))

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
	var frame := Color("4a4652")
	draw_circle(arch_c, r.size.x * 0.5 + 10.0, frame)
	draw_rect(Rect2(r.position.x - 10.0, arch_c.y, r.size.x + 20.0, r.end.y - arch_c.y), frame)
	var wood := Color("3a2416") if kind != "boss" else Color("3a0a10")
	draw_circle(arch_c, r.size.x * 0.5, wood)
	draw_rect(Rect2(r.position.x, arch_c.y, r.size.x, r.end.y - arch_c.y), wood)
	for i in range(4):
		var x := r.position.x + float(i + 1) * r.size.x / 5.0
		draw_line(Vector2(x, r.position.y + 20.0), Vector2(x, r.end.y), Color("24160c"), 3.0)
	for y in [r.position.y + 110.0, r.end.y - 50.0]:
		draw_rect(Rect2(r.position.x, y, r.size.x, 10.0), DarkArt.IRON)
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
				draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.end.y + 34.0), "BOS", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 26, col)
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
		draw_string(ThemeDB.fallback_font, icon_c + Vector2(-40, 22), "?", HORIZONTAL_ALIGNMENT_CENTER, 80, 72, Color(0.85, 0.75, 1.0, 0.5 + 0.3 * pulse))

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
	draw_string(ThemeDB.fallback_font, bar.position + Vector2(-40, -8), String(m["name"]), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x + 80.0, 22, Color("ffd0d8"))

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
	draw_string(ThemeDB.fallback_font, BAR.position + Vector2(0, -16), "Tekan SERANG saat penanda di zona emas", HORIZONTAL_ALIGNMENT_CENTER, BAR.size.x, 17, Color("e8d8ff"))
