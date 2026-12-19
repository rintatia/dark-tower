extends Control
## Catacomb hunting grounds. Spend a torch, choose doors, strike monsters with
## a timing bar, gather gold, shards, materials and seeds, then retreat.
## The scene renders through a 1/3 SubViewport for chunky pixel art.

signal closed

const DungeonCanvas := preload("res://scripts/dungeon_canvas.gd")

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

var canvas: Node2D
var _text_layer: Control
var info: Label
var msg: Label
var actions: HBoxContainer
var door_buttons: Array[Button] = []
## 720x1280 layer kept centred on screen so buttons sit exactly on the art.
var stage: Control
var _cam: Camera2D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := SubViewportContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.stretch = true
	frame.stretch_shrink = 2
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(frame)
	var vp := SubViewport.new()
	vp.gui_disable_input = true
	vp.snap_2d_vertices_to_pixel = true
	frame.add_child(vp)
	canvas = DungeonCanvas.new()
	vp.add_child(canvas)
	var cam := Camera2D.new()
	_cam = cam
	cam.position = Vector2(360, 640)
	cam.zoom = Vector2(0.5, 0.5)
	canvas.add_child(cam)

	stage = Control.new()
	stage.size = Vector2(720, 1280)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text_layer := Control.new()
	text_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_layer.draw.connect(func() -> void:
		var f: Font = get_theme_default_font()
		for e in canvas.texts:
			var col: Color = e[5]
			var tp: Vector2 = e[0] + stage.position
			text_layer.draw_string_outline(f, tp, String(e[1]), e[2], e[3], e[4], 6, Color(0.02, 0, 0.04, col.a))
			text_layer.draw_string(f, tp, String(e[1]), e[2], e[3], e[4], col))
	text_layer.set_process(true)
	add_child(text_layer)
	add_child(stage)
	_text_layer = text_layer
	var top := PanelContainer.new()
	top.position = Vector2(8, 8)
	top.size = Vector2(704, 120)
	top.add_theme_stylebox_override("panel", PixelUI.frame(Color("120e26"), Color("8a5ad8"), Color("ff6070"), 12))
	stage.add_child(top)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 19)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	msg = Label.new()
	msg.position = Vector2(30, 900)
	msg.size = Vector2(660, 110)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 19)
	msg.add_theme_color_override("font_color", Color("f0e0c8"))
	stage.add_child(msg)
	actions = HBoxContainer.new()
	actions.position = Vector2(14, 1010)
	actions.size = Vector2(692, 90)
	actions.add_theme_constant_override("separation", 10)
	stage.add_child(actions)
	for i in range(3):
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for s in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		var idx := i
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.pressed.connect(func() -> void: _on_door(idx))
		stage.add_child(b)
		door_buttons.append(b)
	pick_depth = Game.dungeon_max_depth()
	_show_lobby()

func _process(delta: float) -> void:
	t += delta
	stage.position = ((size - stage.size) * 0.5).round()
	var centred := stage.position.y
	stage.position.y = maxf(stage.position.y, PixelUI.safe_insets(self).x - 6.0)
	# move the pixel scene with the stage so doors stay under their buttons
	_cam.position.y = 640.0 - (stage.position.y - centred)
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
	canvas.run = run
	canvas.realm = run.realm_def if run != null else DungeonRun.realm(Game.realm)
	canvas.t = t
	canvas.mode = mode
	canvas.marker = marker
	canvas.popups = popups
	canvas.shake = shake
	canvas.hero_lunge = hero_lunge
	canvas.monster_hit = monster_hit
	if canvas.pressed_door >= 0.0:
		canvas.pressed_door -= delta * 3.0
	if _text_layer:
		_text_layer.queue_redraw()

