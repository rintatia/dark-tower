extends CanvasLayer
## Dark Tower HUD: resource bar, quest strip, emergency alert, action bar and
## modal panels (build menu, room info, lift, workers, quests, report).

const RoomPreview := preload("res://scripts/room_preview.gd")
const DungeonView := preload("res://scripts/dungeon_view.gd")

const C_BG := Color("120c16")
const C_PANEL := Color("1c1422")
const C_BORDER := Color("6a3a7a")
const C_TEXT := Color("e8dcf0")
const C_DIM := Color("a090b0")
const C_GOLD := Color("ffcc40")
const C_RED := Color("e03040")
const C_GREEN := Color("70d080")

const CAT_NAMES := {
	"dwelling": "Hunian", "commerce": "Toko & Usaha", "leisure": "Hiburan",
	"utility": "Utilitas Bawah Tanah", "landmark": "Landmark",
}

@export var tower_path: NodePath
var tower: Node2D

var root: Control
var lbl_gold: Label
var lbl_shards: Label
var lbl_torch: Label
var dungeon: Control = null
var lbl_rating: Label
var lbl_mana: Label
var lbl_blood: Label
var lbl_res: Label
var lbl_income: Label
var lbl_time: Label
var lbl_quest: Label
var quest_bar: ProgressBar
var btn_emergency: Button
var btn_floor: Button
var btn_dig: Button
var toast_lbl: Label
var modal_dim: ColorRect
var modal: PanelContainer
var modal_title: Label
var modal_body: VBoxContainer
var modal_scroll: ScrollContainer
var _modal_kind: String = ""
var _modal_arg: Variant = null
var _toast_time: float = 0.0
var _refresh_acc: float = 0.0
var _toast_queue: Array[String] = []

func _ready() -> void:
	tower = get_node(tower_path)
	_build_ui()
	Game.changed.connect(_refresh)
	Game.toast.connect(_on_toast)
	Game.emergency_started.connect(func(_k: String) -> void: Sfx.play("alarm"))
	Game.job_finished.connect(func(_k: String, _l: int) -> void: Sfx.play("done"))
	tower.slot_tapped.connect(_on_slot_tapped)
	tower.lift_tapped.connect(func() -> void: _open("lift"))
	tower.sky_tapped.connect(func() -> void: _confirm_floor())
	tower.crypt_dig_tapped.connect(func() -> void: _confirm_dig())
	_refresh()
	if not Game.offline_report.is_empty():
		_open("offline")

func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		toast_lbl.modulate.a = clampf(_toast_time / 0.4, 0.0, 1.0)
		if _toast_time <= 0.0:
			_next_toast()
	_refresh_acc += delta
	if _refresh_acc >= 1.0 and modal.visible:
		_refresh_acc = 0.0
		if _modal_kind in ["room", "workers", "report", "quests", "lift"]:
			_render_modal()

