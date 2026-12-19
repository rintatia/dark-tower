extends Control
## The Arcade: pick one of the mini games, spend a token, play, get rewards.
## Games draw in a 1/2 SubViewport for pixel art; text is drawn crisp on top.

signal closed

class ArcadeCanvas extends Node2D:
	var game = null
	var t: float = 0.0
	var texts: Array = []

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-400, -400, 1520, 2080), Color("06040a"))
		if game == null:
			_draw_lobby()
			texts = []
			return
		var off := Vector2(sin(t * 60.0), cos(t * 47.0)) * float(game.shake) * 8.0
		draw_set_transform(off, 0.0, Vector2.ONE)
		game.draw(self)
		texts = game.texts
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(ArcadeGames.AREA, Color("4a3a60"), false, 4.0)

	func _draw_lobby() -> void:
		for i in range(40):
			var x := fmod(float(i) * 131.0, 720.0)
			var y := fmod(float(i) * 71.0 + t * 12.0, 1280.0)
			draw_rect(Rect2(x, y, 3, 3), Color(0.8, 0.5, 1.0, 0.35))
		DarkArt.glow(self, Vector2(360, 120), 160.0, Color("b070ff"), 0.25)

var canvas: ArcadeCanvas
var text_layer: Control
var ui: Control
var header: Label
var game = null
var game_id: String = ""
var mode: String = "lobby"   # lobby | play | result
var t: float = 0.0
var _dragging: bool = false
## Started from a character's challenge: play this game free, then pay out.
var direct_game: String = ""
var challenge: Dictionary = {}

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
	canvas = ArcadeCanvas.new()
	vp.add_child(canvas)
	var cam := Camera2D.new()
	cam.position = Vector2(360, 640)
	cam.zoom = Vector2(0.5, 0.5)
	canvas.add_child(cam)

	text_layer = Control.new()
	text_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_layer.draw.connect(_draw_texts)
	add_child(text_layer)

	header = Label.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_top = 10
	header.offset_bottom = 150
	header.offset_left = 10
	header.offset_right = -10
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_font_size_override("font_size", 22)
	header.add_theme_color_override("font_color", Color("f0e6ff"))
	header.add_theme_color_override("font_outline_color", Color("0a060e"))
	header.add_theme_constant_override("outline_size", 6)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(header)

	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	_show_lobby()
	if direct_game != "":
		_start(direct_game, true)

## Screen position to the 720x1280 game world.
func _to_world(p: Vector2) -> Vector2:
	return p - size * 0.5 + Vector2(360, 640)

func _world_to_screen(p: Vector2) -> Vector2:
	return p + size * 0.5 - Vector2(360, 640)

func _gui_input(ev: InputEvent) -> void:
	if mode != "play" or game == null:
		return
	# Touches arrive as mouse events too (emulate_mouse_from_touch), so only
	# mouse events are used: one tap = one action, on phones and desktop.
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed:
				game.tap(_to_world(mb.position))
			accept_event()
	elif ev is InputEventMouseMotion and _dragging:
		game.drag(_to_world((ev as InputEventMouseMotion).position))
		accept_event()

func _process(delta: float) -> void:
	t += delta
	var si := PixelUI.safe_insets(self)
	header.offset_top = 10 + si.x
	header.offset_bottom = 150 + si.x
	canvas.t = t
	if mode == "lobby":
		var eta := Game.arcade_eta()
		var eta_txt := "" if eta <= 0.0 else "  (next in %d:%02d)" % [int(eta) / 60, int(eta) % 60]
		header.text = "ARCADE\nTokens %d/%d%s\nPlay to earn gold, EXP, Soul Shards and items" % [Game.arcade_tokens, Game.max_arcade_tokens(), eta_txt]
	elif mode == "play" and game != null:
		game.tick(minf(delta, 0.05))
		var info := ArcadeGames.info(game_id)
		var bits: Array[String] = [String(info["name"]), "Score %d" % int(game.score)]
		if float(game.time_left) < 900.0:
			bits.append("Time %d" % int(ceil(float(game.time_left))))
		if int(game.lives) > 0:
			bits.append("Lives %d" % int(game.lives))
		header.text = "   ".join(bits)
		if bool(game.over):
			_finish()
	text_layer.queue_redraw()

func _draw_texts() -> void:
	var f: Font = get_theme_default_font()
	for e in canvas.texts:
		var col: Color = e[5]
		var p: Vector2 = _world_to_screen(e[0])
		text_layer.draw_string_outline(f, p, String(e[1]), e[2], e[3], e[4], 6, Color(0.02, 0, 0.04, col.a))
		text_layer.draw_string(f, p, String(e[1]), e[2], e[3], e[4], col)

