extends Control
## Screen-space layer over the pixel-art world: crisp labels and badges
## (income, residents, emergencies, construction) plus touch/drag input.

const TAP_SLOP := 14.0
const FLOOR_H := 130.0

var tower: Node2D
var font: Font
var bold: Font
var _press: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _dragged: bool = false
var t: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = load("res://fonts/Nunito-ExtraBold.woff2")
	bold = load("res://fonts/Nunito-ExtraBold.woff2")

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

var _touches: Dictionary = {}
var _pinch_dist: float = 0.0

func _gui_input(event: InputEvent) -> void:
	if tower == null:
		return
	# --- multi-touch: pinch to zoom, two-finger pan
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		_pinch_dist = 0.0
		if _touches.size() >= 2:
			_dragged = true
		return
	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_touches[sd.index] = sd.position
		if _touches.size() >= 2:
			var pts: Array = _touches.values()
			var a: Vector2 = pts[0]
			var b: Vector2 = pts[1]
			var d := a.distance_to(b)
			if _pinch_dist > 0.0 and d > 1.0:
				tower.zoom_at(d / _pinch_dist, (a + b) * 0.5, size)
			_pinch_dist = d
		return
	if event is InputEventMagnifyGesture:
		var mg: InputEventMagnifyGesture = event
		tower.zoom_at(mg.factor, mg.position, size)
		return
	if event is InputEventPanGesture:
		var pg: InputEventPanGesture = event
		tower.drag_screen(-pg.delta * 8.0)
		return
	# --- single pointer (mouse or emulated touch): drag to pan, tap to select
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_dragged = false
				_press = mb.position
			else:
				if _pressing and not _dragged and _touches.size() <= 1:
					tower.tap_screen(mb.position, size)
				_pressing = false
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			tower.zoom_at(1.1, mb.position, size)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			tower.zoom_at(1.0 / 1.1, mb.position, size)
	elif event is InputEventMouseMotion and _pressing:
		var mm: InputEventMouseMotion = event
		if _touches.size() >= 2:
			return
		if mm.position.distance_to(_press) > TAP_SLOP:
			_dragged = true
		if _dragged:
			tower.drag_screen(mm.relative)

func _w2s(p: Vector2) -> Vector2:
	return tower.world_to_screen(p, size)

func _txt(p: Vector2, s: String, sz: int, col: Color, f: Font = null, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var ff := f if f != null else font
	draw_string_outline(ff, p, s, align, width, sz, 5, Color(0.02, 0.0, 0.04, 0.95))
	draw_string(ff, p, s, align, width, sz, col)

func _badge(p: Vector2, s: String, col: Color, bg: Color, sz: int = 15, icon: String = "") -> float:
	var iw := float(sz) + 4.0 if icon != "" else 0.0
	var w := bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 12.0 + iw
	var r := Rect2(p - Vector2(w, 0), Vector2(w, sz + 8.0))
	draw_rect(r, bg)
	draw_rect(r, Color(0, 0, 0, 0.9), false, 2.0)
	var cy := r.position.y + r.size.y * 0.5
	if icon != "":
		_icon(Vector2(r.position.x + 6.0 + float(sz) * 0.5, cy), float(sz) * 0.5, icon)
	var base := cy + (bold.get_ascent(sz) - bold.get_descent(sz)) * 0.5
	draw_string(bold, Vector2(r.position.x + 6.0 + iw, base), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	return w

func _icon(c: Vector2, r: float, kind: String) -> void:
	match kind:
		"coin":
			draw_circle(c, r, Color("c88a10"))
			draw_circle(c, r * 0.72, Color("ffd84a"))
			draw_rect(Rect2(c - Vector2(r * 0.15, r * 0.45), Vector2(r * 0.3, r * 0.9)), Color("c88a10"))
		"person":
			draw_circle(c + Vector2(0, -r * 0.45), r * 0.38, Color("d8c8ff"))
			draw_rect(Rect2(c + Vector2(-r * 0.6, 0), Vector2(r * 1.2, r * 0.9)), Color("d8c8ff"))
		"mana":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0), c + Vector2(0, r), c + Vector2(-r * 0.7, 0)]), Color("6ab0ff"))
		"blood":
			draw_circle(c + Vector2(0, r * 0.25), r * 0.62, Color("e02838"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.55, r * 0.1), c + Vector2(0, -r), c + Vector2(r * 0.55, r * 0.1)]), Color("e02838"))
		"alert":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r), c + Vector2(-r, r)]), Color("ffd040"))
			draw_rect(Rect2(c + Vector2(-1.5, -r * 0.4), Vector2(3, r * 0.8)), Color.BLACK)