# ------------------------------------------------------------------ theme
func _style(bg: Color, border: Color, radius: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 20
	th.set_color("font_color", "Label", C_TEXT)
	th.set_stylebox("normal", "Button", _style(Color("2a1a34"), C_BORDER))
	th.set_stylebox("hover", "Button", _style(Color("3a2448"), Color("a060c0")))
	th.set_stylebox("pressed", "Button", _style(Color("4a2458"), Color("d090ff")))
	th.set_stylebox("disabled", "Button", _style(Color("1a141e"), Color("3a3040")))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", C_TEXT)
	th.set_color("font_disabled_color", "Button", Color("6a6070"))
	th.set_stylebox("panel", "PanelContainer", _style(C_PANEL, C_BORDER, 14, 3))
	th.set_stylebox("background", "ProgressBar", _style(Color("0a070c"), Color("3a2a44"), 6, 1))
	th.set_stylebox("fill", "ProgressBar", _style(Color("9a4ad0"), Color("c080ff"), 6, 1))
	return th

func _label(text: String, size: int = 20, col: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	return l

func _button(text: String, cb: Callable, size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		cb.call())
	return b

# ------------------------------------------------------------------ layout
func _build_ui() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)

	# --- top resource bar
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 8
	top.offset_right = -8
	top.offset_top = 8
	top.add_theme_stylebox_override("panel", _style(Color(0.07, 0.04, 0.09, 0.92), C_BORDER, 14, 2))
	root.add_child(top)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 2)
	top.add_child(tv)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 14)
	tv.add_child(row1)
	lbl_gold = _label("", 26, C_GOLD)
	lbl_shards = _label("", 22, Color("7affd0"))
	lbl_torch = _label("", 20, Color("ffb060"))
	lbl_rating = _label("", 22, C_GOLD)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_time = _label("", 18, C_DIM)
	row1.add_child(lbl_gold)
	row1.add_child(lbl_shards)
	row1.add_child(lbl_torch)
	row1.add_child(sp)
	row1.add_child(lbl_time)
	row1.add_child(lbl_rating)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	tv.add_child(row2)
	lbl_mana = _label("", 17, Color("6ab0ff"))
	lbl_blood = _label("", 17, Color("ff5060"))
	lbl_res = _label("", 17, C_TEXT)
	lbl_income = _label("", 17, C_GREEN)
	for l in [lbl_mana, lbl_blood, lbl_res, lbl_income]:
		row2.add_child(l)
	var qrow := HBoxContainer.new()
	tv.add_child(qrow)
	lbl_quest = _label("", 16, Color("d8c0ff"))
	lbl_quest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_quest.clip_text = true
	qrow.add_child(lbl_quest)
	quest_bar = ProgressBar.new()
	quest_bar.custom_minimum_size = Vector2(120, 14)
	quest_bar.show_percentage = false
	quest_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	qrow.add_child(quest_bar)
	var qbtn := Button.new()
	qbtn.flat = true
	qbtn.set_anchors_preset(Control.PRESET_FULL_RECT)
	qbtn.pressed.connect(func() -> void: _open("quests"))
	qrow.add_child(qbtn)

	# --- emergency alert
	btn_emergency = _button("", _on_emergency_pressed, 20)
	btn_emergency.set_anchors_preset(Control.PRESET_TOP_WIDE)
	btn_emergency.offset_top = 150
	btn_emergency.offset_left = 40
	btn_emergency.offset_right = -40
	btn_emergency.offset_bottom = 200
	btn_emergency.add_theme_stylebox_override("normal", _style(Color("6a0a14"), Color("ff4050"), 12, 3))
	btn_emergency.add_theme_stylebox_override("hover", _style(Color("8a1020"), Color("ff6070"), 12, 3))
	btn_emergency.visible = false
	root.add_child(btn_emergency)

	# --- bottom action bar
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 8
	bottom.offset_right = -8
	bottom.offset_bottom = -10
	bottom.offset_top = -150
	bottom.add_theme_stylebox_override("panel", _style(Color(0.07, 0.04, 0.09, 0.92), C_BORDER, 14, 2))
	root.add_child(bottom)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	bottom.add_child(grid)
	btn_floor = _button("", _confirm_floor, 18)
	btn_dig = _button("", _confirm_dig, 18)
	var buttons := [
		btn_floor, btn_dig,
		_button("Dungeon", open_dungeon, 18),
		_button("Gargoyle", func() -> void: _open("workers"), 18),
		_button("Lift Tulang", func() -> void: _open("lift"), 18),
		_button("Misi", func() -> void: _open("quests"), 18),
		_button("Laporan", func() -> void: _open("report"), 18),
		_button("Suara", func() -> void:
			Sfx.set_muted(not Sfx.muted)
			Game.toast.emit("Suara %s" % ("mati" if Sfx.muted else "nyala")), 18),
	]
	for b in buttons:
		var bb: Button = b
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.custom_minimum_size = Vector2(0, 58)
		grid.add_child(bb)

	# --- toast
	toast_lbl = _label("", 22, Color("fff0d0"))
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_lbl.offset_left = -330
	toast_lbl.offset_right = 330
	toast_lbl.offset_top = -230
	toast_lbl.offset_bottom = -170
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl.modulate.a = 0.0
	root.add_child(toast_lbl)

	# --- modal
	modal_dim = ColorRect.new()
	modal_dim.color = Color(0, 0, 0, 0.6)
	modal_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_dim.visible = false
	modal_dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_close())
	root.add_child(modal_dim)
	modal = PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.offset_left = 22
	modal.offset_right = -22
	modal.offset_top = 170
	modal.offset_bottom = -170
	modal.visible = false
	root.add_child(modal)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	modal.add_child(mv)
	var head := HBoxContainer.new()
	mv.add_child(head)
	modal_title = _label("", 26, Color("f0d8ff"))
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(modal_title)
	var close := _button("Tutup", _close, 18)
	head.add_child(close)
	var sep := HSeparator.new()
	mv.add_child(sep)
	modal_scroll = ScrollContainer.new()
	modal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(modal_scroll)
	modal_body = VBoxContainer.new()
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_theme_constant_override("separation", 10)
	modal_scroll.add_child(modal_body)

