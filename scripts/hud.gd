extends CanvasLayer
## Dark Tower HUD — compact pixel-art interface.
## Top: level, currencies, utilities, three NPC quest cards.
## Bottom: 10 icon buttons. Centre: modal panels for every system.

const RoomPreview := preload("res://scripts/room_preview.gd")
const DungeonView := preload("res://scripts/dungeon_view.gd")
const WorldOverlay := preload("res://scripts/world_overlay.gd")
const PixelFrame := preload("res://scripts/pixel_frame.gd")
const FarmPlot := preload("res://scripts/farm_plot.gd")
const LevelUpView := preload("res://scripts/levelup_view.gd")
const ArcadeView := preload("res://scripts/arcade_view.gd")

const C_TEXT := Color("f0e6ff")
const C_DIM := Color("a898b8")
const C_GOLD := Color("ffd84a")
const C_RED := Color("ff5060")
const C_GREEN := Color("7ae08a")
const C_SHARD := Color("7affd0")
const C_MANA := Color("6ab0ff")
const C_BLOOD := Color("ff6070")

const CAT_NAMES := {
	"dwelling": "Dwellings", "commerce": "Shops", "leisure": "Leisure",
	"utility": "Crypt Utilities", "landmark": "Landmarks",
}

@export var tower_path: NodePath
var tower: Node2D
var root: Control
var overlay: Control
var dungeon: Control = null
var top: PanelContainer
var bottom: PanelContainer
var safe := Vector2.ZERO
var nav_badges: Dictionary = {}
var nav_buttons: Dictionary = {}
var arcade: Control = null
var xp_text: Label

var lbl_level: Label
var xp_bar: ProgressBar
var lbl_gold: Label
var lbl_shards: Label
var lbl_torch: Label
var lbl_mana: Label
var lbl_blood: Label
var lbl_res: Label
var lbl_income: Label
var lbl_workers: Label
var quest_cards: Array = []
var btn_emergency: Button
var btn_floor: Button
var btn_dig: Button
var toast_lbl: Label
var modal_dim: ColorRect
var modal: PanelContainer
var modal_icon: TextureRect
var modal_title: Label
var modal_body: VBoxContainer
var modal_scroll: ScrollContainer

var _modal_kind: String = ""
var _modal_arg: Variant = null
var _toast_time: float = 0.0
var _refresh_acc: float = 0.0
var _toast_queue: Array[String] = []
var _build_filter: String = "all"
var _bag_filter: String = "all"
var _rooms_filter: String = "all"
var _cauldron: Array = ["", ""]
var _cauldron_pick: int = -1
var _last_craft: Dictionary = {}
var _queue_popups: Array = []
var _levelup: Control = null
var _finger_down: bool = false
var _last_touch_ms: int = 0

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_finger_down = (ev as InputEventScreenTouch).pressed
		_last_touch_ms = Time.get_ticks_msec()
	elif ev is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
	elif ev is InputEventMouseButton:
		_finger_down = (ev as InputEventMouseButton).pressed
		_last_touch_ms = Time.get_ticks_msec()

func _ready() -> void:
	tower = get_node(tower_path)
	_build_ui()
	Game.changed.connect(_refresh)
	Game.toast.connect(_on_toast)
	Game.emergency_started.connect(func(_k: String) -> void: Sfx.play("alarm"))
	Game.job_finished.connect(func(_k: String, _l: int) -> void: Sfx.play("done"))
	Game.level_up.connect(_on_level_up)
	Game.quest_completed.connect(_on_quest_completed)
	Game.item_gained.connect(func(id: String, n: int) -> void: _on_toast("+%d %s" % [n, String(Game.item_def(id).get("name", id))]))
	tower.slot_tapped.connect(_on_slot_tapped)
	tower.lift_tapped.connect(func() -> void: _open("lift"))
	tower.agent_tapped.connect(func(id: int) -> void:
		Sfx.play("click")
		_open("offer", id))
	tower.sky_tapped.connect(_confirm_floor)
	tower.crypt_dig_tapped.connect(_confirm_dig)
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_refresh()
	if Game.layout_note != "":
		_on_toast(Game.layout_note)
		Game.layout_note = ""
	if not Game.offline_report.is_empty():
		_open("offline")

func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		toast_lbl.modulate.a = clampf(_toast_time / 0.4, 0.0, 1.0)
		if _toast_time <= 0.0:
			_next_toast()
	_refresh_acc += delta
	if _refresh_acc >= 1.0:
		_refresh_acc = 0.0
		# Never rebuild a list under the player's finger: that broke scrolling.
		var idle := not _finger_down and Time.get_ticks_msec() - _last_touch_ms > 2500
		if idle and modal.visible and _modal_kind in ["room", "workers", "report", "quests", "lift", "farm", "market"]:
			_render_modal()
	if not modal.visible and dungeon == null and arcade == null and _levelup == null and not _queue_popups.is_empty():
		var p: Array = _queue_popups.pop_front()
		if String(p[0]) == "levelup":
			_show_levelup(p[1])
		else:
			_open(String(p[0]), p[1])

# ------------------------------------------------------------------ style
func _badge_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("e0304a")
	sb.border_color = Color("0c0810")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	return sb

## Little red counters on the bottom bar: what needs your attention.
func _update_badges() -> void:
	var alerts := 0
	for k in Game.rooms:
		var r: Dictionary = Game.rooms[k]
		if not Game.is_finished(r):
			continue
		if float(r["cond"]) < 40.0 or String(r["em"]) != "":
			alerts += 1
		elif Game.is_dwelling(r):
			var l := Game.lease_of(r)
			var apps = r.get("apps", [])
			if (not l.is_empty() and int(l["late"]) > 0) or (l.is_empty() and apps is Array and not (apps as Array).is_empty()):
				alerts += 1
	var ready := 0
	for pl in Game.plots:
		if String(pl["seed"]) != "" and float(pl["left"]) <= 0.0:
			ready += 1
	var counts := {"rooms": alerts, "farm": ready, "arcade": Game.arcade_tokens,
		"hunt": Game.torches if Game.torches >= Game.max_torches() else 0}
	var pulse := 0.85 + 0.15 * sin(float(Time.get_ticks_msec()) * 0.006)
	for key in nav_badges:
		var b: Label = nav_badges[key]
		var n := int(counts.get(key, 0))
		b.visible = n > 0
		b.text = str(n) if n < 100 else "99+"
		(nav_buttons[key] as Button).modulate = Color(pulse, pulse, pulse) if n > 0 and key in ["rooms", "farm"] else Color.WHITE

## Keep the bars clear of the camera hole and the gesture bar.
func _apply_safe_area() -> void:
	safe = PixelUI.safe_insets(self)
	top.offset_top = 6 + safe.x
	bottom.offset_bottom = -6 - safe.y
	bottom.offset_top = -100 - safe.y
	btn_emergency.offset_top = 228 + safe.x
	btn_emergency.offset_bottom = 272 + safe.x
	toast_lbl.offset_top = -160 - safe.y
	toast_lbl.offset_bottom = -105 - safe.y

func _box(fill: String, light: String, dark: String, margin: int = 8) -> StyleBoxTexture:
	return PixelUI.box(Color(fill), Color(light), Color(dark), Color("0c0810"), margin)

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = load("res://fonts/Nunito-ExtraBold.woff2")
	th.default_font_size = 18
	th.set_color("font_color", "Label", C_TEXT)
	th.set_color("font_outline_color", "Label", Color("0c0810"))
	th.set_constant("outline_size", "Label", 4)
	th.set_stylebox("normal", "Button", _box("3a2a64", "8a6ad8", "1c1238"))
	th.set_stylebox("hover", "Button", _box("4a3680", "a888f0", "241848"))
	th.set_stylebox("pressed", "Button", _box("241848", "241848", "4a3680"))
	th.set_stylebox("disabled", "Button", _box("1e1a2c", "2e2a40", "12101c"))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", C_TEXT)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", C_GOLD)
	th.set_color("font_disabled_color", "Button", Color("6a6070"))
	th.set_color("font_outline_color", "Button", Color("0c0810"))
	th.set_constant("outline_size", "Button", 4)
	th.set_constant("icon_max_width", "Button", 30)
	th.set_stylebox("panel", "PanelContainer", _box("1c1636", "4a3a7a", "0c0a1a", 12))
	th.set_stylebox("background", "ProgressBar", _box("0e0a12", "0e0a12", "1e1624", 0))
	th.set_stylebox("fill", "ProgressBar", _box("9a5aff", "e0b8ff", "5a2aa0", 0))
	th.set_stylebox("panel", "TooltipPanel", _box("1a1220", "3a2a48", "0e0a12"))
	var vs := StyleBoxFlat.new()
	vs.bg_color = Color("8a6ad8")
	th.set_stylebox("grabber", "VScrollBar", vs)
	th.set_stylebox("grabber_highlight", "VScrollBar", vs)
	var vsb := StyleBoxFlat.new()
	vsb.bg_color = Color("120c16")
	vsb.content_margin_left = 6
	th.set_stylebox("scroll", "VScrollBar", vsb)
	return th