# ------------------------------------------------------------------ UI states
func _btn(text: String, cb: Callable, icon_name: String = "", danger: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_font_size_override("font_size", 20)
	if icon_name != "":
		PixelUI.center_content(b, text, PixelUI.icon_texture(icon_name, 3), 20)
	if danger:
		b.add_theme_stylebox_override("normal", PixelUI.box(Color("8a1020"), Color("e04050"), Color("4a060e")))
		b.add_theme_stylebox_override("hover", PixelUI.box(Color("a01828"), Color("ff6070"), Color("5a0a14")))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return b

func _set_actions(buttons: Array) -> void:
	for c in actions.get_children():
		actions.remove_child(c)
		c.queue_free()
	for b in buttons:
		actions.add_child(b)

func _layout_doors() -> void:
	var n := 0 if run == null or mode != "run" or run.state != "choose" else run.doors.size()
	for i in range(3):
		var b := door_buttons[i]
		b.visible = i < n
		if i < n:
			var r: Rect2 = canvas._door_rect(i, n)
			b.position = r.position - Vector2(16, 16)
			b.size = r.size + Vector2(32, 32)

func _show_lobby() -> void:
	mode = "lobby"
	run = null
	_layout_doors()
	var rd := DungeonRun.realm(Game.realm)
	msg.text = "%s: %s\nTap Realm to switch dungeons (%d/%d unlocked)." % [String(rd["name"]), String(rd["rule"]), Game.unlocked_realms().size(), DungeonRun.REALMS.size()]
	var minus := _btn("-", func() -> void: pick_depth = maxi(1, pick_depth - 1))
	minus.custom_minimum_size = Vector2(72, 76)
	minus.size_flags_horizontal = Control.SIZE_FILL
	var plus := _btn("+", func() -> void: pick_depth = mini(Game.dungeon_max_depth(), pick_depth + 1))
	plus.custom_minimum_size = Vector2(72, 76)
	plus.size_flags_horizontal = Control.SIZE_FILL
	var enter := _btn("Enter", _enter, "torch")
	enter.add_theme_stylebox_override("normal", PixelUI.box(Color("3a8a3a"), Color("7ad06a"), Color("1e4a1e")))
	var back := _btn("Leave", func() -> void: closed.emit())
	back.custom_minimum_size = Vector2(110, 76)
	back.size_flags_horizontal = Control.SIZE_FILL
	var realm_btn := _btn("Realm", _next_realm, "book")
	realm_btn.custom_minimum_size = Vector2(150, 76)
	realm_btn.size_flags_horizontal = Control.SIZE_FILL
	_set_actions([minus, enter, plus, realm_btn, back])

func _next_realm() -> void:
	var list := Game.unlocked_realms()
	var i := list.find(Game.realm)
	Game.realm = String(list[(i + 1) % list.size()])
	var nxt := ""
	for r in DungeonRun.REALMS:
		if not Game.realm_unlocked(String(r["id"])):
			nxt = "\nNext realm: %s at level %d" % [String(r["name"]), int(r["unlock"])]
			break
	var rd := DungeonRun.realm(Game.realm)
	msg.text = "%s: %s%s" % [String(rd["name"]), String(rd["rule"]), nxt]
	Sfx.play("click")

func _update_lobby_info() -> void:
	var eta := Game.torch_eta()
	var eta_txt := "" if eta <= 0.0 else "  (next in %d:%02d)" % [int(eta) / 60, int(eta) % 60]
	info.text = "%s HUNT\nTorches %d/%d%s\nDepth %d / %d    HP %d    ATK %d" % [String(DungeonRun.realm(Game.realm)["name"]).to_upper(), Game.torches, Game.max_torches(), eta_txt, pick_depth, Game.dungeon_max_depth(), int(Game.hero_max_hp()), int(Game.hero_attack())]

func _enter() -> void:
	if not Game.use_torch():
		Sfx.play("error")
		return
	run = DungeonRun.new()
	run.start(pick_depth, Game.hero_max_hp(), Game.hero_attack(), -1, Game.dungeon_loot_table(pick_depth), Game.realm)
	mode = "run"
	Sfx.play("build")
	_refresh_run()

func _refresh_run() -> void:
	if run == null:
		return
	msg.text = run.message
	info.text = "Depth %d  Room %d%s\nHP %d/%d   ATK %d\nLoot: %d gold, %d shards, %d items" % [run.depth, run.room + 1, "  BOSS" if run.is_boss_room() else "", int(maxf(run.hp, 0.0)), int(run.max_hp), int(run.atk), int(run.gold), run.shards, run.items.size()]
	# one full sweep takes about 2-4 seconds; a little quicker deeper down
	marker_speed = minf(1.5 + 0.12 * float(run.depth), 2.6)
	match run.state:
		"choose":
			_set_actions([_btn("Return to the tower with loot", _retreat, "bag")])
		"combat":
			var strike := _btn("STRIKE!", _strike, "sword", true)
			var flee := _btn("Flee", func() -> void:
				run.flee()
				shake = 0.6
				_refresh_run())
			flee.custom_minimum_size = Vector2(160, 76)
			flee.size_flags_horizontal = Control.SIZE_FILL
			_set_actions([strike, flee])
		"dead", "retreated":
			_finish()
	_layout_doors()

func _on_door(i: int) -> void:
	if run == null or run.state != "choose":
		return
	canvas.pressed_i = i
	canvas.pressed_door = 1.0
	Sfx.play("click")
	var before_hp := run.hp
	var before_gold := run.gold
	run.choose(i)
	if run.hp < before_hp:
		shake = 0.8
		_popup(Vector2(360, 600), "-%d" % int(before_hp - maxf(run.hp, 0.0)), Color("ff5060"))
		Sfx.play("error")
	elif run.gold > before_gold:
		_popup(Vector2(360, 560), "+%d gold" % int(run.gold - before_gold), Color("ffcc40"))
		Sfx.play("coin")
	elif run.hp > before_hp:
		_popup(Vector2(360, 560), "+%d HP" % int(run.hp - before_hp), Color("70e090"))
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
		_popup(Vector2(470, 430), ("CRIT %d" if acc >= 0.85 else "%d") % int(dmg), Color("ffe060") if acc >= 0.85 else Color.WHITE)
		Sfx.play("coin" if acc >= 0.85 else "build")
	else:
		_popup(Vector2(470, 430), "Miss", Color("a0a0b0"))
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
	var names: Array[String] = []
	for id in run.items:
		names.append(String(Game.item_def(String(id)).get("name", id)))
	info.text = ("HUNT COMPLETE" if run.state == "retreated" else "YOU FELL") + "\nRooms %d   Kills %d   Bosses %d\nBrought home %d gold, %d shards" % [run.rooms_cleared, run.kills, run.bosses_slain, int(run.gold), run.shards]
	msg.text = run.message + ("\nLoot: " + ", ".join(names) if not names.is_empty() else "")
	_set_actions([_btn("Hunt again", _show_lobby, "sword"), _btn("To the tower", func() -> void: closed.emit(), "hammer")])
	_layout_doors()

func _popup(p: Vector2, text: String, col: Color) -> void:
	popups.append({"p": p, "text": text, "col": col, "life": 1.2})