# ------------------------------------------------------------------ refresh
func _fmt(v: float) -> String:
	if v >= 1_000_000.0:
		return "%.2fJt" % (v / 1_000_000.0)
	if v >= 10_000.0:
		return "%.1frb" % (v / 1000.0)
	return str(int(v))

func _refresh() -> void:
	lbl_gold.text = "Emas %s" % _fmt(Game.gold)
	lbl_shards.text = "Jiwa %d" % Game.shards
	lbl_torch.text = "Obor %d/%d" % [Game.torches, Game.max_torches()]
	lbl_rating.text = "★".repeat(Game.rating) + "☆".repeat(5 - Game.rating)
	lbl_time.text = "Malam" if Game.is_night() else "Senja"
	lbl_mana.text = "Mana %d/%d" % [int(Game.mana_supply), int(Game.mana_demand)]
	lbl_mana.add_theme_color_override("font_color", Color("6ab0ff") if Game.mana_supply >= Game.mana_demand else C_RED)
	lbl_blood.text = "Darah %d/%d" % [int(Game.blood_supply), int(Game.blood_demand)]
	lbl_blood.add_theme_color_override("font_color", Color("ff7080") if Game.blood_supply >= Game.blood_demand else C_RED)
	lbl_res.text = "Penghuni %d" % Game.residents
	lbl_income.text = "+%s/dtk" % _fmt_rate(Game.income_rate)
	var q := Game.current_quest()
	lbl_quest.text = "Misi: %s" % String(q["text"])
	quest_bar.max_value = float(q["target"])
	quest_bar.value = minf(Game.quest_progress(q), float(q["target"]))
	btn_floor.text = "Lantai +\n%s" % _fmt(float(Game.floor_cost()))
	btn_dig.text = "Gali\n%s" % _fmt(float(Game.crypt_cost()))
	var ems := Game.active_emergencies()
	btn_emergency.visible = ems.size() > 0
	if ems.size() > 0:
		var r: Dictionary = Game.rooms[ems[0]]
		btn_emergency.text = "⚠ %s di %s — %ds  (Tangani %d emas)" % [String(Game.EMERGENCIES[String(r["em"])]), Game.floor_label(int(r["level"])), int(ceil(float(r["em_left"]))), Game.respond_cost(r)]

func _fmt_rate(v: float) -> String:
	return "%.1f" % v if v < 100.0 else _fmt(v)

func _on_toast(msg: String) -> void:
	_toast_queue.append(msg)
	if msg.begins_with("Emas tidak") or msg.begins_with("Pecahan Jiwa tidak"):
		Sfx.play("error")
	if _toast_time <= 0.0:
		_next_toast()

func _next_toast() -> void:
	if _toast_queue.is_empty():
		toast_lbl.modulate.a = 0.0
		return
	toast_lbl.text = _toast_queue.pop_front()
	_toast_time = 2.4
	toast_lbl.modulate.a = 1.0

# ------------------------------------------------------------------ actions
func open_dungeon() -> void:
	if dungeon != null:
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