func _green(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", _box("3a8a3a", "7ad06a", "1e4a1e"))
	b.add_theme_stylebox_override("hover", _box("4a9a4a", "8ae07a", "2a5a2a"))
	b.add_theme_stylebox_override("pressed", _box("1e4a1e", "1e4a1e", "3a8a3a"))
	return b

func _label(text: String, size: int = 18, col: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _wrap(text: String, size: int = 16, col: Color = C_DIM) -> Label:
	var l := _label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _button(text: String, cb: Callable, size: int = 18, icon_name: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	if icon_name != "":
		PixelUI.center_content(b, text, PixelUI.icon_texture(icon_name, 3), size)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return b

func _icon_rect(name: String, px: int = 2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = PixelUI.icon_texture(name, px)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.custom_minimum_size = Vector2(10 * px, 10 * px)
	return tr

func _stat_chip(icon_name: String, col: Color, size: int, px: int = 2) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(_icon_rect(icon_name, px))
	var l := _label("", size, col)
	h.add_child(l)
	l.set_meta("chip", h)
	return l

func _preview(id: String, size: Vector2) -> Control:
	var p: Control = RoomPreview.new()
	p.set("room_id", id)
	var frame: SubViewportContainer = PixelFrame.new()
	frame.setup(p, size)
	return frame

# ------------------------------------------------------------------ layout
func _build_ui() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.theme = _make_theme()
	add_child(root)
	overlay = WorldOverlay.new()
	overlay.tower = tower
	root.add_child(overlay)

	# --- top bar
	top = PanelContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 6
	top.offset_right = -6
	top.offset_top = 6
	top.add_theme_stylebox_override("panel", PixelUI.frame(Color("120e26"), Color("8a5ad8"), Color("7affd0"), 12))
	root.add_child(top)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 3)
	top.add_child(tv)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	tv.add_child(row1)
	var lvl_box := VBoxContainer.new()
	lvl_box.add_theme_constant_override("separation", 0)
	var lvl_row := HBoxContainer.new()
	lvl_row.add_theme_constant_override("separation", 2)
	lvl_row.add_child(_icon_rect("star", 3))
	lbl_level = _label("", 24, C_GOLD)
	lvl_row.add_child(lbl_level)
	lvl_box.add_child(lvl_row)
	row1.add_child(lvl_box)
	lbl_gold = _stat_chip("coin", C_GOLD, 24, 3)
	lbl_shards = _stat_chip("shard", C_SHARD, 22, 3)
	lbl_torch = _stat_chip("torch", Color("ffb060"), 22, 3)
	for l in [lbl_gold, lbl_shards, lbl_torch]:
		row1.add_child((l as Label).get_meta("chip"))
	# --- EXP bar: full width, with the numbers written on it
	var xp_holder := Control.new()
	xp_holder.custom_minimum_size = Vector2(0, 26)
	xp_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(xp_holder)
	xp_bar = ProgressBar.new()
	xp_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var xbg := StyleBoxFlat.new()
	xbg.bg_color = Color("0a070e")
	xbg.border_color = Color("5a4a7a")
	xbg.set_border_width_all(2)
	xp_bar.add_theme_stylebox_override("background", xbg)
	var xfill := StyleBoxFlat.new()
	xfill.bg_color = Color("9a5aff")
	xfill.border_color = Color("d0a0ff")
	xfill.border_width_top = 4
	xfill.set_content_margin_all(0)
	xp_bar.add_theme_stylebox_override("fill", xfill)
	xp_holder.add_child(xp_bar)
	xp_text = Label.new()
	xp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp_text.add_theme_font_size_override("font_size", 15)
	xp_text.add_theme_color_override("font_color", Color("fff4ff"))
	xp_text.add_theme_color_override("font_outline_color", Color("0a060e"))
	xp_text.add_theme_constant_override("outline_size", 5)
	xp_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_holder.add_child(xp_text)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	tv.add_child(row2)
	lbl_mana = _stat_chip("mana", C_MANA, 17)
	lbl_blood = _stat_chip("blood", C_BLOOD, 17)
	lbl_res = _stat_chip("person", C_TEXT, 17)
	lbl_income = _stat_chip("coin", C_GREEN, 17)
	lbl_workers = _stat_chip("gargoyle", C_DIM, 17)
	for l in [lbl_mana, lbl_blood, lbl_res, lbl_income, lbl_workers]:
		row2.add_child((l as Label).get_meta("chip"))
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 6)
	tv.add_child(qrow)
	for i in range(Game.ACTIVE_QUESTS):
		var card := _quest_card(i)
		qrow.add_child(card)
		quest_cards.append(card)

	# --- emergency alert
	btn_emergency = _button("", _on_emergency_pressed, 17, "skull")
	btn_emergency.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	btn_emergency.offset_top = 228
	btn_emergency.offset_left = 30
	btn_emergency.offset_right = -30
	btn_emergency.offset_bottom = 272
	btn_emergency.add_theme_stylebox_override("normal", _box("6a0a14", "c02838", "3a040a"))
	btn_emergency.add_theme_stylebox_override("hover", _box("8a1020", "e04050", "4a060e"))
	btn_emergency.visible = false
	root.add_child(btn_emergency)

	# --- bottom bar
	bottom = PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 6
	bottom.offset_right = -6
	bottom.offset_bottom = -6
	bottom.offset_top = -100
	bottom.add_theme_stylebox_override("panel", PixelUI.frame(Color("120e26"), Color("8a5ad8"), Color("d890ff"), 12))
	root.add_child(bottom)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	bottom.add_child(grid)
	# Floors and crypts are added with the floating + buttons on the tower.
	var navs := [
		_nav("Rooms", "scroll", func() -> void: _open("rooms")),
		_nav("Hunt", "sword", open_dungeon),
		_nav("Farm", "sprout", func() -> void: _open("farm")),
		_nav("Brew", "cauldron", func() -> void: _open("cauldron")),
		_nav("Bag", "bag", func() -> void: _open("bag")),
		_nav("Market", "market", func() -> void: _open("market")),
		_nav("Arcade", "arcade", open_arcade),
		_nav("Menu", "menu", func() -> void: _open("menu")),
	]
	for b in navs:
		grid.add_child(b)
	for i in range(navs.size()):
		var key: String = ["rooms", "hunt", "farm", "brew", "bag", "market", "arcade", "menu"][i]
		var badge := Label.new()
		badge.add_theme_font_size_override("font_size", 12)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_stylebox_override("normal", _badge_box())
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_left = -26
		badge.offset_right = -2
		badge.offset_top = 2
		badge.offset_bottom = 22
		badge.visible = false
		(navs[i] as Button).add_child(badge)
		nav_badges[key] = badge
		nav_buttons[key] = navs[i]

	# --- toast
	toast_lbl = _label("", 20, Color("fff0d0"))
	toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_lbl.offset_left = -330
	toast_lbl.offset_right = 330
	toast_lbl.offset_top = -160
	toast_lbl.offset_bottom = -105
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl.modulate.a = 0.0
	root.add_child(toast_lbl)

	# --- modal
	modal_dim = ColorRect.new()
	modal_dim.color = Color(0.02, 0.0, 0.04, 0.7)
	modal_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_dim.visible = false
	modal_dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_close())
	root.add_child(modal_dim)
	modal = PanelContainer.new()
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_theme_stylebox_override("panel", PixelUI.frame(Color("141030"), Color("9a6ae8"), Color("ffd84a"), 18))
	modal.visible = false
	root.add_child(modal)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	modal.add_child(mv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	mv.add_child(head)
	modal_icon = _icon_rect("skull", 3)
	head.add_child(modal_icon)
	modal_title = _label("", 24, Color("f0d8ff"))
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_title.clip_text = true
	head.add_child(modal_title)
	var x := _button("X", _close, 20)
	x.add_theme_stylebox_override("normal", _box("a02030", "e05060", "5a0a14"))
	head.add_child(x)
	modal_scroll = ScrollContainer.new()
	modal_scroll.scroll_deadzone = 10
	modal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(modal_scroll)
	modal_body = VBoxContainer.new()
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_theme_constant_override("separation", 8)
	modal_scroll.add_child(modal_body)

func _nav(text: String, icon_name: String, cb: Callable) -> Button:
	var b := _button("", cb, 12)
	PixelUI.center_content(b, text, PixelUI.icon_texture(icon_name, 3), 12, true)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 68)
	b.add_theme_constant_override("h_separation", 0)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxTexture = (root.theme.get_stylebox(st, "Button") as StyleBoxTexture).duplicate()
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		b.add_theme_stylebox_override(st, sb)
	return b

func _quest_card(i: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_stylebox_override("normal", _box("1e1a3c", "4a3e86", "0e0c1e", 6))
	b.add_theme_stylebox_override("hover", _box("2a2450", "6a5ab0", "141030", 6))
	b.add_theme_stylebox_override("pressed", _box("141030", "141030", "2a2450", 6))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 7
	v.offset_right = -7
	v.offset_top = 4
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var who := _label("", 11, C_DIM)
	who.clip_text = true
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var what := _label("", 13, C_TEXT)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	what.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	what.size_flags_vertical = Control.SIZE_EXPAND_FILL
	what.max_lines_visible = 2
	what.add_theme_constant_override("line_spacing", -3)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 5)
	bar.show_percentage = false
	for c in [who, what, bar]:
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(c)
	b.add_child(v)
	b.set_meta("who", who)
	b.set_meta("what", what)
	b.set_meta("bar", bar)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		_open("quests", i))
	return b

# ------------------------------------------------------------------ refresh
func _fmt(v: float) -> String:
	if v >= 1_000_000_000.0:
		return "%.2fB" % (v / 1_000_000_000.0)
	if v >= 1_000_000.0:
		return "%.2fM" % (v / 1_000_000.0)
	if v >= 10_000.0:
		return "%.1fK" % (v / 1000.0)
	return str(int(v))

func _fmt_rate(v: float) -> String:
	return "%.1f" % v if v < 100.0 else _fmt(v)

func _refresh() -> void:
	lbl_level.text = str(Game.tower_level)
	xp_bar.max_value = DarkContent.xp_needed(Game.tower_level)
	xp_bar.value = Game.xp
	var need := DarkContent.xp_needed(Game.tower_level)
	xp_text.text = "LV %d   EXP %s / %s   (%d%%)" % [Game.tower_level, _fmt(Game.xp), _fmt(need), int(floorf(100.0 * Game.xp / maxf(need, 1.0)))]
	lbl_gold.text = _fmt(Game.gold)
	lbl_shards.text = str(Game.shards)
	lbl_torch.text = "%d/%d" % [Game.torches, Game.max_torches()]
	lbl_mana.text = "%d/%d" % [int(Game.mana_supply), int(Game.mana_demand)]
	lbl_mana.add_theme_color_override("font_color", C_MANA if Game.mana_supply >= Game.mana_demand else C_RED)
	lbl_blood.text = "%d/%d" % [int(Game.blood_supply), int(Game.blood_demand)]
	lbl_blood.add_theme_color_override("font_color", C_BLOOD if Game.blood_supply >= Game.blood_demand else C_RED)
	lbl_res.text = str(Game.residents)
	lbl_income.text = "+%s/s" % _fmt_rate((Game.income_rate + Game.rent_rate))
	var busy := mini(Game.jobs.size(), Game.total_workers())
	lbl_workers.text = "%d/%d" % [Game.total_workers() - busy, Game.total_workers()]
	for i in range(quest_cards.size()):
		var card: Button = quest_cards[i]
		if i >= Game.quests.size():
			card.visible = false
			continue
		card.visible = true
		var q: Dictionary = Game.quests[i]
		var n := QuestGen.npc(String(q["npc"]))
		var who: Label = card.get_meta("who")
		who.text = String(n["name"])
		who.add_theme_color_override("font_color", Color(String(n["color"])))
		(card.get_meta("what") as Label).text = String(q["text"])
		var bar: ProgressBar = card.get_meta("bar")
		bar.max_value = float(q["target"])
		bar.value = clampf(Game.quest_progress(q), 0.0, float(q["target"]))
	_update_badges()
	var ems := Game.active_emergencies()
	btn_emergency.visible = ems.size() > 0 and dungeon == null and arcade == null
	if ems.size() > 0:
		var r: Dictionary = Game.rooms[ems[0]]
		PixelUI.set_button_text(btn_emergency, "%s on %s  %ds  (fix: %d gold)" % [String(Game.EMERGENCIES[String(r["em"])]), Game.floor_label(int(r["level"])), int(ceil(float(r["em_left"]))), Game.respond_cost(r)])

func _on_toast(msg: String) -> void:
	_toast_queue.append(msg)
	if _toast_queue.size() > 4:
		_toast_queue.pop_front()
	if msg.begins_with("Not enough"):
		Sfx.play("error")
	if _toast_time <= 0.0:
		_next_toast()