func _clear_ui() -> void:
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()

func _btn(text: String, cb: Callable, icon_name: String = "", green: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	if icon_name != "":
		b.icon = PixelUI.icon_texture(icon_name, 3)
	if green:
		b.add_theme_stylebox_override("normal", PixelUI.box(Color("3a8a3a"), Color("7ad06a"), Color("1e4a1e")))
		b.add_theme_stylebox_override("hover", PixelUI.box(Color("4a9a4a"), Color("8ae07a"), Color("2a5a2a")))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return b

func _show_lobby() -> void:
	mode = "lobby"
	game = null
	canvas.game = null
	_clear_ui()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 160
	scroll.offset_bottom = -110
	scroll.offset_left = 16
	scroll.offset_right = -16
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 10
	ui.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for g in ArcadeGames.LIST:
		var id := String(g["id"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", PixelUI.box(Color("1c1428"), Color("4a3a66"), Color("0a070e")))
		list.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var ic := TextureRect.new()
		ic.texture = PixelUI.icon_texture(String(g["icon"]), 5)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.custom_minimum_size = Vector2(70, 70)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(ic)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)
		var name := Label.new()
		name.text = String(g["name"])
		name.add_theme_font_size_override("font_size", 22)
		name.add_theme_color_override("font_color", Color("ffd84a"))
		col.add_child(name)
		var desc := Label.new()
		desc.text = String(g["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 15)
		desc.add_theme_color_override("font_color", Color("b8a8c8"))
		col.add_child(desc)
		var best := Label.new()
		best.text = "Best: %d" % int(Game.arcade_best.get(id, 0))
		best.add_theme_font_size_override("font_size", 15)
		best.add_theme_color_override("font_color", Color("7affd0"))
		col.add_child(best)
		var locked := Game.tower_level < ArcadeGames.unlock_level(id)
		var play := _btn("Lv %d" % ArcadeGames.unlock_level(id) if locked else "Play", func() -> void: _start(id), "", not locked)
		play.disabled = locked
		play.custom_minimum_size = Vector2(110, 70)
		if locked:
			card.modulate = Color(0.6, 0.55, 0.7)
			best.text = "Unlocks at tower level %d" % ArcadeGames.unlock_level(id)
		play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(play)
	PixelUI.touch_scroll(list)
	var back := _btn("Back to the tower", func() -> void: closed.emit(), "hammer")
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	back.offset_left = 16
	back.offset_right = -16
	back.offset_top = -96
	back.offset_bottom = -16
	ui.add_child(back)

func _start(id: String, free: bool = false) -> void:
	if not free and Game.tower_level < ArcadeGames.unlock_level(id):
		Game.toast.emit("Reach tower level %d to play %s" % [ArcadeGames.unlock_level(id), String(ArcadeGames.info(id)["name"])])
		return
	if not free and not Game.use_arcade_token():
		Sfx.play("error")
		return
	game_id = id
	game = ArcadeGames.make(id)
	game.start(int(Time.get_ticks_usec() % 2147483647))
	canvas.game = game
	mode = "play"
	_clear_ui()
	var quit := _btn("Quit", func() -> void: game.over = true)
	quit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	quit.offset_left = 220
	quit.offset_right = -220
	quit.offset_top = -86
	quit.offset_bottom = -16
	ui.add_child(quit)
	Sfx.play("build")

func _finish() -> void:
	mode = "result"
	var r := Game.arcade_finish(game_id, int(game.score))
	if not challenge.is_empty():
		Game.challenge_reward(challenge)
		challenge = {}
	Sfx.play("done")
	_clear_ui()
	var lines: Array[String] = ["GAME OVER", "Score %d%s" % [int(game.score), "   NEW BEST!" if bool(r["best"]) else ""], "", "+%d gold   +%d EXP" % [int(r["gold"]), int(r["xp"])]]
	if int(r["shards"]) > 0:
		lines.append("+%d Soul Shards" % int(r["shards"]))
	if String(r["item"]) != "":
		lines.append("Found: %s" % String(Game.item_def(String(r["item"])).get("name", r["item"])))
	header.text = ""
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PixelUI.box(Color("1c1428"), Color("ffd84a"), Color("0a070e")))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = -230
	panel.offset_bottom = 230
	ui.add_child(panel)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var lbl := Label.new()
	lbl.text = "\n".join(lines)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color("f0e6ff"))
	v.add_child(lbl)
	var again := _btn("Play again (1 token)", func() -> void: _start(game_id), "", true)
	again.custom_minimum_size = Vector2(0, 70)
	v.add_child(again)
	var lobby := _btn("Arcade", _show_lobby)
	lobby.custom_minimum_size = Vector2(0, 64)
	v.add_child(lobby)
	game.over = true