func _open(kind: String, arg: Variant = null) -> void:
	_modal_kind = kind
	_modal_arg = arg
	modal.visible = true
	modal_dim.visible = true
	var compact := kind in ["offline", "reset", "lift"]
	modal.offset_top = 380 if compact else 170
	modal.offset_bottom = -380 if compact else -170
	_render_modal()
	modal_scroll.scroll_vertical = 0

func _close() -> void:
	modal.visible = false
	modal_dim.visible = false
	_modal_kind = ""
	tower.clear_selection()

func _clear_body() -> void:
	for c in modal_body.get_children():
		c.queue_free()

func _render_modal() -> void:
	var keep_scroll := modal_scroll.scroll_vertical
	_clear_body()
	match _modal_kind:
		"build": _render_build(_modal_arg)
		"room": _render_room(String(_modal_arg))
		"lift": _render_lift()
		"workers": _render_workers()
		"quests": _render_quests()
		"report": _render_report()
		"offline": _render_offline()
		"reset": _render_reset()
	modal_scroll.set_deferred("scroll_vertical", keep_scroll)

# ------------------------------------------------------------------ panels
func _render_build(cell: Vector2i) -> void:
	var level := cell.x
	var slot := cell.y
	modal_title.text = "Bangun di %s, slot %d" % [Game.floor_label(level), slot + 1]
	var cats := ["dwelling", "commerce", "leisure", "landmark"] if level > 0 else ["utility", "dwelling", "commerce", "leisure", "landmark"]
	for cat in cats:
		var entries: Array[String] = []
		for id in Game.room_order:
			var d := Game.room_def(id)
			if String(d["cat"]) != cat:
				continue
			var zone := String(d.get("zone", "above"))
			if (zone == "above" and level < 0) or (zone == "below" and level > 0):
				continue
			entries.append(id)
		if entries.is_empty():
			continue
		modal_body.add_child(_label(String(CAT_NAMES[cat]), 22, Color("c090ff")))
		for id in entries:
			modal_body.add_child(_build_entry(id, level, slot))