func _next_toast() -> void:
	if _toast_queue.is_empty():
		toast_lbl.modulate.a = 0.0
		return
	toast_lbl.text = _toast_queue.pop_front()
	_toast_time = 2.2
	toast_lbl.modulate.a = 1.0

func _on_level_up(level: int, unlocked: Array) -> void:
	Sfx.play("done")
	_queue_popups.append(["levelup", {"level": level, "unlocked": unlocked}])

func _show_levelup(info: Dictionary) -> void:
	var lv := int(info["level"])
	var v: Control = LevelUpView.new()
	v.level = lv
	v.unlocked = info["unlocked"]
	v.gold_reward = 400.0 * float(lv)
	v.shard_reward = 1 + (2 if lv % 5 == 0 else 0)
	root.add_child(v)
	_levelup = v
	Sfx.play("done")
	v.collected.connect(func() -> void:
		v.queue_free()
		_levelup = null
		_refresh())

func _on_quest_completed(q: Dictionary) -> void:
	Sfx.play("coin")
	_queue_popups.append(["quest_done", q])

# ------------------------------------------------------------------ actions
func open_arcade(game_id: String = "", challenge: Dictionary = {}) -> void:
	if arcade != null or dungeon != null:
		return
	_close()
	arcade = ArcadeView.new()
	arcade.direct_game = game_id
	arcade.challenge = challenge
	root.add_child(arcade)
	arcade.closed.connect(func() -> void:
		arcade.queue_free()
		arcade = null
		_refresh())

func open_dungeon() -> void:
	if dungeon != null or arcade != null:
		return
	_close()
	dungeon = DungeonView.new()
	root.add_child(dungeon)
	dungeon.closed.connect(func() -> void:
		dungeon.queue_free()
		dungeon = null
		_refresh())

func _confirm_floor() -> void:
	if Game.build_floor():
		Sfx.play("build")
		tower.focus_level(Game.top + 1)
	_refresh()

func _confirm_dig() -> void:
	if Game.dig_crypt():
		Sfx.play("build")
		tower.focus_level(Game.bottom - 1)
	_refresh()

func _on_emergency_pressed() -> void:
	var ems := Game.active_emergencies()
	if ems.is_empty():
		return
	var r: Dictionary = Game.rooms[ems[0]]
	tower.focus_level(int(r["level"]))
	_open("room", ems[0])

func _on_slot_tapped(level: int, slot: int) -> void:
	var k := Game.occupant(level, slot)
	if k == "":
		_open("build", Vector2i(level, slot))
	else:
		_open("room", k)

const MODAL_ICONS := {
	"build": "hammer", "room": "scroll", "lift": "lift", "workers": "gargoyle", "quests": "scroll",
	"report": "star", "offline": "coin", "reset": "skull", "bag": "bag", "item": "bag",
	"cauldron": "cauldron", "pick": "bag", "farm": "sprout", "seed": "seed", "market": "market",
	"collection": "book", "menu": "menu", "levelup": "star", "quest_done": "scroll", "crafted": "cauldron",
	"rooms": "scroll",
}
const COMPACT := ["offline", "reset", "lift", "levelup", "quest_done", "crafted", "menu", "item"]

func _open(kind: String, arg: Variant = null) -> void:
	_modal_kind = kind
	_modal_arg = arg
	modal.visible = true
	modal_dim.visible = true
	var compact := kind in COMPACT
	modal.offset_left = 18
	modal.offset_right = -18
	modal.offset_top = (300 if compact else 172) + safe.x
	modal.offset_bottom = (-300 if compact else -108) - safe.y
	modal_icon.texture = PixelUI.icon_texture(String(MODAL_ICONS.get(kind, "skull")), 3)
	_render_modal()
	modal_scroll.scroll_vertical = 0
	if compact:
		_fit_compact.call_deferred()

## Shrinks short dialogs to their content and centres them.
func _fit_compact() -> void:
	var h := root.size.y
	var body := modal_body.get_combined_minimum_size().y
	var total := body + 96.0
	var mt := clampf((h - total) * 0.5, 196.0 + safe.x, h * 0.5)
	modal.offset_top = mt
	modal.offset_bottom = -maxf(160.0 + safe.y, h - mt - total)

func _close() -> void:
	modal.visible = false
	modal_dim.visible = false
	_modal_kind = ""
	tower.clear_selection()

func _clear_body() -> void:
	for c in modal_body.get_children():
		modal_body.remove_child(c)
		c.queue_free()

func _render_modal() -> void:
	var keep_scroll := modal_scroll.scroll_vertical
	_clear_body()
	match _modal_kind:
		"build": _render_build(_modal_arg)
		"room": _render_room(String(_modal_arg))
		"rooms": _render_rooms()
		"lift": _render_lift()
		"workers": _render_workers()
		"quests": _render_quests()
		"report": _render_report()
		"offline": _render_offline()
		"reset": _render_reset()
		"menu": _render_menu()
		"bag": _render_bag()
		"item": _render_item(String(_modal_arg))
		"cauldron": _render_cauldron()
		"pick": _render_pick()
		"crafted": _render_crafted()
		"farm": _render_farm()
		"seed": _render_seed_pick(int(_modal_arg))
		"market": _render_market()
		"collection": _render_collection()
		"levelup": _render_levelup(_modal_arg)
		"quest_done": _render_quest_done(_modal_arg)
		"offer": _render_offer(int(_modal_arg))
	PixelUI.touch_scroll(modal_body)
	modal_scroll.set_deferred("scroll_vertical", keep_scroll)