func _fmt(v: float) -> String:
	if v >= 1_000_000.0:
		return "%.1fM" % (v / 1_000_000.0)
	if v >= 1000.0:
		return "%.1fK" % (v / 1000.0)
	if v >= 100.0:
		return str(int(v))
	return "%.1f" % v

func _draw() -> void:
	if tower == null:
		return
	var sc: float = tower.view_scale()
	var near := sc > 0.75
	var top := -float(Game.top + 1) * FLOOR_H
	# floor labels
	for level in range(Game.bottom, Game.top + 1):
		var lp := _w2s(Vector2(tower.SHAFT_X + tower.SHAFT_W * 0.5, -float(level + 1) * FLOOR_H + 6.0))
		if lp.y < -40.0 or lp.y > size.y + 40.0:
			continue
		var lab := Game.floor_label(level) if level != 0 else "G"
		_txt(lp + Vector2(-40, 18.0 * sc), lab, int(17.0 * maxf(sc, 0.7)), Color("e0d0ff"), bold, HORIZONTAL_ALIGNMENT_CENTER, 80.0)
		if absi(level) > Game.lift_reach() and near:
			_txt(lp + Vector2(-40, 36.0), "far", 13, Color("ff7070"), font, HORIZONTAL_ALIGNMENT_CENTER, 80.0)
	# rooms
	for k in Game.rooms:
		var r: Dictionary = Game.rooms[k]
		var id := String(r["id"])
		var d := Game.room_def(id)
		var rect: Rect2 = tower.slot_rect(int(r["level"]), int(r["slot"]), Game.room_width(id))
		var tl := _w2s(rect.position)
		var br := _w2s(rect.end)
		if br.y < 0.0 or tl.y > size.y:
			continue
		var accent := Color(String(d.get("accent", "#ffffff")))
		if near:
			_txt(tl + Vector2(6, 20), String(d["name"]), 15 if Game.room_width(id) > 1 else 12, accent.lightened(0.45), font, HORIZONTAL_ALIGNMENT_LEFT, br.x - tl.x - 12.0)
		var bx := br.x - 4.0
		var by := tl.y + (26.0 if near else 4.0)
		var bsz := 14 if near else 11
		if not Game.is_finished(r):
			var prog := 0.0
			var waiting := true
			var idx := 0
			for j in Game.jobs:
				if String(j["kind"]) in ["room", "upgrade"] and Game.key_of(int(j["level"]), int(j["slot"])) == k:
					prog = 1.0 - float(j["left"]) / maxf(0.01, float(j["total"]))
					waiting = idx >= Game.total_workers()
					break
				idx += 1
			var c := Vector2((tl.x + br.x) * 0.5, (tl.y + br.y) * 0.5)
			var rw := br.x - tl.x
			var wait_txt := "WAITING FOR GARGOYLES" if rw > 200.0 else "WAITING"
			_txt(c + Vector2(-rw * 0.5, 0), wait_txt if waiting else "%d%%" % int(prog * 100.0), 16 if near and rw > 120.0 else 12, Color("e8d8ff"), bold, HORIZONTAL_ALIGNMENT_CENTER, rw)
			continue
		if String(r["em"]) != "":
			var pulse := 0.5 + 0.5 * sin(t * 8.0)
			bx -= _badge(Vector2(bx, by), "%ds" % int(ceil(float(r["em_left"]))), Color.WHITE, Color(0.8, 0.05 + 0.15 * pulse, 0.1), bsz, "alert") + 4.0
		var inc := float(Game.room_income.get(k, 0.0))
		if inc > 0.0:
			bx -= _badge(Vector2(bx, by), "+" + _fmt(inc), Color("ffd84a"), Color(0.1, 0.06, 0.12, 0.88), bsz, "coin") + 4.0
		var cat := String(d["cat"])
		if cat == "dwelling":
			var lease := Game.lease_of(r)
			if lease.is_empty():
				var listed := bool(r.get("listed", false))
				var napp := (r.get("apps", []) as Array).size() if r.get("apps", []) is Array else 0
				var vt := ("%d WANT IT" % napp) if napp > 0 else ("FOR RENT" if listed else "VACANT")
				bx -= _badge(Vector2(bx, by), vt, Color.WHITE, Color(0.1, 0.45, 0.4, 0.92) if napp > 0 else Color(0.25, 0.2, 0.35, 0.92), bsz) + 4.0
				continue
			if int(lease["late"]) > 0:
				var pl := 0.5 + 0.5 * sin(t * 6.0)
				bx -= _badge(Vector2(bx, by), "UNPAID", Color.WHITE, Color(0.75, 0.1 + 0.1 * pl, 0.15, 0.95), bsz) + 4.0
			var happy := float(r["happy"])
			var hc := Color("80e090") if happy >= 60.0 else (Color("e0c050") if happy >= 35.0 else Color("ff6060"))
			bx -= _badge(Vector2(bx, by), "%d" % int(float(d.get("residents", 0)) * (1.0 + 0.5 * float(int(r["lvl"]) - 1))), hc, Color(0.1, 0.06, 0.12, 0.88), bsz, "person") + 4.0
		elif cat == "utility":
			var mp := float(d.get("mana_prod", 0.0))
			var bp := float(d.get("blood_prod", 0.0))
			if mp > 0.0:
				bx -= _badge(Vector2(bx, by), "+%d" % int(mp * (1.0 + 0.5 * float(int(r["lvl"]) - 1))), Color("7ab8ff"), Color(0.05, 0.06, 0.14, 0.9), bsz, "mana") + 4.0
			if bp > 0.0:
				bx -= _badge(Vector2(bx, by), "+%d" % int(bp * (1.0 + 0.5 * float(int(r["lvl"]) - 1))), Color("ff6070"), Color(0.14, 0.04, 0.06, 0.9), bsz, "blood") + 4.0
		if float(r["cond"]) < 40.0 and near:
			_badge(Vector2(br.x - 4.0, br.y - 30.0), "CURSED", Color("b0ffb0"), Color(0.1, 0.2, 0.1, 0.9), 12)
	# pending floors
	for j in Game.jobs:
		var kind := String(j["kind"])
		if kind == "floor" or kind == "crypt":
			var lr: Rect2 = tower.level_rect(int(j["level"]))
			var c := _w2s(lr.get_center())
			var prog := 1.0 - float(j["left"]) / maxf(0.01, float(j["total"]))
			_txt(c + Vector2(-150, 6), "%s %d%%" % ["BUILDING" if kind == "floor" else "DIGGING", int(prog * 100.0)], 18, Color("e8d8ff"), bold, HORIZONTAL_ALIGNMENT_CENTER, 300.0)
	# floating build buttons (like the classic tower games)
	var up := _w2s(Vector2(tower.ROOMS_X + tower.TOWER_W * 0.5, -float(Game.top + 1) * FLOOR_H - 40.0))
	var down := _w2s(Vector2(tower.ROOMS_X + tower.TOWER_W * 0.5, float(-Game.bottom) * FLOOR_H + 40.0))
	if not Game.floor_job_active("floor"):
		_plus(up, Color("3aa04a"), Color("8ae09a"), "%s" % _fmt(float(Game.floor_cost())))
	if not Game.floor_job_active("crypt"):
		_plus(down, Color("7a40c0"), Color("c090ff"), "%s" % _fmt(float(Game.crypt_cost())))

func _plus(c: Vector2, col: Color, light: Color, _label: String) -> void:
	# small, label-free, and sized with the pinch zoom
	var k := clampf(tower.view_scale(), 0.35, 1.6)
	if c.y < 150.0 or c.y > size.y - 110.0:
		return
	var r := (13.0 + sin(t * 3.0) * 0.8) * k
	draw_circle(c, r + 2.0 * k, Color("0c0810"))
	draw_circle(c, r, col)
	draw_circle(c + Vector2(-1.5, -1.5) * k, r - 3.5 * k, light.darkened(0.1))
	draw_circle(c, r - 4.0 * k, col)
	draw_rect(Rect2(c + Vector2(-6.5, -2) * k, Vector2(13, 4) * k), Color.WHITE)
	draw_rect(Rect2(c + Vector2(-2, -6.5) * k, Vector2(4, 13) * k), Color.WHITE)