func _build_entry(id: String, level: int, slot: int) -> Control:
	var d := Game.room_def(id)
	var err := Game.can_place(id, level, slot)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _style(Color("150e1a"), Color(String(d.get("accent", "#888"))).darkened(0.3), 10, 2))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	box.add_child(h)
	var prev: Control = RoomPreview.new()
	prev.set("room_id", id)
	prev.custom_minimum_size = Vector2(150, 105)
	h.add_child(prev)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(_label(String(d["name"]), 21, Color(String(d.get("accent", "#fff"))).lightened(0.3)))
	var desc := _label(String(d["desc"]), 15, C_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	v.add_child(_label(_stats_line(d), 15, C_TEXT))
	var btn := _button("Bangun  %s emas" % _fmt(float(d["cost"])), func() -> void:
		if Game.place_room(id, level, slot):
			Sfx.play("build")
			_close(), 17)
	btn.disabled = err != ""
	v.add_child(btn)
	if err != "" and err != "Emas tidak cukup":
		v.add_child(_label(err, 14, C_RED))
	return box

func _stats_line(d: Dictionary) -> String:
	var parts: Array[String] = []
	var cat := String(d["cat"])
	if cat == "dwelling":
		parts.append("%d penghuni × %.1f sewa" % [int(d.get("residents", 0)), float(d.get("rent", 0))])
	if float(d.get("income", 0)) > 0.0:
		parts.append("+%.1f emas/dtk" % float(d["income"]))
	if float(d.get("happy", 0)) > 0.0:
		parts.append("+%d bahagia tetangga" % int(d["happy"]))
	if float(d.get("mana_prod", 0)) > 0.0:
		parts.append("+%d Mana" % int(d["mana_prod"]))
	if float(d.get("blood_prod", 0)) > 0.0:
		parts.append("+%d Darah" % int(d["blood_prod"]))
	if float(d.get("mana", 0)) > 0.0:
		parts.append("-%d Mana" % int(d["mana"]))
	if float(d.get("blood", 0)) > 0.0:
		parts.append("-%d Darah" % int(d["blood"]))
	parts.append("%ds" % int(d.get("time", 0)))
	return "  ·  ".join(parts)

func _render_room(key: String) -> void:
	if not Game.rooms.has(key):
		_close()
		return
	var r: Dictionary = Game.rooms[key]
	var d := Game.room_def(String(r["id"]))
	modal_title.text = "%s  (Lv %d)" % [String(d["name"]), int(r["lvl"])]
	var prev: Control = RoomPreview.new()
	prev.set("room_id", String(r["id"]))
	prev.custom_minimum_size = Vector2(0, 150)
	modal_body.add_child(prev)
	var desc := _label(String(d["desc"]), 16, C_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(desc)
	modal_body.add_child(_label("Lokasi: %s  ·  Kategori: %s" % [Game.floor_label(int(r["level"])), String(CAT_NAMES[String(d["cat"])])], 17))
	if not Game.is_finished(r):
		modal_body.add_child(_label("Sedang dibangun oleh gargoyle...", 18, Color("c090ff")))
		for i in range(Game.jobs.size()):
			var j: Dictionary = Game.jobs[i]
			if int(j["level"]) == int(r["level"]) and int(j["slot"]) == int(r["slot"]):
				var idx := i
				modal_body.add_child(_label("Sisa waktu: %ds" % int(ceil(float(j["left"]))), 17))
				modal_body.add_child(_button("Percepat (%d Pecahan Jiwa)" % Game.rush_cost(j), func() -> void:
					Game.rush_job(idx)
					_render_modal()))
	else:
		if String(r["em"]) != "":
			var eb := _button("⚠ Tangani %s (%d emas) — %ds" % [String(Game.EMERGENCIES[String(r["em"])]), Game.respond_cost(r), int(ceil(float(r["em_left"])))], func() -> void:
				if Game.respond_emergency(key):
					Sfx.play("coin")
				_render_modal(), 19)
			eb.add_theme_stylebox_override("normal", _style(Color("6a0a14"), Color("ff4050"), 12, 3))
			modal_body.add_child(eb)
		var inc := float(Game.room_income.get(key, 0.0))
		modal_body.add_child(_label("Pendapatan: +%.2f emas/dtk" % inc, 19, C_GREEN))
		var cond := float(r["cond"])
		modal_body.add_child(_label("Kondisi: %d%%%s" % [int(cond), "  (TERKUTUK — pendapatan ½)" if cond < 40.0 else ""], 17, C_RED if cond < 40.0 else C_TEXT))
		if String(d["cat"]) == "dwelling":
			modal_body.add_child(_label("Kebahagiaan penghuni: %d%%" % int(float(r["happy"])), 17, C_GREEN if float(r["happy"]) >= 50.0 else C_RED))
		var syn := Game.synergy_count(r)
		var likes: Array = d.get("likes", [])
		if likes.size() > 0:
			var names: Array[String] = []
			for l in likes:
				names.append(String(Game.room_def(String(l)).get("name", l)))
			var sl := _label("Bonus tetangga aktif: %d (+%d%%)\nCocok dengan: %s" % [syn, syn * 25, ", ".join(names)], 15, Color("d8c0ff"))
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			modal_body.add_child(sl)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		modal_body.add_child(row)
		var rep := _button("Sucikan\n%s" % _fmt(float(Game.repair_cost(r))), func() -> void:
			if Game.repair_room(key):
				Sfx.play("coin")
			_render_modal(), 17)
		rep.disabled = cond >= 99.5
		var upg := _button("Tingkatkan\n%s" % ("MAKS" if int(r["lvl"]) >= 3 else _fmt(float(Game.upgrade_cost(r)))), func() -> void:
			if Game.upgrade_room(key):
				Sfx.play("build")
			_render_modal(), 17)
		upg.disabled = int(r["lvl"]) >= 3
		for b in [rep, upg]:
			(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(b as Button).custom_minimum_size = Vector2(0, 64)
			row.add_child(b)
	var dem := _button("Robohkan (refund 40%)", func() -> void:
		Game.demolish_room(key)
		_close(), 16)
	dem.add_theme_color_override("font_color", Color("ff9090"))
	modal_body.add_child(dem)

func _render_lift() -> void:
	modal_title.text = "Lift Tulang"
	var t := _label("Lift membawa penghuni antar lantai. Lantai di luar jangkauan lift membuat penghuni tidak bahagia (−4 per lantai).", 16, C_DIM)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(t)
	modal_body.add_child(_label("Level lift: %d / 5" % Game.lift_level, 20))
	modal_body.add_child(_label("Jangkauan nyaman: ±%d lantai" % Game.lift_reach(), 20, C_GREEN))
	var b := _button("Tingkatkan Lift (%s emas)" % _fmt(float(Game.lift_cost())), func() -> void:
		if Game.upgrade_lift():
			Sfx.play("done")
		_render_modal())
	b.disabled = Game.lift_level >= 5
	modal_body.add_child(b)

func _render_workers() -> void:
	modal_title.text = "Pekerja Gargoyle"
	modal_body.add_child(_label("Pekerja aktif: %d  (rekrut %d + sarang %d)" % [Game.total_workers(), Game.workers, Game.bonus_workers], 19))
	var t := _label("Setiap pekerja mengerjakan satu proyek sekaligus. Proyek lain akan menunggu antrean.", 15, C_DIM)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(t)
	var hb := _button("Rekrut Gargoyle (%s emas)" % _fmt(float(Game.worker_cost())), func() -> void:
		if Game.hire_worker():
			Sfx.play("done")
		_render_modal())
	hb.disabled = Game.workers >= Game.MAX_WORKERS
	modal_body.add_child(hb)
	modal_body.add_child(_label("Antrean proyek", 21, Color("c090ff")))
	if Game.jobs.is_empty():
		modal_body.add_child(_label("Tidak ada proyek. Gargoyle sedang tidur di atap.", 16, C_DIM))
	for i in range(Game.jobs.size()):
		var j: Dictionary = Game.jobs[i]
		var kind := String(j["kind"])
		var what := ""
		match kind:
			"floor": what = "Lantai %s" % Game.floor_label(int(j["level"]))
			"crypt": what = "Galian %s" % Game.floor_label(int(j["level"]))
			_:
				var k := Game.key_of(int(j["level"]), int(j["slot"]))
				var nm := String(Game.room_def(String(Game.rooms[k]["id"]))["name"]) if Game.rooms.has(k) else "?"
				what = ("Upgrade " if kind == "upgrade" else "") + nm
		var active := i < Game.total_workers()
		var row := HBoxContainer.new()
		var l := _label("%s — %s %ds" % [what, "dikerjakan" if active else "menunggu", int(ceil(float(j["left"])))], 16, C_TEXT if active else C_DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		var idx := i
		row.add_child(_button("⚡%d" % Game.rush_cost(j), func() -> void:
			Game.rush_job(idx)
			_render_modal(), 16))
		modal_body.add_child(row)

func _render_quests() -> void:
	modal_title.text = "Misi Menara"
	var q := Game.current_quest()
	modal_body.add_child(_label(String(q["text"]), 22, Color("f0d8ff")))
	var pb := ProgressBar.new()
	pb.max_value = float(q["target"])
	pb.value = minf(Game.quest_progress(q), float(q["target"]))
	pb.custom_minimum_size = Vector2(0, 26)
	modal_body.add_child(pb)
	modal_body.add_child(_label("Progres: %s / %s" % [_fmt(Game.quest_progress(q)), _fmt(float(q["target"]))], 17))
	modal_body.add_child(_label("Hadiah: %s emas + %d Pecahan Jiwa" % [_fmt(float(q["gold"])), int(q["shards"])], 17, C_GOLD))
	modal_body.add_child(_label("Misi selesai: %d" % Game.quest_index, 16, C_DIM))
	var tips := _label("Tips:\n• Taruh ruangan yang 'cocok' bersebelahan atau atas-bawah untuk +25% per pasangan.\n• Hiburan menaikkan kebahagiaan hunian di sekitarnya.\n• Mana & Darah kurang = semua pendapatan turun.\n• Vampir membayar 50% lebih di malam hari.", 15, C_DIM)
	tips.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(tips)

func _render_report() -> void:
	modal_title.text = "Laporan Menara"
	var by_cat := {}
	for k in Game.room_income:
		var r: Dictionary = Game.rooms[k]
		var cat := String(Game.room_def(String(r["id"]))["cat"])
		by_cat[cat] = float(by_cat.get(cat, 0.0)) + float(Game.room_income[k])
	modal_body.add_child(_label("Rating: %s  (skor %d)" % ["★".repeat(Game.rating), int(Game.score)], 21, C_GOLD))
	modal_body.add_child(_label("Pendapatan total: +%.1f emas/dtk" % Game.income_rate, 19, C_GREEN))
	for cat in ["dwelling", "commerce", "leisure", "utility", "landmark"]:
		if by_cat.has(cat):
			modal_body.add_child(_label("   %s: +%.1f/dtk" % [String(CAT_NAMES[cat]), float(by_cat[cat])], 17))
	modal_body.add_child(_label("Efisiensi utilitas: %d%%" % int(Game.utility_efficiency() * 100.0), 18, C_GREEN if Game.utility_efficiency() >= 1.0 else C_RED))
	modal_body.add_child(_label("Mana %d / %d  ·  Darah %d / %d" % [int(Game.mana_supply), int(Game.mana_demand), int(Game.blood_supply), int(Game.blood_demand)], 17))
	modal_body.add_child(_label("Penghuni %d  ·  Pengunjung %d" % [Game.residents, Game.visitors], 17))
	modal_body.add_child(_label("Rata-rata kebahagiaan: %d%%" % int(Game.avg_happy), 17))
	modal_body.add_child(_label("Penangkal kutukan: %d%%" % int(Game.ward * 100.0), 17))
	modal_body.add_child(_label("Menara: %s sampai %s" % [Game.floor_label(Game.bottom), Game.floor_label(Game.top)], 17))
	modal_body.add_child(_label("Total emas diperoleh: %s" % _fmt(float(Game.stats.get("earned", 0.0))), 17))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	modal_body.add_child(row)
	var mute := _button("Suara: %s" % ("MATI" if Sfx.muted else "NYALA"), func() -> void:
		Sfx.set_muted(not Sfx.muted)
		_render_modal(), 16)
	var save := _button("Simpan", func() -> void:
		Game.save_game()
		Game.toast.emit("Permainan disimpan"), 16)
	var reset := _button("Mulai Ulang", func() -> void: _open("reset"), 16)
	for b in [mute, save, reset]:
		(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)

func _render_reset() -> void:
	modal_title.text = "Mulai ulang?"
	var l := _label("Seluruh menara dan progres akan dihapus permanen.", 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	modal_body.add_child(l)
	var b := _button("Ya, hancurkan menara", func() -> void:
		Game.reset_game()
		_close(), 18)
	b.add_theme_color_override("font_color", Color("ff8080"))
	modal_body.add_child(b)
	modal_body.add_child(_button("Batal", func() -> void: _open("report"), 18))

func _render_offline() -> void:
	modal_title.text = "Selamat datang kembali"
	var rep := Game.offline_report
	var mins := int(float(rep.get("seconds", 0.0)) / 60.0)
	modal_body.add_child(_label("Kau pergi %d jam %d menit." % [mins / 60, mins % 60], 19))
	modal_body.add_child(_label("Para penghuni membayar %s emas." % _fmt(float(rep.get("gold", 0.0))), 21, C_GOLD))
	if int(rep.get("jobs", 0)) > 0:
		modal_body.add_child(_label("%d proyek selesai saat kau pergi." % int(rep.get("jobs", 0)), 17, C_GREEN))
	modal_body.add_child(_button("Kembali ke menara", _close))
	Sfx.play("coin")