func _row(children: Array, sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	for c in children:
		h.add_child(c)
	return h

func _card(accent: Color) -> Array:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box("150e1a", accent.darkened(0.35).to_html(false), "0a070c", 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	box.add_child(h)
	return [box, h]

func _vcard(accent: Color) -> Array:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _box("150e1a", accent.darkened(0.35).to_html(false), "0a070c", 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	box.add_child(v)
	return [box, v]

func _tabs(options: Array, current: String, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	for o in options:
		var key := String(o[0])
		var b := _button(String(o[1]), func() -> void: cb.call(key), 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if key == current:
			b.add_theme_stylebox_override("normal", _box("6a3a8a", "a070c0", "3a1a50"))
		h.add_child(b)
	return h

# ------------------------------------------------------------------ build
func _render_build(cell: Vector2i) -> void:
	var level := cell.x
	var slot := cell.y
	var free := 0
	for s in range(slot, Game.SLOTS):
		if Game.occupant(level, s) != "":
			break
		free += 1
	modal_title.text = "Build on %s (%d free unit%s)" % [Game.floor_label(level), free, "s" if free > 1 else ""]
	var tabs := [["all", "All"], ["dwelling", "Home"], ["commerce", "Shop"], ["leisure", "Fun"], ["landmark", "Mark"]]
	if level < 0:
		tabs = [["all", "All"], ["utility", "Supply"], ["dwelling", "Home"], ["commerce", "Shop"], ["landmark", "Mark"]]
	modal_body.add_child(_tabs(tabs, _build_filter, func(k: String) -> void:
		_build_filter = k
		_render_modal()))
	var ids: Array = []
	for id in Game.room_order:
		var d := Game.room_def(id)
		var zone := String(d.get("zone", "above"))
		if (zone == "above" and level < 0) or (zone == "below" and level > 0):
			continue
		if _build_filter != "all" and String(d["cat"]) != _build_filter:
			continue
		ids.append(id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var da := Game.room_def(a)
		var db := Game.room_def(b)
		if int(da.get("unlock", 1)) != int(db.get("unlock", 1)):
			return int(da.get("unlock", 1)) < int(db.get("unlock", 1))
		return float(da["cost"]) < float(db["cost"]))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var shown := 0
	var locked_shown := 0
	var too_wide := 0
	for id in ids:
		if Game.is_unlocked(id):
			if Game.room_width(id) > free:
				too_wide += 1
				continue
			grid.add_child(_build_entry(id, level, slot))
			shown += 1
		elif locked_shown < 4:
			grid.add_child(_build_entry(id, level, slot))
			locked_shown += 1
	modal_body.add_child(grid)
	if too_wide > 0:
		modal_body.add_child(_wrap("%d bigger buildings need more free units here." % too_wide, 14))
	modal_body.add_child(_wrap("Reach higher Tower Levels to unlock more buildings. Brew Blueprints at the Cauldron for one-of-a-kind ones.", 14))

func _build_entry(id: String, level: int, slot: int) -> Control:
	var d := Game.room_def(id)
	var unlocked := Game.is_unlocked(id)
	var err := Game.can_place(id, level, slot)
	var accent := Color(String(d.get("accent", "#888")))
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _box("1e1628", (accent if unlocked else Color("444")).darkened(0.35).to_html(false), "0a070c", 6))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	box.add_child(v)
	var prev := _preview(id, Vector2(0, 96))
	if not unlocked:
		prev.modulate = Color(0.3, 0.3, 0.35)
	v.add_child(prev)
	var w := Game.room_width(id)
	var top_row := _row([_label("%ds" % int(d.get("time", 0)), 13, C_DIM), _label("[%s]" % "#".repeat(w), 13, C_GOLD)], 6)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(top_row)
	var title := String(d["name"])
	if bool(d.get("blueprint", false)):
		title = "* " + title
	var tl := _label(title, 16, accent.lightened(0.35) if unlocked else C_DIM)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	if unlocked:
		var st := _wrap(_stats_line(d), 13, C_GREEN)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st)
		var btn := _green(_button(_fmt(float(d["cost"])), func() -> void:
			if Game.place_room(id, level, slot):
				Sfx.play("build")
				_close(), 17, "coin"))
		btn.disabled = err != ""
		v.add_child(btn)
	else:
		var lk := _label("Tower Lv %d" % int(d.get("unlock", 1)), 15, C_GOLD)
		lk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lk)
	box.tooltip_text = String(d["desc"])
	return box

func _stats_line(d: Dictionary) -> String:
	var parts: Array[String] = []
	var cat := String(d["cat"])
	if cat == "dwelling":
		parts.append("%d tenants" % int(d.get("residents", 0)))
		parts.append("%s rent" % _fmt_rate(float(d.get("rent", 0))))
	if float(d.get("income", 0)) > 0.0:
		parts.append("+%s/s" % _fmt_rate(float(d["income"])))
	if float(d.get("happy", 0)) > 0.0:
		parts.append("+%d joy" % int(d["happy"]))
	if float(d.get("mana_prod", 0)) > 0.0:
		parts.append("+%d mana" % int(d["mana_prod"]))
	if float(d.get("blood_prod", 0)) > 0.0:
		parts.append("+%d blood" % int(d["blood_prod"]))
	if float(d.get("workers", 0)) > 0.0:
		parts.append("+1 worker")
	if float(d.get("mana", 0)) > 0.0:
		parts.append("-%d mana" % int(d["mana"]))
	if float(d.get("blood", 0)) > 0.0:
		parts.append("-%d blood" % int(d["blood"]))
	return " ".join(parts)

# ------------------------------------------------------------------ rooms list
func _render_rooms() -> void:
	modal_title.text = "My Rooms"
	var keys: Array = Game.rooms.keys()
	var alerts := 0
	for k in keys:
		var r: Dictionary = Game.rooms[k]
		if String(r["em"]) != "" or float(r["cond"]) < 40.0:
			alerts += 1
	var summary := _row([
		_row([_icon_rect("scroll"), _label("%d rooms" % keys.size(), 16)], 4),
		_row([_icon_rect("coin"), _label("+%s/min" % _fmt((Game.income_rate + Game.rent_rate) * 60.0), 16, C_GREEN)], 4),
		_row([_icon_rect("skull"), _label("%d need help" % alerts, 16, C_RED if alerts > 0 else C_DIM)], 4),
	], 18)
	modal_body.add_child(summary)
	modal_body.add_child(_tabs([["all", "All"], ["alerts", "Alerts"], ["dwelling", "Home"], ["commerce", "Shop"], ["leisure", "Fun"], ["utility", "Supply"]], _rooms_filter, func(k: String) -> void:
		_rooms_filter = k
		_render_modal()))
	var upgradable: Array = []
	var total := 0.0
	for k in keys:
		var r: Dictionary = Game.rooms[k]
		if Game.is_finished(r) and int(r["lvl"]) < Game.max_room_lvl():
			upgradable.append(k)
			total += float(Game.upgrade_cost(r))
	var all_btn := _button("UPGRADE ALL (%d)  %s" % [upgradable.size(), _fmt(total)], func() -> void:
		var n := 0
		upgradable.sort_custom(func(a: String, b: String) -> bool: return Game.upgrade_cost(Game.rooms[a]) < Game.upgrade_cost(Game.rooms[b]))
		for k2 in upgradable:
			if Game.rooms.has(k2) and Game.gold >= float(Game.upgrade_cost(Game.rooms[k2])) and Game.upgrade_room(String(k2)):
				n += 1
		if n > 0:
			Sfx.play("build")
			Game.toast.emit("%d upgrades started" % n)
		_render_modal(), 17, "coin")
	all_btn.add_theme_stylebox_override("normal", _box("2a5ab0", "6a9ae0", "14305a"))
	all_btn.disabled = upgradable.is_empty()
	var cl_cost := Game.cleanse_all_cost()
	var cl_btn := _button("CLEANSE ALL  %s" % _fmt(float(cl_cost)), func() -> void:
		if Game.cleanse_all() > 0:
			Sfx.play("coin")
		_render_modal(), 17, "star")
	cl_btn.add_theme_stylebox_override("normal", _box("2a8a6a", "6ad0a8", "144a38"))
	cl_btn.disabled = cl_cost <= 0
	for b in [all_btn, cl_btn]:
		(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_child(_row([all_btn, cl_btn], 6))
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ra: Dictionary = Game.rooms[a]
		var rb: Dictionary = Game.rooms[b]
		return int(ra["level"]) > int(rb["level"]) if int(ra["level"]) != int(rb["level"]) else int(ra["slot"]) < int(rb["slot"]))
	for k in keys:
		var r: Dictionary = Game.rooms[k]
		var d := Game.room_def(String(r["id"]))
		var cat := String(d["cat"])
		if _rooms_filter == "alerts" and not (String(r["em"]) != "" or float(r["cond"]) < 40.0):
			continue
		if _rooms_filter not in ["all", "alerts"] and cat != _rooms_filter:
			continue
		var c := _card(Color(String(d["accent"])))
		var h: HBoxContainer = c[1]
		var key := String(k)
		h.add_child(_preview(String(r["id"]), Vector2(96, 66)))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(_label("%s  Lv %d   %s" % [String(d["name"]), int(r["lvl"]), Game.floor_label(int(r["level"]))], 15, Color(String(d["accent"])).lightened(0.35)))
		var inc := float(Game.room_income.get(key, 0.0)) * 60.0
		var status := "+%s/min" % _fmt(inc)
		if not Game.is_finished(r):
			status = "Under construction"
		elif String(r["em"]) != "":
			status = "EMERGENCY!"
		elif float(r["cond"]) < 40.0:
			status = "Cursed (%d%%)" % int(float(r["cond"]))
		v.add_child(_label(status, 14, C_RED if status.begins_with("EM") or status.begins_with("Cursed") else C_GREEN))
		h.add_child(v)
		var b: Button
		if Game.is_finished(r) and int(r["lvl"]) < 3:
			b = _button(_fmt(float(Game.upgrade_cost(r))), func() -> void:
				if Game.upgrade_room(key):
					Sfx.play("build")
				_render_modal(), 15, "coin")
			b.disabled = Game.gold < float(Game.upgrade_cost(r))
		else:
			b = _button("View", func() -> void: _open("room", key), 15)
		b.custom_minimum_size = Vector2(130, 50)
		h.add_child(b)
		modal_body.add_child(c[0])

# ------------------------------------------------------------------ room
func _render_room(key: String) -> void:
	if not Game.rooms.has(key):
		_close()
		return
	var r: Dictionary = Game.rooms[key]
	var d := Game.room_def(String(r["id"]))
	modal_title.text = "%s (Lv %d)" % [String(d["name"]), int(r["lvl"])]
	modal_body.add_child(_preview(String(r["id"]), Vector2(0, 150)))
	modal_body.add_child(_wrap(String(d["desc"]), 15))
	modal_body.add_child(_label("%s  /  %s  /  %d unit%s" % [Game.floor_label(int(r["level"])), String(CAT_NAMES[String(d["cat"])]), Game.room_width(String(r["id"])), "s" if Game.room_width(String(r["id"])) > 1 else ""], 15))
	if not Game.is_finished(r):
		modal_body.add_child(_label("Gargoyles at work...", 18, Color("c090ff")))
		for i in range(Game.jobs.size()):
			var j: Dictionary = Game.jobs[i]
			if int(j["level"]) == int(r["level"]) and int(j["slot"]) == int(r["slot"]):
				var idx := i
				modal_body.add_child(_label("Time left: %ds" % int(ceil(float(j["left"]))), 16))
				modal_body.add_child(_button("Rush (%d Soul Shards)" % Game.rush_cost(j), func() -> void:
					Game.rush_job(idx)
					_render_modal(), 16, "shard"))
	else:
		if String(r["em"]) != "":
			var eb := _button("Fix %s (%d gold) %ds" % [String(Game.EMERGENCIES[String(r["em"])]), Game.respond_cost(r), int(ceil(float(r["em_left"])))], func() -> void:
				if Game.respond_emergency(key):
					Sfx.play("coin")
				_render_modal(), 17, "skull")
			eb.add_theme_stylebox_override("normal", _box("6a0a14", "c02838", "3a040a"))
			modal_body.add_child(eb)
		var inc := float(Game.room_income.get(key, 0.0))
		modal_body.add_child(_row([_icon_rect("coin"), _label("+%s gold/s" % _fmt_rate(inc), 18, C_GREEN)], 6))
		var cond := float(r["cond"])
		modal_body.add_child(_label("Condition %d%%%s" % [int(cond), "  CURSED: half income" if cond < 40.0 else ""], 16, C_RED if cond < 40.0 else C_TEXT))
		if String(d["cat"]) == "dwelling":
			modal_body.add_child(_label("Tenant happiness %d%%" % int(float(r["happy"])), 16, C_GREEN if float(r["happy"]) >= 50.0 else C_RED))
			_render_lease(key, r)
		var syn := Game.synergy_count(r)
		var likes: Array = d.get("likes", [])
		if likes.size() > 0:
			var names: Array[String] = []
			for l in likes:
				names.append(String(Game.room_def(String(l)).get("name", l)))
			modal_body.add_child(_wrap("Neighbour bonus: %d (+%d%%). Likes: %s" % [syn, syn * 25, ", ".join(names)], 14, Color("d8c0ff")))
		var yields: Array = d.get("yields", [])
		if yields.size() > 0:
			var ynames: Array[String] = []
			for y in yields:
				ynames.append(String(Game.item_def(String(y)).get("name", y)))
			modal_body.add_child(_wrap("Produces: " + ", ".join(ynames), 14, C_SHARD))
		var rep := _button("Cleanse\n%s" % _fmt(float(Game.repair_cost(r))), func() -> void:
			if Game.repair_room(key):
				Sfx.play("coin")
			_render_modal(), 15)
		rep.disabled = cond >= 99.5
		var capped := int(r["lvl"]) >= Game.max_room_lvl()
		var upg := _green(_button("Upgrade\n%s" % (("Lv %d" % Game._next_step(Game.tower_level, 4)) if capped else _fmt(float(Game.upgrade_cost(r)))), func() -> void:
			if Game.upgrade_room(key):
				Sfx.play("build")
			_render_modal(), 15))
		upg.disabled = capped
		for b in [rep, upg]:
			(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		modal_body.add_child(_row([rep, upg]))
	var dem := _button("Demolish (40% refund)", func() -> void:
		Game.demolish_room(key)
		_close(), 14)
	dem.add_theme_color_override("font_color", Color("ff9090"))
	modal_body.add_child(dem)

func _folk_icon(race: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(56, 64)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("1a1430"))
		Races.draw(c, race, Vector2(28, 58), 1.8, float(Time.get_ticks_msec()) * 0.001, 1.0, false, 3.0))
	return c

func _trust_text(trust: float) -> Array:
	if trust >= 0.85:
		return ["Reliable", C_GREEN]
	if trust >= 0.65:
		return ["Average", C_GOLD]
	return ["Risky", C_RED]

func _render_lease(key: String, r: Dictionary) -> void:
	var l := Game.lease_of(r)
	var sched := int(l.get("sched", r.get("sched", 0)))
	var sch: Dictionary = Game.RENT_SCHEDULES[clampi(sched, 0, 2)]
	if not l.is_empty():
		var c := _vcard(C_GOLD if int(l["late"]) == 0 else C_RED)
		var v: VBoxContainer = c[1]
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tt := _trust_text(float(l["trust"]))
		info.add_child(_label("%s the %s" % [String(l["name"]), String(Races.info(String(l["race"]))["name"])], 17, C_GOLD))
		info.add_child(_label("Rent %s gold, %s" % [_fmt(float(Game.rent_amount(r))), String(sch["name"]).to_lower()], 15, C_TEXT))
		info.add_child(_label("Trust: %s   Bills paid: %d" % [String(tt[0]), int(l["paid"])], 14, tt[1]))
		var due := maxf(0.0, float(l["due"]))
		info.add_child(_label("Next bill in %d:%02d" % [int(due) / 60, int(due) % 60], 14, C_DIM))
		if int(l["late"]) > 0:
			info.add_child(_label("UNPAID x%d: owes %s gold" % [int(l["late"]), _fmt(float(l["owed"]))], 15, C_RED))
		v.add_child(_row([_folk_icon(String(l["race"])), info], 10))
		v.add_child(_label("Billing schedule", 14, C_DIM))
		var opts: Array = []
		for i in range(Game.RENT_SCHEDULES.size()):
			opts.append([str(i), String(Game.RENT_SCHEDULES[i]["name"])])
		v.add_child(_tabs(opts, str(sched), func(val: String) -> void:
			Game.set_rent_schedule(key, int(val))
			_render_modal()))
		v.add_child(_wrap("Longer schedules pay a bonus but tenants miss bills more often.", 13, C_DIM))
		var ev := _button("Evict tenant", func() -> void:
			if Game.evict(key):
				Sfx.play("error")
			_render_modal(), 15, "skull")
		ev.disabled = int(l["late"]) <= 0
		ev.add_theme_stylebox_override("normal", _box("6a0a14", "c02838", "3a040a"))
		v.add_child(ev)
		modal_body.add_child(c[0])
		return
	var c2 := _vcard(C_SHARD)
	var v2: VBoxContainer = c2[1]
	v2.add_child(_label("VACANT ROOM", 17, C_SHARD))
	if not bool(r.get("listed", false)):
		v2.add_child(_wrap("Open it for rent. Pick an asking price: cheap rooms fill fast, pricey rooms draw fewer but richer tenants.", 14))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		for i in range(Game.RENT_ASKS.size()):
			var idx := i
			var b := _green(_button("%s\nx%.2f" % [String(Game.RENT_ASKS[i]["name"]), float(Game.RENT_ASKS[i]["mult"])], func() -> void:
				Game.open_for_rent(key, idx)
				_render_modal(), 14))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(b)
		v2.add_child(row)
	else:
		var ask: Dictionary = Game.RENT_ASKS[clampi(int(r.get("ask", 1)), 0, 2)]
		v2.add_child(_label("Listed for rent (%s). Applicants come by over time." % String(ask["name"]), 14, C_TEXT))
		var adv := _button("Put up a notice (%s gold)" % _fmt(float(Game.advertise_cost())), func() -> void:
			Game.advertise(key)
			_render_modal(), 14, "scroll")
		var cl := _button("Stop renting", func() -> void:
			Game.close_rent(key)
			_render_modal(), 14)
		for b2 in [adv, cl]:
			(b2 as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v2.add_child(_row([adv, cl], 6))
	var apps := Game.applicants(key)
	for i in range(apps.size()):
		var a: Dictionary = apps[i]
		var idx2 := i
		var info2 := VBoxContainer.new()
		info2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tt2 := _trust_text(float(a["trust"]))
		var rent := int(round(Game.rent_base(r) * float(sch["secs"]) * float(a["offer"]) * float(sch["mult"])))
		info2.add_child(_label("%s the %s" % [String(a["name"]), String(Races.info(String(a["race"]))["name"])], 15, C_GOLD))
		info2.add_child(_label("Offers %s gold, %s" % [_fmt(float(rent)), String(sch["name"]).to_lower()], 13, C_TEXT))
		info2.add_child(_label("Trust: %s" % String(tt2[0]), 13, tt2[1]))
		var ok := _green(_button("Rent", func() -> void:
			if Game.accept_tenant(key, idx2):
				Sfx.play("done")
			_render_modal(), 14))
		var no := _button("X", func() -> void:
			Game.decline_applicant(key, idx2)
			_render_modal(), 14)
		ok.custom_minimum_size = Vector2(76, 52)
		no.custom_minimum_size = Vector2(44, 52)
		v2.add_child(_row([_folk_icon(String(a["race"])), info2, ok, no], 6))
	if apps.is_empty() and bool(r.get("listed", false)):
		v2.add_child(_label("Waiting for applicants...", 14, C_DIM))
	modal_body.add_child(c2[0])

# ------------------------------------------------------------------ menu / info
func _render_menu() -> void:
	modal_title.text = "Menu"
	var items := [
		["Tower Report", "star", func() -> void: _open("report")],
		["Collector's Book", "book", func() -> void: _open("collection")],
		["Gargoyle Workers", "gargoyle", func() -> void: _open("workers")],
		["Bone Lift", "lift", func() -> void: _open("lift")],
		["Quests", "scroll", func() -> void: _open("quests", 0)],
		["Cleanse All (%s)" % _fmt(float(Game.cleanse_all_cost())), "star", func() -> void:
			if Game.cleanse_all() > 0:
				Sfx.play("coin")
			_render_modal()],
		["Zoom In/Out", "zoom", func() -> void:
			_close()
			tower.toggle_zoom()],
		["Sound: %s" % ("OFF" if Sfx.muted else "ON"), "menu", func() -> void:
			Sfx.set_muted(not Sfx.muted)
			_render_modal()],
		["Music: %s" % ("ON" if Sfx.music_on else "OFF"), "star", func() -> void:
			Sfx.set_music(not Sfx.music_on)
			_render_modal()],
		["Save Game", "book", func() -> void:
			Game.save_game()
			Game.toast.emit("Game saved")],
		["Restart Tower", "skull", func() -> void: _open("reset")],
	]
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for it in items:
		var b := _button(String(it[0]), it[2], 16, String(it[1]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 52)
		g.add_child(b)
	modal_body.add_child(g)

func _render_lift() -> void:
	var tier: int = tower.lift_tier(Game.lift_level)
	modal_title.text = String(tower.LIFT_STYLES[tier]["name"])
	modal_body.add_child(_wrap("The lift carries tenants between floors. Floors beyond its reach make tenants unhappy (-4 each).", 15))
	modal_body.add_child(_label("Lift level %d / %d   Reach +/-%d floors" % [Game.lift_level, Game.max_lift_level(), Game.lift_reach()], 18))
	if Game.lift_level >= Game.max_lift_level() and Game.lift_level < 12:
		modal_body.add_child(_wrap("Reach tower level %d to upgrade the lift again." % Game._next_step(Game.tower_level, 5), 14, C_SHARD))
	var nt: int = tower.lift_tier(Game.lift_level + 1)
	if nt != tier:
		modal_body.add_child(_wrap("Next upgrade rebuilds it as the %s." % String(tower.LIFT_STYLES[nt]["name"]), 14, C_GOLD))
	var b := _green(_button("Upgrade Lift (%s gold)" % _fmt(float(Game.lift_cost())), func() -> void:
		if Game.upgrade_lift():
			Sfx.play("done")
		_render_modal(), 17, "lift"))
	b.disabled = Game.lift_level >= Game.max_lift_level()
	modal_body.add_child(b)

func _render_workers() -> void:
	modal_title.text = "Gargoyle Workers"
	modal_body.add_child(_label("Workers: %d  (hired %d + roosts %d)" % [Game.total_workers(), Game.workers, Game.bonus_workers], 17))
	modal_body.add_child(_wrap("Each gargoyle works on one project at a time. Others wait in line.", 14))
	var hb := _green(_button("Hire Gargoyle (%s gold)" % _fmt(float(Game.worker_cost())), func() -> void:
		if Game.hire_worker():
			Sfx.play("done")
		_render_modal(), 17, "gargoyle"))
	hb.disabled = Game.workers >= Game.max_workers()
	modal_body.add_child(_wrap("Workers %d / %d. The tower allows one more gargoyle every 3 levels (next at level %d)." % [Game.workers, Game.max_workers(), Game._next_step(Game.tower_level, 3)], 14, C_SHARD))
	modal_body.add_child(hb)
	if Game.jobs.is_empty():
		modal_body.add_child(_label("No projects. The gargoyles are napping on the roof.", 15, C_DIM))
	for i in range(Game.jobs.size()):
		var j: Dictionary = Game.jobs[i]
		var kind := String(j["kind"])
		var what := ""
		match kind:
			"floor": what = "Floor %s" % Game.floor_label(int(j["level"]))
			"crypt": what = "Dig %s" % Game.floor_label(int(j["level"]))
			_:
				var k := Game.key_of(int(j["level"]), int(j["slot"]))
				var nm := String(Game.room_def(String(Game.rooms[k]["id"]))["name"]) if Game.rooms.has(k) else "?"
				what = ("Upgrade " if kind == "upgrade" else "") + nm
		var active := i < Game.total_workers()
		var l := _wrap("%s - %s %ds" % [what, "working" if active else "waiting", int(ceil(float(j["left"])))], 15, C_TEXT if active else C_DIM)
		var idx := i
		modal_body.add_child(_row([l, _button("%d" % Game.rush_cost(j), func() -> void:
			Game.rush_job(idx)
			_render_modal(), 15, "shard")]))

func _render_quests() -> void:
	modal_title.text = "Quests"
	for i in range(Game.quests.size()):
		var q: Dictionary = Game.quests[i]
		var n := QuestGen.npc(String(q["npc"]))
		var col := Color(String(n["color"]))
		var c := _card(col)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(c[1] as HBoxContainer).add_child(v)
		v.add_child(_label("%s, %s" % [String(n["name"]), String(n["title"])], 16, col))
		v.add_child(_wrap("\"%s\"" % String(q["intro"]), 14, C_TEXT))
		v.add_child(_label(String(q["text"]), 17, C_GOLD))
		var pb := ProgressBar.new()
		pb.max_value = float(q["target"])
		pb.value = clampf(Game.quest_progress(q), 0.0, float(q["target"]))
		pb.custom_minimum_size = Vector2(0, 12)
		pb.show_percentage = false
		v.add_child(pb)
		v.add_child(_label("%s / %s   Reward: %s gold, %d XP%s" % [_fmt(Game.quest_progress(q)), _fmt(float(q["target"])), _fmt(float(q["gold"])), int(q["xp"]), (", %d shard" % int(q["shards"])) if int(q["shards"]) > 0 else ""], 13, C_DIM))
		modal_body.add_child(c[0])
	modal_body.add_child(_label("Quests completed: %d. New tenants always have new requests." % Game.quests_done, 13, C_DIM))
	modal_body.add_child(_label("SIDE QUESTS  (%d / %d)" % [Game.side_quests.size(), Game.MAX_SIDE], 17, C_GOLD))
	if Game.side_quests.is_empty():
		modal_body.add_child(_wrap("Look for folk with a gold ! above their head and tap them.", 14, C_DIM))
	for i in range(Game.side_quests.size()):
		var sq: Dictionary = Game.side_quests[i]
		var idx := i
		var c2 := _card(C_SHARD)
		var h: HBoxContainer = c2[1]
		h.add_child(_folk_icon(String(sq["race"])))
		var v2 := VBoxContainer.new()
		v2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v2.add_child(_label(String(sq["who"]), 15, C_SHARD))
		v2.add_child(_wrap("\"%s\"" % String(sq["text"]), 13, C_TEXT))
		v2.add_child(_label("Have %d / %d   Reward %s gold" % [Game.item_count(String(sq["item"])), int(sq["count"]), _fmt(float(sq["gold"]))], 13, C_GREEN if Game.side_quest_ready(idx) else C_DIM))
		h.add_child(v2)
		var dv := _green(_button("Give", func() -> void:
			if Game.deliver_side(idx):
				Sfx.play("done")
			_render_modal(), 14))
		dv.disabled = not Game.side_quest_ready(idx)
		dv.custom_minimum_size = Vector2(70, 52)
		var dr := _button("X", func() -> void:
			Game.drop_side(idx)
			_render_modal(), 14)
		dr.custom_minimum_size = Vector2(40, 52)
		h.add_child(dv)
		h.add_child(dr)
		modal_body.add_child(c2[0])

## A character's request (tap on a "!"): accept or decline.
func _render_offer(agent_id: int) -> void:
	var a: Dictionary = tower.crowd._agent_by_id(agent_id)
	if a.is_empty() or not bool(a.get("offer", false)):
		_close()
		return
	if not a.has("offer_data"):
		a["offer_data"] = Game.make_offer(String(a["race"]))
	var o: Dictionary = a["offer_data"]
	modal_title.text = "A request!"
	modal_body.add_child(_row([_folk_icon(String(o["race"])), _label(String(o["who"]), 17, C_GOLD)], 10))
	modal_body.add_child(_wrap("\"%s\"" % String(o["text"]), 16, C_TEXT))
	var reward := "Reward: %s gold, %d XP" % [_fmt(float(o["gold"])), int(o["xp"])]
	modal_body.add_child(_label(reward, 14, C_GREEN))
	var acc := _green(_button("Accept", func() -> void:
		var res := Game.accept_offer(o)
		if res == "":
			return
		a.erase("offer")
		tower.crowd.emote(a, "happy")
		_close()
		if String(o["kind"]) == "game":
			open_arcade(res, o)
		else:
			Sfx.play("done"), 17))
	var dec := _button("Decline", func() -> void:
		a.erase("offer")
		a.erase("offer_data")
		tower.crowd.emote(a, "sad")
		_close(), 17)
	for b in [acc, dec]:
		(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(b as Button).custom_minimum_size = Vector2(0, 56)
	modal_body.add_child(_row([acc, dec], 8))

func _render_report() -> void:
	modal_title.text = "Tower Report"
	var by_cat := {}
	for k in Game.room_income:
		var r: Dictionary = Game.rooms[k]
		var cat := String(Game.room_def(String(r["id"]))["cat"])
		by_cat[cat] = float(by_cat.get(cat, 0.0)) + float(Game.room_income[k])
	modal_body.add_child(_label("Tower Level %d  (%d / %d XP)" % [Game.tower_level, int(Game.xp), int(DarkContent.xp_needed(Game.tower_level))], 19, C_GOLD))
	modal_body.add_child(_label("Rating %s  (score %d)" % ["*".repeat(Game.rating), int(Game.score)], 17, C_GOLD))
	modal_body.add_child(_label("Income +%s gold/s" % _fmt_rate((Game.income_rate + Game.rent_rate)), 18, C_GREEN))
	for cat in ["dwelling", "commerce", "leisure", "utility", "landmark"]:
		if by_cat.has(cat):
			modal_body.add_child(_label("   %s +%s/s" % [String(CAT_NAMES[cat]), _fmt_rate(float(by_cat[cat]))], 15))
	modal_body.add_child(_label("Utilities %d%%   Mana %d/%d   Blood %d/%d" % [int(Game.utility_efficiency() * 100.0), int(Game.mana_supply), int(Game.mana_demand), int(Game.blood_supply), int(Game.blood_demand)], 15))
	modal_body.add_child(_label("Residents %d   Visitors %d   Joy %d%%" % [Game.residents, Game.visitors, int(Game.avg_happy)], 15))
	modal_body.add_child(_label("Hero: %d HP, %d ATK   Deepest %d" % [int(Game.hero_max_hp()), int(Game.hero_attack()), Game.dungeon_best], 15))
	modal_body.add_child(_label("Buildings known: %d   Discoveries: %d" % [Game.unlocked_room_ids(true).size(), int(Game.stat_value("discoveries"))], 15))
	if not Game.buffs.is_empty():
		modal_body.add_child(_label("Active elixirs", 17, Color("c090ff")))
		for b in Game.buffs:
			modal_body.add_child(_label("  %s: %s (%ds)" % [String(b["name"]), Alchemy.effect_text(String(b["stat"]), float(b["value"])), int(b["left"])], 13))
	modal_body.add_child(_label("Total gold earned %s" % _fmt(Game.stat_value("earned")), 15))

func _render_reset() -> void:
	modal_title.text = "Restart?"
	modal_body.add_child(_wrap("Your entire tower and progress will be destroyed forever.", 17, C_TEXT))
	var b := _button("Yes, raze the tower", func() -> void:
		Game.reset_game()
		_close(), 17, "skull")
	b.add_theme_color_override("font_color", Color("ff8080"))
	modal_body.add_child(b)
	modal_body.add_child(_button("Cancel", func() -> void: _open("menu"), 17))

func _render_offline() -> void:
	modal_title.text = "Welcome back"
	var rep := Game.offline_report
	var mins := int(float(rep.get("seconds", 0.0)) / 60.0)
	modal_body.add_child(_label("You were away %dh %dm." % [mins / 60, mins % 60], 18))
	modal_body.add_child(_row([_icon_rect("coin", 3), _label("Tenants paid %s gold" % _fmt(float(rep.get("gold", 0.0))), 20, C_GOLD)]))
	if int(rep.get("jobs", 0)) > 0:
		modal_body.add_child(_label("%d projects finished while you were gone." % int(rep.get("jobs", 0)), 15, C_GREEN))
	modal_body.add_child(_green(_button("Back to the tower", _close, 18)))
	Sfx.play("coin")

func _render_levelup(info: Dictionary) -> void:
	modal_title.text = "Tower Level %d!" % int(info["level"])
	modal_body.add_child(_label("+%s gold, Soul Shards, torches relit." % _fmt(400.0 * float(info["level"])), 16, C_GOLD))
	var unlocked: Array = info["unlocked"]
	if unlocked.is_empty():
		modal_body.add_child(_label("Keep climbing. New buildings await.", 15, C_DIM))
	else:
		modal_body.add_child(_label("New buildings unlocked:", 17, C_GREEN))
		for id in unlocked:
			var d := Game.room_def(String(id))
			modal_body.add_child(_row([_preview(String(id), Vector2(96, 66)), _wrap(String(d["name"]), 16, Color(String(d["accent"])).lightened(0.3))]))
	modal_body.add_child(_green(_button("Onward", _close, 18)))

func _render_quest_done(q: Dictionary) -> void:
	var n := QuestGen.npc(String(q["npc"]))
	modal_title.text = "Quest complete"
	modal_body.add_child(_label(String(n["name"]), 19, Color(String(n["color"]))))
	modal_body.add_child(_wrap("\"%s\"" % QuestGen.done_line(q), 16, C_TEXT))
	modal_body.add_child(_label(String(q["text"]), 15, C_DIM))
	modal_body.add_child(_row([_icon_rect("coin"), _label("+%s gold   +%d XP%s" % [_fmt(float(q["gold"])), int(q["xp"]), ("   +%d shard" % int(q["shards"])) if int(q["shards"]) > 0 else ""], 16, C_GOLD)]))
	modal_body.add_child(_green(_button("Next request", _close, 18)))

# ------------------------------------------------------------------ bag
func _sorted_inventory(filter: String) -> Array:
	var ids: Array = []
	for id in Game.inventory:
		var it := Game.item_def(String(id))
		var kind := String(it.get("kind", ""))
		if filter == "material" and kind != "material":
			continue
		if filter == "seed" and kind != "seed":
			continue
		if filter == "crafted" and not String(id).begins_with("c_"):
			continue
		ids.append(String(id))
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra := int(Game.item_def(a)["rarity"])
		var rb := int(Game.item_def(b)["rarity"])
		return ra > rb if ra != rb else String(Game.item_def(a)["name"]) < String(Game.item_def(b)["name"]))
	return ids

func _item_slot(id: String, cb: Callable, show_count: bool = true) -> Button:
	var it := Game.item_def(id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(76, 76)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	var count := Game.item_count(id)
	var equipped := Game.relics.has(id)
	var font: Font = root.theme.default_font
	b.draw.connect(func() -> void:
		PixelUI.item_icon(b, it, Vector2(2, 2), 5.0)
		if show_count:
			b.draw_string_outline(font, Vector2(4, 72), "x%d" % count, HORIZONTAL_ALIGNMENT_RIGHT, 66, 16, 4, Color("0c0810"))
			b.draw_string(font, Vector2(4, 72), "x%d" % count, HORIZONTAL_ALIGNMENT_RIGHT, 66, 16, Color.WHITE)
		if equipped:
			PixelUI.icon(b, "star", Vector2(2, 2), 2.0))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return b

func _render_bag() -> void:
	modal_title.text = "Bag"
	modal_body.add_child(_tabs([["all", "All"], ["material", "Materials"], ["seed", "Seeds"], ["crafted", "Crafted"]], _bag_filter, func(k: String) -> void:
		_bag_filter = k
		_render_modal()))
	var ids := _sorted_inventory(_bag_filter)
	if ids.is_empty():
		modal_body.add_child(_wrap("Empty. Rooms produce materials, the Farm grows crops, the catacombs drop trophies, and the Market sells wares.", 15))
		return
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for id in ids:
		var iid := String(id)
		g.add_child(_item_slot(iid, func() -> void: _open("item", iid)))
	modal_body.add_child(g)
	modal_body.add_child(_label("Relic slots %d / %d" % [Game.relics.size(), Game.relic_slots()], 14, C_DIM))

func _render_item(id: String) -> void:
	var it := Game.item_def(id)
	if it.is_empty() or Game.item_count(id) <= 0:
		_open("bag")
		return
	var r := int(it["rarity"])
	modal_title.text = String(it["name"])
	var icon_ctrl := Control.new()
	icon_ctrl.custom_minimum_size = Vector2(76, 76)
	icon_ctrl.draw.connect(func() -> void: PixelUI.item_icon(icon_ctrl, it, Vector2.ZERO, 5.0))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(_label(Alchemy.RARITY_NAMES[r] + " " + String(it["kind"]).capitalize(), 17, Color(Alchemy.RARITY_COLORS[r])))
	info.add_child(_label("Owned x%d   Value %s" % [Game.item_count(id), _fmt(Game.sell_price(id))], 15))
	modal_body.add_child(_row([icon_ctrl, info]))
	modal_body.add_child(_wrap(String(it.get("desc", "A grim curiosity. Try combining it at the Cauldron.")), 15, C_TEXT))
	if String(it["kind"]) == "seed":
		modal_body.add_child(_wrap("Grows %d %s in %d min." % [int(it["yield"]), String(Game.item_def(String(it["grows"]))["name"]), int(float(it["grow_time"]) / 60.0)], 14))
	var acts: Array = []
	match String(it["kind"]):
		"potion": acts.append(_button("Drink", func() -> void:
			Game.use_item(id)
			_render_modal(), 16, "flask"))
		"relic": acts.append(_button("Unequip" if Game.relics.has(id) else "Equip", func() -> void:
			Game.use_item(id)
			_render_modal(), 16, "relic"))
		"blueprint": acts.append(_button("Learn", func() -> void:
			Game.use_item(id)
			_open("bag"), 16, "scroll"))
	acts.append(_button("Brew", func() -> void:
		_cauldron[0 if _cauldron[0] == "" else 1] = id
		_open("cauldron"), 16, "cauldron"))
	acts.append(_button("Sell %s" % _fmt(Game.sell_price(id)), func() -> void:
		Game.sell_item(id)
		Sfx.play("coin")
		_render_modal(), 16, "coin"))
	for a in acts:
		(a as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_child(_row(acts, 6))
	modal_body.add_child(_button("Back to Bag", func() -> void: _open("bag"), 15))

# ------------------------------------------------------------------ cauldron
var _brew_tab: String = "alchemy"
var _market_tab: String = "wares"

## The witch at her bubbling cauldron, stirring (animated).
func _brew_scene() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 190)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.clip_contents = true
	c.draw.connect(func() -> void:
		var tt := float(Time.get_ticks_msec()) * 0.001
		var w := c.size.x
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_rect(r, Color("140c26"))
		for i in range(8):
			c.draw_rect(Rect2(0, c.size.y * float(i) / 8.0, w, c.size.y / 8.0 + 1.0), Color("140c26").lerp(Color("2a1440"), float(i) / 7.0))
		# shelves with potions behind
		c.draw_rect(Rect2(20, 40, w - 40, 6), Color("4a2e1c"))
		for k in range(int((w - 60) / 26.0)):
			var col: Color = [Color("ff5a7a"), Color("5affd0"), Color("b080ff"), Color("ffd84a")][k % 4]
			c.draw_rect(Rect2(32 + k * 26, 22, 12, 18), Color("0c0810"))
			c.draw_rect(Rect2(34 + k * 26, 26, 8, 13), col)
			c.draw_rect(Rect2(36 + k * 26, 18, 4, 5), Color("c8b8a0"))
		var cx := w * 0.5 + 30.0
		var base := c.size.y - 14.0
		# fire under the pot
		for k in range(5):
			DarkArt.flame(c, Vector2(cx - 40.0 + k * 20.0, base + 4.0), 2.2, tt, float(k), Color("ff7a2a"))
		DarkArt.glow(c, Vector2(cx, base - 60.0), 110.0, Color("7affb0"), 0.45 + 0.1 * sin(tt * 3.0))
		# cauldron
		c.draw_circle(Vector2(cx, base - 42.0), 52.0, Color("0c0810"))
		c.draw_circle(Vector2(cx, base - 42.0), 48.0, Color("2a2638"))
		c.draw_circle(Vector2(cx - 16.0, base - 56.0), 18.0, Color("3a3650"))
		c.draw_rect(Rect2(cx - 58.0, base - 92.0, 116.0, 14.0), Color("0c0810"))
		c.draw_rect(Rect2(cx - 55.0, base - 90.0, 110.0, 10.0), Color("4a4660"))
		# bubbling brew
		c.draw_rect(Rect2(cx - 50.0, base - 96.0, 100.0, 8.0), Color("5affb0"))
		for k in range(7):
			var ph := fmod(tt * (0.8 + k * 0.13) + k * 0.37, 1.0)
			var bx := cx - 42.0 + k * 14.0
			c.draw_circle(Vector2(bx, base - 98.0 - ph * 40.0), 3.0 + 4.0 * (1.0 - ph), Color(0.5, 1.0, 0.75, 0.8 * (1.0 - ph)))
		for k in range(4):
			var sp := fmod(tt * 0.35 + k * 0.25, 1.0)
			c.draw_circle(Vector2(cx - 20.0 + k * 14.0 + sin(tt + k) * 8.0, base - 110.0 - sp * 70.0), 8.0 + sp * 12.0, Color(0.7, 0.6, 0.9, 0.25 * (1.0 - sp)))
		# sparks
		for k in range(10):
			var sp2 := fmod(tt * 0.9 + k * 0.1, 1.0)
			var a := float(k) * 2.4
			c.draw_rect(Rect2(cx + cos(a) * 30.0 * sp2, base - 100.0 - sp2 * 60.0, 2, 2), Color(1.0, 0.95, 0.6, 1.0 - sp2))
		# the witch stirring
		var wp := Vector2(cx - 92.0, base - 4.0)
		var stir := sin(tt * 2.6)
		Races.draw(c, "witch", wp, 4.0, tt, 1.0, false, 2.0)
		var hand := wp + Vector2(14.0, -40.0)
		var spoon_end := Vector2(cx - 10.0 + stir * 22.0, base - 92.0)
		c.draw_line(hand, spoon_end + Vector2(0, 10), Color("0c0810"), 7.0)
		c.draw_line(hand, spoon_end + Vector2(0, 10), Color("8a5a2a"), 4.0)
		# a black cat watching
		Races.draw(c, "black_cat", Vector2(cx + 96.0, base - 2.0), 3.2, tt, -1.0, false, 5.0))
	var tm := Timer.new()
	tm.wait_time = 0.05
	tm.autostart = true
	tm.timeout.connect(func() -> void: c.queue_redraw())
	c.add_child(tm)
	return c

func _render_cauldron() -> void:
	modal_title.text = "Witch's Cauldron"
	modal_body.add_child(_brew_scene())
	modal_body.add_child(_tabs([["alchemy", "Alchemy"], ["cook", "Cook food"]], _brew_tab, func(v: String) -> void:
		_brew_tab = v
		_render_modal()))
	if _brew_tab == "cook":
		_render_cookbook()
		return
	modal_body.add_child(_wrap("Combine any two things. Every pairing makes something new, and always the same thing. Matched rarities climb higher. Alchemy Labs add luck (+%d%%)." % int(Game.alchemy_luck() * 100.0), 14))
	for i in range(2):
		if _cauldron[i] != "" and Game.item_count(String(_cauldron[i])) <= 0:
			_cauldron[i] = ""
	var slots := HBoxContainer.new()
	slots.alignment = BoxContainer.ALIGNMENT_CENTER
	slots.add_theme_constant_override("separation", 14)
	for i in range(2):
		var idx := i
		var id := String(_cauldron[i])
		var b: Button
		if id == "":
			b = _button("Pick\ningredient", func() -> void:
				_cauldron_pick = idx
				_open("pick"), 15, "bag")
			b.custom_minimum_size = Vector2(150, 96)
		else:
			b = _item_slot(id, func() -> void:
				_cauldron_pick = idx
				_open("pick"), false)
			b.custom_minimum_size = Vector2(80, 80)
		slots.add_child(b)
		if i == 0:
			slots.add_child(_label("+", 32, C_GOLD))
	modal_body.add_child(slots)
	var names := HBoxContainer.new()
	for i in range(2):
		var l := _label(String(Game.item_def(String(_cauldron[i])).get("name", "-")), 14, C_DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		names.add_child(l)
	modal_body.add_child(names)
	if _cauldron[0] != "" and _cauldron[1] != "":
		var a := String(_cauldron[0])
		var b2 := String(_cauldron[1])
		var known := Game.preview_craft(a, b2)
		if known.is_empty():
			modal_body.add_child(_label("Result: ??? (undiscovered)", 17, Color("c090ff")))
		else:
			modal_body.add_child(_label("Known recipe: %s" % String(known["name"]), 16, Color(Alchemy.RARITY_COLORS[int(known["rarity"])])))
		var cost := Alchemy.craft_cost(Game.item_def(a), Game.item_def(b2))
		var brew := _green(_button("BREW  (%s gold)" % _fmt(float(cost)), func() -> void:
			var res := Game.craft(a, b2)
			if not res.is_empty():
				Sfx.play("done")
				_last_craft = res
				_cauldron = ["", ""]
				_open("crafted"), 20, "cauldron"))
		brew.custom_minimum_size = Vector2(0, 60)
		modal_body.add_child(brew)
	modal_body.add_child(_label("Discoveries: %d" % int(Game.stat_value("discoveries")), 14, C_DIM))

func _render_cookbook() -> void:
	modal_body.add_child(_wrap("Cook harvested crops into dishes. Sell them, eat them for an income boost, or use them for quests. Tip: putting a recipe's two ingredients in the cauldron also cooks it.", 14))
	for rid in Game.recipes():
		var id := String(rid)
		var it := Game.item_def(id)
		var rec: Array = it["recipe"]
		var c := _card(Color(Alchemy.RARITY_COLORS[int(it["rarity"])]))
		var h: HBoxContainer = c[1]
		h.add_child(_item_slot(id, func() -> void: pass, false))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(_label("%s  (x%d)" % [String(it["name"]), Game.item_count(id)], 16, Color(Alchemy.RARITY_COLORS[int(it["rarity"])])))
		var parts := PackedStringArray()
		for ing in rec:
			var need := 2 if String(rec[0]) == String(rec[1]) else 1
			parts.append("%s %d/%d" % [String(Game.item_def(String(ing))["name"]), Game.item_count(String(ing)), need])
			if String(rec[0]) == String(rec[1]):
				break
		var ok := Game.can_cook(id)
		v.add_child(_label(" + ".join(parts), 13, C_GREEN if ok else C_DIM))
		h.add_child(v)
		var cb := _green(_button("Cook", func() -> void:
			if Game.cook(id):
				Sfx.play("done")
			_render_modal(), 15, "cauldron"))
		cb.disabled = not ok
		cb.custom_minimum_size = Vector2(96, 56)
		h.add_child(cb)
		modal_body.add_child(c[0])

func _render_pick() -> void:
	modal_title.text = "Choose ingredient"
	var ids := _sorted_inventory("all")
	var g := GridContainer.new()
	g.columns = 7
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for id in ids:
		var iid := String(id)
		g.add_child(_item_slot(iid, func() -> void:
			_cauldron[_cauldron_pick] = iid
			_open("cauldron")))
	modal_body.add_child(g)
	if ids.is_empty():
		modal_body.add_child(_wrap("Your bag is empty.", 15))
	modal_body.add_child(_button("Back", func() -> void: _open("cauldron"), 15))

func _render_crafted() -> void:
	var it := _last_craft
	var r := int(it["rarity"])
	modal_title.text = "%s discovery!" % Alchemy.RARITY_NAMES[r]
	var icon_ctrl := Control.new()
	icon_ctrl.custom_minimum_size = Vector2(0, 110)
	var t0 := Time.get_ticks_msec()
	icon_ctrl.draw.connect(func() -> void:
		var c := icon_ctrl.size * 0.5
		var tt := float(Time.get_ticks_msec() - t0) / 1000.0
		var col := Color(Alchemy.RARITY_COLORS[r])
		for i in range(8):
			var ang := tt * 0.8 + float(i) * TAU / 8.0
			icon_ctrl.draw_line(c, c + Vector2(cos(ang), sin(ang)) * 60.0, Color(col.r, col.g, col.b, 0.35), 6.0)
		PixelUI.item_icon(icon_ctrl, it, c - Vector2(42, 42), 6.0)
		icon_ctrl.queue_redraw())
	modal_body.add_child(icon_ctrl)
	var name_l := _label(String(it["name"]), 20, Color(Alchemy.RARITY_COLORS[r]))
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(name_l)
	modal_body.add_child(_wrap(String(it.get("desc", "")), 15, C_TEXT))
	var id := String(it["id"])
	var v := _button("View", func() -> void: _open("item", id), 16, "bag")
	var again := _green(_button("Brew again", func() -> void: _open("cauldron"), 16, "cauldron"))
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_child(_row([v, again]))

# ------------------------------------------------------------------ farm
func _render_farm() -> void:
	modal_title.text = "Graveyard Farm"
	modal_body.add_child(_wrap("Plant seeds, wait, harvest, then cook at the Cauldron. Shadow Gardens speed growth (x%.2f). More plots every 4 Tower Levels." % Game.farm_speed(), 14))
	var shop := _button("Seed Shop", func() -> void:
		_market_tab = "seeds"
		_open("market"), 15, "seed")
	var kitchen := _button("Cook food", func() -> void:
		_brew_tab = "cook"
		_open("cauldron"), 15, "cauldron")
	for b in [shop, kitchen]:
		(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_child(_row([shop, kitchen], 6))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for i in range(Game.plots.size()):
		var idx := i
		var p: Dictionary = Game.plots[i]
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var plot: Control = FarmPlot.new()
		plot.set("plot_index", idx)
		var frame: SubViewportContainer = PixelFrame.new()
		frame.setup(plot, Vector2(0, 120))
		v.add_child(frame)
		var seed := String(p["seed"])
		if seed == "":
			v.add_child(_button("Plant", func() -> void: _open("seed", idx), 15, "seed"))
		elif float(p["left"]) <= 0.0:
			v.add_child(_green(_button("Harvest!", func() -> void:
				Game.harvest_plot(idx)
				Sfx.play("coin")
				_render_modal(), 15, "sprout")))
		else:
			var l := _label("%s  %d:%02d" % [String(Game.item_def(seed)["name"]), int(float(p["left"])) / 60, int(float(p["left"])) % 60], 13, C_DIM)
			l.clip_text = true
			v.add_child(l)
		g.add_child(v)
	modal_body.add_child(g)

func _render_seed_pick(plot: int) -> void:
	modal_title.text = "Choose a seed"
	var any := false
	for id in _sorted_inventory("seed"):
		any = true
		var sid := String(id)
		var it := Game.item_def(sid)
		var c := _card(Color(Alchemy.RARITY_COLORS[int(it["rarity"])]))
		var h: HBoxContainer = c[1]
		h.add_child(_item_slot(sid, func() -> void: pass))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(_label(String(it["name"]), 17))
		v.add_child(_label("-> %d %s, %d min" % [int(it["yield"]), String(Game.item_def(String(it["grows"]))["name"]), int(float(it["grow_time"]) / 60.0)], 14, C_DIM))
		v.add_child(_green(_button("Plant", func() -> void:
			Game.plant(plot, sid)
			Sfx.play("build")
			_open("farm"), 15, "seed")))
		h.add_child(v)
		modal_body.add_child(c[0])
	if not any:
		modal_body.add_child(_wrap("No seeds. Buy them at the Market or find them in the catacombs.", 15))
	modal_body.add_child(_button("Back", func() -> void: _open("farm"), 15))

# ------------------------------------------------------------------ market
func _render_market() -> void:
	modal_title.text = "Black Market"
	var eta := int(Game.market_eta())
	modal_body.add_child(_tabs([["wares", "Wares"], ["seeds", "Seed Shop"], ["sell", "Sell"]], _market_tab, func(v: String) -> void:
		_market_tab = v
		_render_modal()))
	if _market_tab == "seeds":
		_render_seed_shop()
		return
	if _market_tab == "sell":
		_render_sell()
		return
	modal_body.add_child(_label("New wares in %d:%02d. Bone Markets & Soul Banks raise sell prices." % [eta / 60, eta % 60], 13, C_DIM))
	for i in range(Game.market_stock.size()):
		var s: Dictionary = Game.market_stock[i]
		var sid := String(s["id"])
		var it := Game.item_def(sid)
		var idx := i
		var c := _card(Color(Alchemy.RARITY_COLORS[int(it["rarity"])]))
		var h: HBoxContainer = c[1]
		h.add_child(_item_slot(sid, func() -> void: pass, false))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(_label(String(it["name"]), 16, Color(Alchemy.RARITY_COLORS[int(it["rarity"])])))
		v.add_child(_label("%s %s  /  stock %d" % [Alchemy.RARITY_NAMES[int(it["rarity"])], String(it["kind"]), int(s["qty"])], 13, C_DIM))
		var b := _green(_button("Buy %s" % _fmt(float(s["price"])), func() -> void:
			if Game.buy_item(idx):
				Sfx.play("coin")
			_render_modal(), 15, "coin"))
		b.disabled = int(s["qty"]) <= 0
		v.add_child(b)
		h.add_child(v)
		modal_body.add_child(c[0])

func _render_seed_shop() -> void:
	modal_body.add_child(_wrap("Seeds are always in stock. Plant them on the Farm, then cook the harvest.", 14))
	for sid in Game.shop_seeds():
		var id := String(sid)
		var it := Game.item_def(id)
		var c := _card(Color(Alchemy.RARITY_COLORS[int(it["rarity"])]))
		var h: HBoxContainer = c[1]
		h.add_child(_item_slot(id, func() -> void: pass, false))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var crop := Game.item_def(String(it["grows"]))
		v.add_child(_label("%s  (own %d)" % [String(it["name"]), Game.item_count(id)], 15, Color(Alchemy.RARITY_COLORS[int(it["rarity"])])))
		v.add_child(_label("Grows %d %s in %ds" % [int(it["yield"]), String(crop.get("name", "?")), int(it["grow_time"])], 13, C_DIM))
		h.add_child(v)
		if Game.seed_unlocked(id):
			var b1 := _green(_button("%s" % _fmt(float(Game.seed_price(id))), func() -> void:
				if Game.buy_seed(id, 1):
					Sfx.play("coin")
				_render_modal(), 14, "coin"))
			var b5 := _button("x5", func() -> void:
				if Game.buy_seed(id, 5):
					Sfx.play("coin")
				_render_modal(), 14)
			b1.custom_minimum_size = Vector2(90, 52)
			b5.custom_minimum_size = Vector2(56, 52)
			h.add_child(b1)
			h.add_child(b5)
		else:
			h.add_child(_label("Tower Lv %d" % (6 * (int(it["rarity"]) - 1)), 14, C_GOLD))
		modal_body.add_child(c[0])

func _render_sell() -> void:
	modal_body.add_child(_label("SELL  (hot items sell for more)", 18, C_GOLD))
	var ids := _sorted_inventory("all")
	if ids.is_empty():
		modal_body.add_child(_label("Nothing to sell.", 14, C_DIM))
	for id in ids:
		var iid := String(id)
		var it := Game.item_def(iid)
		var hot := float(Game.market_demand.get(iid, 1.0))
		var l := _wrap("%s x%d%s" % [String(it["name"]), Game.item_count(iid), ("  HOT x%.1f" % hot) if hot > 1.0 else ""], 14, Color("ffb060") if hot > 1.0 else C_TEXT)
		modal_body.add_child(_row([l, _button(_fmt(Game.sell_price(iid)), func() -> void:
			Game.sell_item(iid)
			Sfx.play("coin")
			_render_modal(), 14, "coin")]))

# ------------------------------------------------------------------ collection
func _render_collection() -> void:
	modal_title.text = "Collector's Book"
	for s in Game.collection_sets():
		var set_d: Dictionary = s
		var have := Game.collection_progress(set_d)
		var total := (set_d["ids"] as Array).size()
		var c := _card(Color(Alchemy.RARITY_COLORS[clampi(int(String(set_d["key"]).right(1)), 0, 4)]))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(c[1] as HBoxContainer).add_child(v)
		v.add_child(_label("%s  %d/%d" % [String(set_d["name"]), have, total], 17))
		var g := GridContainer.new()
		g.columns = 8
		for id in set_d["ids"]:
			var iid := String(id)
			var seen := Game.codex.has("seen_" + iid)
			var ic := Control.new()
			ic.custom_minimum_size = Vector2(46, 46)
			var it := Game.item_def(iid)
			ic.draw.connect(func() -> void:
				PixelUI.item_icon(ic, it, Vector2.ZERO, 3.0)
				if not seen:
					ic.draw_rect(Rect2(Vector2.ZERO, Vector2(42, 42)), Color(0, 0, 0, 0.8)))
			ic.tooltip_text = String(it["name"]) if seen else "???"
			g.add_child(ic)
		v.add_child(g)
		var claimed := Game.collection_claimed.has(String(set_d["key"]))
		var b := _button("Claimed" if claimed else "Claim %s gold + %d shards" % [_fmt(float(set_d["gold"])), int(set_d["shards"])], func() -> void:
			Game.claim_collection(set_d)
			_render_modal(), 14, "star")
		b.disabled = claimed or have < total
		v.add_child(b)
		modal_body.add_child(c[0])
	var seen_races := PackedStringArray()
	for rid in Races.ids():
		if Game.codex.has("race_" + String(rid)):
			seen_races.append(String(Races.info(String(rid))["name"]))
	modal_body.add_child(_label("Bestiary  %d seen / %d living here / %d total" % [seen_races.size(), Races.unlocked(Game.tower_level).size(), Races.ALL.size()], 18, C_GOLD))
	for lv in range(Game.tower_level + 1, Game.tower_level + 200):
		var nxt := Races.unlocked_at(lv)
		if not nxt.is_empty():
			var nn := PackedStringArray()
			for fid in nxt:
				nn.append(String(Races.info(String(fid))["name"]))
			modal_body.add_child(_wrap("Next folk at level %d: %s" % [lv, ", ".join(nn)], 14, C_SHARD))
			break
	modal_body.add_child(_wrap(", ".join(seen_races) if not seen_races.is_empty() else "Watch your tower. Every visitor and tenant is recorded here.", 14, C_TEXT))
	modal_body.add_child(_label("Alchemical discoveries", 18, C_GOLD))
	var found := 0
	for key in Game.codex:
		if String(key).begins_with("seen_") or String(key).begins_with("race_") or not (Game.codex[key] is String):
			continue
		var it := Game.item_def(String(Game.codex[key]))
		if it.is_empty():
			continue
		found += 1
		modal_body.add_child(_label("%s  (%s)" % [String(it["name"]), Alchemy.RARITY_NAMES[int(it["rarity"])]], 14, Color(Alchemy.RARITY_COLORS[int(it["rarity"])])))
	if found == 0:
		modal_body.add_child(_label("None yet. Visit the Cauldron.", 14, C_DIM))
	modal_body.add_child(_label("Monsters hunted: %d   Crops harvested: %d   Items sold: %d" % [int(Game.stat_value("hunted")), int(Game.stat_value("harvested")), int(Game.stat_value("sold"))], 13, C_DIM))
