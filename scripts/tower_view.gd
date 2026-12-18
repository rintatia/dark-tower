extends Node2D
## Draws the Dark Tower cross-section (sky, crypts, floors, rooms, lift,
## residents, weather) and turns taps into slot selections.

signal slot_tapped(level: int, slot: int)
signal lift_tapped
signal sky_tapped
signal crypt_dig_tapped

const FLOOR_H := 130.0
const SLOT_W := 93.0
const TOWER_W := 1116.0
const GATE_X := ROOMS_X + TOWER_W
const MIN_SCALE := 0.35
const MAX_SCALE := 1.8
const SHAFT_X := 26.0
const SHAFT_W := 64.0
const ROOMS_X := 100.0
const WALL := 10.0
const TAP_SLOP := 14.0

@onready var cam: Camera2D = $Camera

var t: float = 0.0
var selected: Vector2i = Vector2i(9999, -1)
var _press_pos: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _dragged: bool = false
var _stars: Array = []
var _fog: Array = []
var crowd := Crowd.new()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	for i in range(140):
		_stars.append(Vector3(rng.randf_range(-200.0, 920.0), rng.randf_range(0.0, 1.0), rng.randf_range(0.5, 2.0)))
	for i in range(18):
		_fog.append(Vector3(rng.randf_range(-100.0, 820.0), rng.randf_range(-30.0, 10.0), rng.randf_range(40.0, 110.0)))
	cam.position = Vector2(360.0, -FLOOR_H * 1.2)
	crowd.rooms_x = ROOMS_X
	crowd.tower_w = TOWER_W
	crowd.lift_wait_x = ROOMS_X + 14.0

func _process(delta: float) -> void:
	t += delta
	crowd.update(delta)
	_clamp_camera()
	queue_redraw()

# ------------------------------------------------------------------ geometry
static func level_rect(level: int) -> Rect2:
	return Rect2(ROOMS_X, -float(level + 1) * FLOOR_H, TOWER_W, FLOOR_H)

static func slot_rect(level: int, slot: int, width: int = 1) -> Rect2:
	return Rect2(ROOMS_X + float(slot) * SLOT_W, -float(level + 1) * FLOOR_H, SLOT_W * float(width), FLOOR_H)

func focus_level(level: int) -> void:
	var tw := create_tween()
	tw.tween_property(cam, "position:y", -float(level) * FLOOR_H - FLOOR_H * 0.5, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _clamp_camera() -> void:
	var half := get_viewport_rect().size.y * 0.5 / cam.zoom.y
	var min_y := -float(Game.top + 3) * FLOOR_H + half - 280.0
	var max_y := float(-Game.bottom + 1) * FLOOR_H - half + 420.0
	if min_y > max_y:
		min_y = max_y
	cam.position.y = clampf(cam.position.y, min_y, max_y)
	var halfx := get_viewport_rect().size.x * 0.5 / cam.zoom.x
	var min_x := -260.0 + halfx
	var max_x := GATE_X + 520.0 - halfx
	if min_x > max_x:
		cam.position.x = (min_x + max_x) * 0.5
	else:
		cam.position.x = clampf(cam.position.x, min_x, max_x)

# ------------------------------------------------------------------ input
## Input arrives from the HUD's touch layer (the world renders inside a
## low-resolution SubViewport, so screen and world are converted here).
const PIXEL := 2.0
var zoomed_out: bool = false

func view_scale() -> float:
	return cam.zoom.x * PIXEL

func screen_to_world(screen: Vector2, screen_size: Vector2) -> Vector2:
	return cam.position + (screen - screen_size * 0.5) / view_scale()

func world_to_screen(world: Vector2, screen_size: Vector2) -> Vector2:
	return (world - cam.position) * view_scale() + screen_size * 0.5

func drag_screen(delta: Vector2) -> void:
	cam.position -= delta / view_scale()

## Zoom keeping the world point under `screen` fixed (pinch / wheel).
func zoom_at(factor: float, screen: Vector2, screen_size: Vector2) -> void:
	var before := screen_to_world(screen, screen_size)
	var sc := clampf(view_scale() * factor, MIN_SCALE, MAX_SCALE)
	cam.zoom = Vector2(sc / PIXEL, sc / PIXEL)
	var after := screen_to_world(screen, screen_size)
	cam.position += before - after
	zoomed_out = sc < 0.75

func tap_screen(screen: Vector2, screen_size: Vector2) -> void:
	_tap(screen_to_world(screen, screen_size))

func toggle_zoom() -> void:
	zoomed_out = not zoomed_out
	var z := (0.45 if zoomed_out else 1.0) / PIXEL
	var tw := create_tween()
	tw.tween_property(cam, "zoom", Vector2(z, z), 0.3).set_trans(Tween.TRANS_SINE)

func _tap(world: Vector2) -> void:
	var level := int(floorf(-world.y / FLOOR_H))
	if world.x >= SHAFT_X and world.x < SHAFT_X + SHAFT_W and Game.floor_exists(level):
		lift_tapped.emit()
		return
	if world.x < ROOMS_X or world.x >= ROOMS_X + TOWER_W:
		return
	var slot := int((world.x - ROOMS_X) / SLOT_W)
	var plus_up := Vector2(ROOMS_X + TOWER_W * 0.5, -float(Game.top + 1) * FLOOR_H - 40.0)
	var plus_down := Vector2(ROOMS_X + TOWER_W * 0.5, float(-Game.bottom) * FLOOR_H + 40.0)
	if level > Game.top:
		if world.distance_to(plus_up) < 40.0 / maxf(0.5, view_scale()):
			sky_tapped.emit()
		return
	if level < Game.bottom:
		if world.distance_to(plus_down) < 40.0 / maxf(0.5, view_scale()):
			crypt_dig_tapped.emit()
		return
	if level == 0:
		return
	selected = Vector2i(level, slot)
	slot_tapped.emit(level, slot)

# ------------------------------------------------------------------ drawing
## World text is drawn crisp by the HUD overlay, not inside the pixel view.
func _text(_f: Font, _p: Vector2, _s: String, _a: int = 0, _w: float = -1.0, _sz: int = 16, _c: Color = Color.WHITE) -> void:
	pass

func _draw() -> void:
	var vp := get_viewport_rect().size / cam.zoom
	var view := Rect2(cam.position - vp * 0.5, vp)
	_draw_sky(view)
	_draw_ground(view)
	if Season.festive():
		_draw_festive_ground(view)
	for level in range(Game.bottom, Game.top + 1):
		var r := level_rect(level)
		if r.end.y < view.position.y - 20.0 or r.position.y > view.end.y + 20.0:
			continue
		_draw_floor(level)
	_draw_pending_floors()
	_draw_roof()
	_draw_lift()
	_draw_tower_frame()
	_draw_agents(view)
	_draw_fog(view)
	_draw_bats(view)
	if Season.festive():
		_draw_snowfall(view)
	_draw_selection()

func _sky_colors() -> Array:
	var tod := Game.time_of_day
	var day := clampf(sin((tod - 0.25) * TAU) * 0.5 + 0.5, 0.0, 1.0)
	# moonlit night (deep blue/violet) to a lavender dusk
	var top_col := Color("070a26").lerp(Color("3a3a7a"), day)
	var mid_col := Color("141a4a").lerp(Color("7a5aa0"), day)
	var low_col := Color("2a2a6a").lerp(Color("d08aa0"), day * 0.85)
	return [top_col, mid_col, low_col, day]

func _draw_sky(view: Rect2) -> void:
	var cols := _sky_colors()
	var day: float = cols[3]
	var sky_top := view.position.y
	var ground := 0.0
	if sky_top < ground:
		var bottom_y := minf(view.end.y, ground)
		var h := ground - (-float(Game.top + 6) * FLOOR_H)
		var x0 := view.position.x - 10.0
		var x1 := view.end.x + 10.0
		# banded gradient (pixel-art dithering look): 14 flat bands
		var bands := 14
		for bi in range(bands):
			var ya := lerpf(sky_top, bottom_y, float(bi) / float(bands))
			var yb := lerpf(sky_top, bottom_y, float(bi + 1) / float(bands))
			var f := clampf((ground - (ya + yb) * 0.5) / h, 0.0, 1.0)
			var c: Color = (cols[1] as Color).lerp(cols[0], (f - 0.3) / 0.7) if f > 0.3 else (cols[2] as Color).lerp(cols[1], f / 0.3)
			draw_rect(Rect2(x0, ya, x1 - x0, yb - ya + 1.0), c)
		# stars (fixed to screen, fade by day)
		var star_a := 1.0 - day * 0.8
		for st in _stars:
			var v: Vector3 = st
			var sp := Vector2(view.position.x + v.x * view.size.x / 720.0, view.position.y + v.y * view.size.y * 0.8)
			if sp.y < ground - 60.0:
				var tw := 0.5 + 0.5 * sin(t * v.z * 2.0 + v.x)
				var sc := Color(0.85, 0.9, 1.0, star_a * tw)
				if v.z > 1.7:
					draw_rect(Rect2(sp - Vector2(3, 0.5), Vector2(7, 1.5)), Color(sc.r, sc.g, sc.b, sc.a * 0.6))
					draw_rect(Rect2(sp - Vector2(0.5, 3), Vector2(1.5, 7)), Color(sc.r, sc.g, sc.b, sc.a * 0.6))
				draw_rect(Rect2(sp - Vector2(1, 1), Vector2(2, 2)), sc)
		# big pale moon with a soft halo and craters
		var moon_p := Vector2(view.position.x + 540.0, view.position.y + 200.0 - sin(Game.time_of_day * PI) * 40.0)
		if moon_p.y < ground - 40.0:
			var mc := Color("e8e4ff")
			for k in range(5):
				draw_circle(moon_p, 46.0 + float(k) * 22.0, Color(0.6, 0.65, 1.0, 0.07 - float(k) * 0.011))
			draw_circle(moon_p, 44.0, Color("b8b4e8"))
			draw_circle(moon_p + Vector2(-3, -3), 41.0, mc)
			draw_circle(moon_p + Vector2(-14, -8), 8.0, Color("cfc8f0"))
			draw_circle(moon_p + Vector2(14, 12), 6.0, Color("cfc8f0"))
			draw_circle(moon_p + Vector2(4, -20), 4.0, Color("d8d2f4"))
			draw_circle(moon_p + Vector2(-18, 16), 3.0, Color("d8d2f4"))
		_draw_aurora(view, day)
		_draw_clouds(view, day, moon_p)
		_draw_shooting_star(view)
		_draw_world(view, day)

## Northern lights: soft wavy ribbons of teal and violet in the night sky.
func _draw_aurora(view: Rect2, day: float) -> void:
	var a := (1.0 - day) * 0.9
	if a < 0.05:
		return
	var o := _layer_origin(0.04)
	var cols := [Color("40ffc0"), Color("60c0ff"), Color("b070ff")]
	for band in range(3):
		var base_y := view.position.y + 120.0 + float(band) * 46.0
		var x := view.position.x - 20.0
		while x < view.end.x + 20.0:
			var wx := x - o.x
			var y := base_y + sin(wx * 0.006 + t * 0.25 + float(band)) * 34.0 + sin(wx * 0.017 - t * 0.4) * 10.0
			var hgt := 50.0 + 30.0 * sin(wx * 0.011 + t * 0.3 + float(band) * 2.0)
			var c: Color = cols[band]
			var pulse := 0.5 + 0.5 * sin(wx * 0.02 + t * 0.8 + float(band))
			draw_rect(Rect2(x, y, 6.0, hgt), Color(c.r, c.g, c.b, 0.06 * a * (0.5 + pulse)))
			draw_rect(Rect2(x, y + hgt * 0.65, 6.0, hgt * 0.35), Color(c.r, c.g, c.b, 0.07 * a * (0.5 + pulse)))
			x += 6.0

## Slow pixel clouds with moonlit tops.
func _draw_clouds(view: Rect2, day: float, moon: Vector2) -> void:
	var o := _layer_origin(0.1)
	var body := Color("2a2a5a").lerp(Color("9a80b0"), day)
	var rim := Color("6a6aa8").lerp(Color("f0d0e0"), day)
	for i in range(7):
		var span := view.size.x + 500.0
		var cx := view.position.x - 250.0 + fmod(_h(i, 81.0) * span + t * (4.0 + _h(i, 82.0) * 5.0) - o.x * 0.2 + span * 10.0, span)
		var cy := view.position.y + 260.0 + _h(i, 83.0) * 260.0
		var w := 60.0 + _h(i, 84.0) * 90.0
		var near_moon := clampf(1.0 - Vector2(cx, cy).distance_to(moon) / 300.0, 0.0, 1.0)
		var bc := Color(body.r, body.g, body.b, 0.55)
		for k in range(5):
			var px := cx + (float(k) - 2.0) * w * 0.22
			var r := w * (0.16 + 0.1 * (1.0 - absf(float(k) - 2.0) / 2.0))
			draw_circle(Vector2(px, cy - r * 0.3), r, bc)
		draw_rect(Rect2(cx - w * 0.5, cy - 4.0, w, 10.0), bc)
		for k in range(5):
			var px2 := cx + (float(k) - 2.0) * w * 0.22
			var r2 := w * (0.16 + 0.1 * (1.0 - absf(float(k) - 2.0) / 2.0))
			draw_arc(Vector2(px2, cy - r2 * 0.3), r2, PI * 1.1, PI * 1.9, 8, Color(rim.r, rim.g, rim.b, 0.35 + 0.4 * near_moon), 2.0)

func _draw_shooting_star(view: Rect2) -> void:
	var cyc := fmod(t, 9.0)
	if cyc > 1.0:
		return
	var seed := floorf(t / 9.0)
	var start := Vector2(view.position.x + 100.0 + _h(int(seed), 91.0) * 500.0, view.position.y + 60.0 + _h(int(seed), 92.0) * 150.0)
	var p := start + Vector2(-260.0, 120.0) * cyc
	var a := sin(cyc * PI)
	draw_line(p, p + Vector2(50, -23), Color(1, 1, 1, 0.15 * a), 2.0)
	draw_line(p, p + Vector2(22, -10), Color(0.9, 0.95, 1.0, 0.6 * a), 2.0)
	draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1, 1, 1, a))

# ------------------------------------------------------------------ world
## Layered dark fantasy world behind the tower (parallax): far mountains with
## a castle, a gothic town, moonlit forest, near hills with lanterns.
static func _h(i: int, seed: float) -> float:
	var v := sin(float(i) * 12.9898 + seed * 78.233) * 43758.5453
	return v - floorf(v)

func _layer_origin(p: float) -> Vector2:
	return Vector2(cam.position.x * (1.0 - p), minf(0.0, cam.position.y * (1.0 - p) * 0.55))

func _draw_world(view: Rect2, day: float) -> void:
	_layer_mountains(view, day)
	_layer_dragon(view)
	_layer_city(view, day)
	_layer_forest(view, day, 0.32, Color("10183a"), Color("2a3a7a"), 3.0, 0.75)
	_layer_wisps(view)
	_layer_forest(view, day, 0.45, Color("0a1028"), Color("223070"), 7.0, 1.0)
	_layer_hills(view, day)

func _layer_mountains(view: Rect2, day: float) -> void:
	var o := _layer_origin(0.08)
	var base := o.y - 150.0
	var col := Color("1c2050").lerp(Color("5a4a8a"), day * 0.5)
	var lit := Color("262c64").lerp(Color("6a5a9a"), day * 0.5)
	var snow := Color("8a90d0").lerp(Color("d0c8f0"), day * 0.5)
	var x := floorf((view.position.x - o.x) / 160.0) * 160.0 - 160.0
	var i := int(x / 160.0)
	while x < view.end.x - o.x + 160.0:
		var hgt := 120.0 + _h(i, 1.0) * 170.0
		var px := x + o.x
		var pk := Vector2(px + 80.0 + (_h(i, 2.0) - 0.5) * 40.0, base - hgt)
		var wl := hgt * 1.1
		var bl := Vector2(pk.x - wl, base + 160.0)
		var br := Vector2(pk.x + wl * 1.15, base + 160.0)
		draw_colored_polygon(PackedVector2Array([bl, pk + Vector2(-8, 6), pk, pk + Vector2(10, 8), br]), col)
		# moonlit left face
		draw_colored_polygon(PackedVector2Array([bl, pk + Vector2(-8, 6), pk, Vector2(pk.x - wl * 0.25, base + 160.0)]), lit)
		draw_colored_polygon(PackedVector2Array([pk, pk + Vector2(-22, 26), pk + Vector2(-8, 20), pk + Vector2(4, 30), pk + Vector2(20, 22)]), snow)
		if i % 9 == 4:
			_castle(pk + Vector2(0, 8), Color("121638").lerp(Color("3a3060"), day * 0.4))
		x += 160.0
		i += 1

func _castle(p: Vector2, col: Color) -> void:
	draw_rect(Rect2(p + Vector2(-46, -40), Vector2(92, 40)), col)
	for tx in [-46.0, -20.0, 10.0, 34.0]:
		var hh := 60.0 + absf(tx) * 0.6
		draw_rect(Rect2(p + Vector2(tx, -hh), Vector2(12, hh)), col)
		draw_colored_polygon(PackedVector2Array([p + Vector2(tx - 3, -hh), p + Vector2(tx + 6, -hh - 22), p + Vector2(tx + 15, -hh)]), col)
		var lit := sin(t * 2.0 + tx) > -0.2
		if lit:
			draw_rect(Rect2(p + Vector2(tx + 4, -hh + 12), Vector2(4, 6)), Color(1.0, 0.8, 0.4, 0.95))
	draw_rect(Rect2(p + Vector2(-8, -18), Vector2(16, 18)), Color(1.0, 0.75, 0.35, 0.6))

func _layer_dragon(view: Rect2) -> void:
	var o := _layer_origin(0.15)
	var cycle := fmod(t * 55.0, 4200.0) - 1200.0
	var p := Vector2(cycle + o.x, o.y - 520.0 + sin(t * 0.7) * 40.0)
	if not view.grow(200.0).has_point(p):
		return
	var col := Color(0.05, 0.05, 0.14, 0.9)
	var flap := sin(t * 4.0) * 26.0
	draw_colored_polygon(PackedVector2Array([p + Vector2(-50, 0), p + Vector2(40, -4), p + Vector2(60, -12), p + Vector2(48, 4), p + Vector2(-20, 8)]), col)
	draw_line(p + Vector2(-50, 2), p + Vector2(-100, 14 + sin(t * 2.0) * 6.0), col, 4.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -2), p + Vector2(-40, -60 - flap), p + Vector2(10, -30 - flap * 0.5), p + Vector2(20, -2)]), col)
	draw_circle(p + Vector2(58, -10), 2.0, Color("ff4030"))

func _layer_city(view: Rect2, day: float) -> void:
	var o := _layer_origin(0.22)
	var base := o.y - 30.0
	var col := Color("161a44").lerp(Color("4a3a6a"), day * 0.4)
	var x := floorf((view.position.x - o.x) / 54.0) * 54.0 - 54.0
	var i := int(x / 54.0)
	while x < view.end.x - o.x + 54.0:
		var px := x + o.x
		var hgt := 60.0 + _h(i, 3.0) * 170.0
		var w := 40.0 + _h(i, 4.0) * 16.0
		draw_rect(Rect2(px, base - hgt, w, hgt + 60.0), col)
		var kind := int(_h(i, 5.0) * 5.0)
		if kind == 0:
			draw_colored_polygon(PackedVector2Array([Vector2(px - 2, base - hgt), Vector2(px + w * 0.5, base - hgt - 70.0), Vector2(px + w + 2, base - hgt)]), col)
		elif kind == 1:
			draw_circle(Vector2(px + w * 0.5, base - hgt), w * 0.5, col)
			draw_line(Vector2(px + w * 0.5, base - hgt - w * 0.5), Vector2(px + w * 0.5, base - hgt - w * 0.5 - 18.0), col, 2.0)
		elif kind == 2:
			for b in range(3):
				draw_rect(Rect2(px + float(b) * w / 3.0, base - hgt - 8.0, w / 6.0, 8.0), col)
		# lit windows
		for wy in range(int(hgt / 22.0)):
			for wx in range(2):
				if _h(i * 31 + wy * 7 + wx, 6.0) > 0.72:
					var flick := 0.75 + 0.25 * sin(t * 2.0 + float(i + wy))
					draw_rect(Rect2(px + 8.0 + float(wx) * (w - 22.0), base - hgt + 14.0 + float(wy) * 22.0, 6.0, 8.0), Color(1.0, 0.82, 0.45, 0.85 * flick))
		x += 54.0
		i += 1

## A forest band: round canopies and pines with a moonlit rim, at a given
## parallax depth. near = 1.0 for the closest band.
func _layer_forest(view: Rect2, day: float, par: float, col: Color, rim: Color, seed: float, near: float) -> void:
	var o := _layer_origin(par)
	var base := o.y + 10.0 * near
	col = col.lerp(Color("3a3060"), day * 0.35)
	rim = rim.lerp(Color("8a7ab0"), day * 0.35)
	draw_rect(Rect2(view.position.x - 10.0, base - 30.0, view.size.x + 20.0, 90.0), col)
	var step := 30.0 * near
	var x := floorf((view.position.x - o.x) / step) * step - step * 2.0
	var i := int(x / step)
	while x < view.end.x - o.x + step * 2.0:
		var px := x + o.x + _h(i, seed) * 14.0
		var hgt := (50.0 + _h(i, seed + 1.0) * 70.0) * near
		var ty := base - 24.0
		if _h(i, seed + 2.0) < 0.45:
			# pine: stacked triangles
			for k in range(3):
				var kw := (24.0 - float(k) * 6.0) * near
				var ky := ty - float(k) * hgt * 0.28
				draw_colored_polygon(PackedVector2Array([Vector2(px - kw, ky), Vector2(px, ky - hgt * 0.45), Vector2(px + kw, ky)]), col)
				draw_colored_polygon(PackedVector2Array([Vector2(px - kw, ky), Vector2(px, ky - hgt * 0.45), Vector2(px - kw * 0.45, ky)]), rim)
				if Season.festive():
					draw_colored_polygon(PackedVector2Array([Vector2(px - kw * 0.3, ky - hgt * 0.32), Vector2(px, ky - hgt * 0.45), Vector2(px + kw * 0.3, ky - hgt * 0.32)]), Color(0.9, 0.93, 1.0, 0.85 * near))
		else:
			# round canopy tree
			draw_rect(Rect2(px - 3.0 * near, ty - hgt * 0.4, 6.0 * near, hgt * 0.4), col)
			var r := hgt * 0.32
			for k in range(3):
				var cp := Vector2(px + (float(k) - 1.0) * r * 0.6, ty - hgt * 0.55 - (r * 0.35 if k == 1 else 0.0))
				draw_circle(cp, r * (0.75 if k != 1 else 0.9), col)
			draw_circle(Vector2(px - r * 0.5, ty - hgt * 0.7), r * 0.35, rim)
			draw_circle(Vector2(px - r * 0.3, ty - hgt * 0.62), r * 0.5, col)
			if Season.festive():
				draw_arc(Vector2(px, ty - hgt * 0.55 - r * 0.35), r * 0.9, PI * 1.15, PI * 1.85, 8, Color(0.9, 0.93, 1.0, 0.8 * near), 3.0 * near)
		if near >= 1.0 and i % 19 == 5:
			# cottage with warm windows
			var hp := Vector2(px + 26.0, base - 24.0)
			draw_rect(Rect2(hp + Vector2(-22, -30), Vector2(44, 30)), Color("2a2240"))
			draw_colored_polygon(PackedVector2Array([hp + Vector2(-28, -30), hp + Vector2(0, -56), hp + Vector2(28, -30)]), Color("3a2a6a"))
			var fl := 0.85 + 0.15 * sin(t * 3.0 + float(i))
			draw_rect(Rect2(hp + Vector2(-14, -22), Vector2(8, 8)), Color(1.0, 0.8, 0.4, fl))
			draw_rect(Rect2(hp + Vector2(6, -22), Vector2(8, 8)), Color(1.0, 0.8, 0.4, fl))
			DarkArt.glow(self, hp + Vector2(0, -18), 26.0, Color("ffc060"), 0.35)
		x += step
		i += 1

## Floating spirit wisps (cyan/violet flames) drifting between the trees.
func _layer_wisps(view: Rect2) -> void:
	var o := _layer_origin(0.38)
	for i in range(14):
		var wx := fmod(_h(i, 31.0) * 1600.0 + t * (6.0 + _h(i, 32.0) * 8.0), 1600.0) - 400.0 + o.x
		wx = view.position.x + fmod(wx - view.position.x + 4000.0, view.size.x + 200.0) - 100.0
		var wy := o.y - 40.0 - _h(i, 33.0) * 160.0 + sin(t * 1.3 + float(i)) * 12.0
		if wy < view.position.y - 20.0 or wy > view.end.y + 20.0:
			continue
		var c := Color("5affe0") if i % 3 != 0 else Color("c08aff")
		var pulse := 0.6 + 0.4 * sin(t * 3.0 + float(i) * 1.7)
		DarkArt.glow(self, Vector2(wx, wy), 14.0, c, 0.55 * pulse)
		draw_circle(Vector2(wx, wy), 3.5, Color(c.r, c.g, c.b, 0.9))
		draw_colored_polygon(PackedVector2Array([Vector2(wx - 3.0, wy), Vector2(wx, wy - 10.0 - pulse * 4.0), Vector2(wx + 3.0, wy)]), Color(c.r, c.g, c.b, 0.7))
		draw_rect(Rect2(Vector2(wx - 1.0, wy - 1.0), Vector2(2, 2)), Color(1, 1, 1, 0.9))

func _layer_hills(view: Rect2, day: float) -> void:
	var o := _layer_origin(0.65)
	var base := o.y + 4.0
	var col := Color("0c1430").lerp(Color("2a2448"), day * 0.4)
	var top_col := Color("1a2a50").lerp(Color("4a4070"), day * 0.4)
	var pts := PackedVector2Array([Vector2(view.position.x - 20.0, base + 40.0)])
	var x := floorf((view.position.x - o.x) / 60.0) * 60.0 - 60.0
	var i := int(x / 60.0)
	var lamps: Array = []
	while x < view.end.x - o.x + 60.0:
		var hp := Vector2(x + o.x, base - 10.0 - _h(i, 9.0) * 26.0)
		pts.append(hp)
		if i % 6 == 2:
			lamps.append(hp)
		x += 60.0
		i += 1
	pts.append(Vector2(view.end.x + 20.0, base + 40.0))
	draw_colored_polygon(pts, col)
	var rim := PackedVector2Array()
	for k in range(1, pts.size() - 1):
		rim.append(pts[k])
	if rim.size() > 1:
		draw_polyline(rim, top_col if not Season.festive() else Color("d8e0f8"), 3.0)
	for lp in lamps:
		var l: Vector2 = lp
		draw_line(l, l + Vector2(0, -24), Color("1a1830"), 2.0)
		draw_rect(Rect2(l + Vector2(-3, -30), Vector2(6, 7)), Color("ffd070"))
		DarkArt.glow(self, l + Vector2(0, -27), 16.0, Color("ffb040"), 0.6)

func _draw_spires(view: Rect2, base_y: float, col: Color, seed: float) -> void:
	if base_y < view.position.y:
		return
	var pts := PackedVector2Array()
	var x := view.position.x - 40.0
	pts.append(Vector2(x, base_y))
	var i := 0
	while x < view.end.x + 40.0:
		var hsh := sin(float(i) * 12.9898 + seed) * 43758.5453
		var r := hsh - floorf(hsh)
		var w := 30.0 + r * 50.0
		var h := 40.0 + r * 150.0
		if (i + int(seed)) % 3 == 0:
			pts.append(Vector2(x + w * 0.2, base_y - h * 0.6))
			pts.append(Vector2(x + w * 0.5, base_y - h))
			pts.append(Vector2(x + w * 0.8, base_y - h * 0.6))
		else:
			pts.append(Vector2(x + w * 0.5, base_y - h * 0.35))
		x += w
		pts.append(Vector2(x, base_y - 10.0))
		i += 1
	pts.append(Vector2(x, base_y))
	draw_colored_polygon(pts, col)

func _draw_ground(view: Rect2) -> void:
	var gy := 0.0
	if view.end.y < gy:
		return
	var x0 := view.position.x - 10.0
	var x1 := view.end.x + 10.0
	var deep := float(-Game.bottom + 6) * FLOOR_H
	draw_polygon(PackedVector2Array([Vector2(x0, gy), Vector2(x1, gy), Vector2(x1, deep), Vector2(x0, deep)]), PackedColorArray([Color("3a2a34"), Color("3a2a34"), Color("0a0814"), Color("0a0814")]))
	# strata and rocks
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(int(deep / 40.0)):
		var y := 20.0 + float(i) * 40.0
		if y < view.position.y - 20.0 or y > view.end.y + 20.0:
			rng.randf(); rng.randf(); rng.randf()
			continue
		var rx := rng.randf_range(x0, x1)
		var rr := rng.randf_range(4.0, 14.0)
		var side := rng.randf()
		if side < 0.5 and (rx < SHAFT_X - 10.0 or rx > ROOMS_X + TOWER_W + 20.0):
			draw_circle(Vector2(rx, y), rr, Color("2a2238"))
			draw_circle(Vector2(rx - rr * 0.3, y - rr * 0.3), rr * 0.45, Color("4a3e5a"))
			if rr > 11.0:
				draw_rect(Rect2(Vector2(rx + rr * 0.2, y - 2.0), Vector2(3, 3)), Color(0.5, 1.0, 0.9, 0.5 + 0.3 * sin(t * 2.0 + rx)))
		var bx := rng.randf_range(x0, x1)
		if bx < SHAFT_X - 20.0 or bx > ROOMS_X + TOWER_W + 30.0:
			draw_line(Vector2(bx - 6, y + 14), Vector2(bx + 6, y + 12), Color("6a6050"), 2.0)
	# surface: soil lip, grass, glowing flowers and mushrooms
	draw_rect(Rect2(x0, gy - 2.0, x1 - x0, 14.0), Color("2a1e22"))
	draw_rect(Rect2(x0, gy - 8.0, x1 - x0, 8.0), Color("1e4a3a"))
	draw_rect(Rect2(x0, gy - 8.0, x1 - x0, 3.0), Color("3a7a52"))
	var gx0 := floorf(x0 / 8.0) * 8.0
	var gxx := gx0
	while gxx < x1:
		var hv := _h(int(gxx / 8.0), 41.0)
		if hv > 0.45:
			draw_rect(Rect2(gxx, gy - 8.0 - 4.0 * hv, 2.0, 4.0 * hv), Color("4a9a5a"))
		if hv > 0.86 and (gxx < SHAFT_X - 16.0 or gxx > GATE_X + 8.0):
			var fc: Color = [Color("8ab0ff"), Color("c08aff"), Color("ff8ac0"), Color("f0f0ff")][int(hv * 97.0) % 4]
			draw_line(Vector2(gxx + 1.0, gy - 8.0), Vector2(gxx + 1.0, gy - 18.0), Color("2a6a3a"), 2.0)
			draw_rect(Rect2(gxx - 2.0, gy - 22.0, 6.0, 5.0), fc)
			draw_rect(Rect2(gxx, gy - 21.0, 2.0, 2.0), Color("fff4a0"))
		gxx += 8.0
	for mx in [-210.0, -90.0, GATE_X + 200.0, GATE_X + 330.0, GATE_X + 520.0]:
		var mp := Vector2(mx, gy - 8.0)
		var mc := Color("c070ff") if int(mx) % 2 == 0 else Color("70d0ff")
		DarkArt.glow(self, mp + Vector2(0, -10), 18.0, mc, 0.45 + 0.15 * sin(t * 2.0 + mx))
		draw_rect(Rect2(mp + Vector2(-2, -10), Vector2(4, 10)), Color("e0d8f0"))
		draw_colored_polygon(PackedVector2Array([mp + Vector2(-11, -9), mp + Vector2(0, -19), mp + Vector2(11, -9)]), mc)
		draw_rect(Rect2(mp + Vector2(-4, -15), Vector2(2, 2)), Color(1, 1, 1, 0.8))
	# little fence beside the tower
	for fx in range(-300, int(SHAFT_X) - 30, 18):
		draw_rect(Rect2(float(fx), gy - 26.0, 4.0, 20.0), Color("3a2a22"))
		draw_rect(Rect2(float(fx), gy - 27.0, 4.0, 2.0), Color("6a4a36"))
	draw_rect(Rect2(-300.0, gy - 22.0, SHAFT_X - 30.0 + 300.0, 3.0), Color("4a3428"))
	draw_rect(Rect2(-300.0, gy - 14.0, SHAFT_X - 30.0 + 300.0, 3.0), Color("4a3428"))
	# road leading from the gate into the dark world
	draw_rect(Rect2(GATE_X, gy - 4.0, x1 - GATE_X + 20.0, 6.0), Color("3a3030"))
	for rx in range(int(GATE_X), int(x1) + 40, 40):
		draw_rect(Rect2(float(rx), gy - 3.0, 18.0, 2.0), Color("4a4040"))
	for lx in [GATE_X + 140.0, GATE_X + 360.0]:
		draw_line(Vector2(lx, gy - 4.0), Vector2(lx, gy - 70.0), DarkArt.IRON, 3.0)
		draw_line(Vector2(lx, gy - 70.0), Vector2(lx + 10.0, gy - 70.0), DarkArt.IRON, 3.0)
		draw_rect(Rect2(Vector2(lx + 5.0, gy - 70.0), Vector2(10, 12)), Color("1a1830"))
		draw_rect(Rect2(Vector2(lx + 7.0, gy - 68.0), Vector2(6, 8)), Color("ffd070"))
		DarkArt.glow(self, Vector2(lx + 10.0, gy - 64.0), 26.0, Color("ffb040"), 0.6)
	for gx in [-160.0, -110.0, -60.0, GATE_X + 240.0, GATE_X + 290.0, GATE_X + 470.0]:
		_grave(Vector2(gx, gy - 4.0))
	var dig_y := float(-Game.bottom) * FLOOR_H + 70.0
	var font := ThemeDB.fallback_font
	_text(font, Vector2(ROOMS_X, dig_y), "Tap the earth to dig a new crypt", HORIZONTAL_ALIGNMENT_CENTER, TOWER_W, 15, Color(1, 0.85, 0.7, 0.3 + 0.15 * sin(t * 2.0)))
	_dead_tree(Vector2(-20.0, gy - 4.0), 1.0)
	_dead_tree(Vector2(GATE_X + 420.0, gy - 4.0), 1.3)

func _grave(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(-8, -22), Vector2(16, 22)), Color("4a4652"))
	draw_circle(p + Vector2(0, -22), 8.0, Color("4a4652"))
	draw_line(p + Vector2(0, -26), p + Vector2(0, -12), Color("2a2730"), 2.0)
	draw_line(p + Vector2(-4, -21), p + Vector2(4, -21), Color("2a2730"), 2.0)

func _dead_tree(p: Vector2, s: float) -> void:
	var col := Color("140c10")
	draw_line(p, p + Vector2(0, -70) * s, col, 6.0 * s)
	draw_line(p + Vector2(0, -40) * s, p + Vector2(-26, -70) * s, col, 3.5 * s)
	draw_line(p + Vector2(0, -55) * s, p + Vector2(22, -88) * s, col, 3.0 * s)
	draw_line(p + Vector2(-14, -55) * s, p + Vector2(-20, -82) * s, col, 2.0 * s)
	draw_line(p + Vector2(11, -72) * s, p + Vector2(30, -78) * s, col, 2.0 * s)

func _draw_bricks(r: Rect2, base: Color) -> void:
	draw_rect(r, base)
	var row_h := 16.0
	var rows := int(ceilf(r.size.y / row_h))
	var mortar := base.darkened(0.3)
	var hi := base.lightened(0.12)
	for i in range(rows):
		var y := r.position.y + float(i) * row_h
		var off := 0.0 if i % 2 == 0 else 15.0
		var x := r.position.x - 30.0 + off
		var bi := 0
		while x < r.end.x:
			var bx0 := maxf(x, r.position.x)
			var bx1 := minf(x + 30.0, r.end.x)
			if bx1 - bx0 > 2.0:
				var v := _h(int(x * 0.37) + i * 131 + int(r.position.y), 51.0)
				if v > 0.7:
					draw_rect(Rect2(bx0 + 1.0, y + 1.0, bx1 - bx0 - 2.0, row_h - 2.0), base.lightened(0.05))
				elif v < 0.2:
					draw_rect(Rect2(bx0 + 1.0, y + 1.0, bx1 - bx0 - 2.0, row_h - 2.0), base.darkened(0.08))
				draw_rect(Rect2(bx0 + 1.0, y + 1.0, bx1 - bx0 - 2.0, 1.0), hi)
				draw_rect(Rect2(bx0, y, 1.0, minf(row_h, r.end.y - y)), mortar)
			x += 30.0
			bi += 1
		draw_rect(Rect2(r.position.x, y, r.size.x, 1.0), mortar)

## Warm interior: light falling from a hanging lantern, plank floor, beam.
func _room_interior(rect: Rect2, wall: Color, accent: Color, seed: float) -> void:
	# soft vertical light: brighter under the ceiling lamp, darker at the walls
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6.0)), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(rect.position.x, rect.position.y, 6.0, rect.size.y), Color(0, 0, 0, 0.22))
	draw_rect(Rect2(rect.end.x - 6.0, rect.position.y, 6.0, rect.size.y), Color(0, 0, 0, 0.22))
	# plank floor
	var fy := rect.end.y - 20.0
	draw_rect(Rect2(rect.position.x, fy, rect.size.x, 12.0), Color("5a3a28"))
	draw_rect(Rect2(rect.position.x, fy, rect.size.x, 2.0), Color("8a5e3a"))
	draw_rect(Rect2(rect.position.x, fy + 10.0, rect.size.x, 2.0), Color("2a1a14"))
	var px := rect.position.x + fmod(seed * 17.0, 24.0)
	while px < rect.end.x:
		draw_rect(Rect2(px, fy + 2.0, 1.0, 8.0), Color("3a2418"))
		px += 24.0
	# ceiling beam and hanging lanterns (one per ~2 slots)

	var n := maxi(1, int(round(rect.size.x / (SLOT_W * 2.0))))
	for k in range(n):
		var lx := rect.position.x + rect.size.x * (float(k) + 0.5) / float(n)
		var ly := rect.position.y + 26.0
		var fl := DarkArt.flicker(t, seed + float(k))
		DarkArt.glow(self, Vector2(lx, ly + 30.0), minf(rect.size.x * 0.45, 60.0), Color("ffb860").lerp(accent, 0.25), 0.28 * fl)
		draw_line(Vector2(lx, rect.position.y + 11.0), Vector2(lx, ly - 6.0), Color("1a1418"), 1.0)
		draw_rect(Rect2(lx - 4.0, ly - 7.0, 8.0, 2.0), Color("2a2030"))
		draw_rect(Rect2(lx - 3.0, ly - 5.0, 6.0, 8.0), Color(1.0, 0.85, 0.5, 0.85 + 0.15 * fl))
		draw_rect(Rect2(lx - 4.0, ly + 3.0, 8.0, 2.0), Color("2a2030"))

func _draw_floor(level: int) -> void:
	var lr := level_rect(level)
	if level == 0:
		_draw_lobby(lr)
		return
	var drawn := {}
	for slot in range(Game.SLOTS):
		var k := Game.occupant(level, slot)
		if k == "":
			_draw_empty_slot(level, slot)
		elif not drawn.has(k):
			drawn[k] = true
			_draw_room(k)
	# floor slab + ceiling beam
	draw_rect(Rect2(lr.position.x, lr.end.y - 8.0, lr.size.x, 8.0), Color("2e2a4a"))
	draw_rect(Rect2(lr.position.x, lr.end.y - 8.0, lr.size.x, 2.0), Color("5a5288"))
	draw_rect(Rect2(lr.position.x, lr.end.y - 1.0, lr.size.x, 1.0), Color("0c0a18"))
	draw_rect(Rect2(lr.position.x, lr.position.y, lr.size.x, 5.0), Color("1a1630"))
	# partition walls between rooms (and thinner ones between empty units)
	for s in range(1, Game.SLOTS):
		var a := Game.occupant(level, s - 1)
		var b := Game.occupant(level, s)
		if a != "" and a == b:
			continue
		var x := lr.position.x + float(s) * SLOT_W
		_partition(x, lr.position.y, lr.size.y - 8.0, a != "" or b != "")

func _partition(x: float, y: float, h: float, solid: bool) -> void:
	if solid:
		draw_rect(Rect2(x - 5.0, y, 10.0, h), Color("2e2a4a"))
		draw_rect(Rect2(x - 5.0, y, 2.0, h), Color("5a5288"))
		draw_rect(Rect2(x + 3.0, y, 2.0, h), Color("12101e"))
		# capital and base stones
		draw_rect(Rect2(x - 7.0, y + 4.0, 14.0, 6.0), Color("443e6a"))
		draw_rect(Rect2(x - 7.0, y + 4.0, 14.0, 1.0), Color("7a70b0"))
		draw_rect(Rect2(x - 7.0, y + h - 8.0, 14.0, 8.0), Color("443e6a"))
	else:
		draw_rect(Rect2(x - 2.0, y, 4.0, h), Color("120e16"))

func _draw_empty_slot(level: int, slot: int) -> void:
	var r := slot_rect(level, slot)
	var base := Color("24203c") if level > 0 else Color("1e1824")
	_draw_bricks(r, base)
	draw_rect(r.grow(-6.0), Color(0, 0, 0, 0.2))
	if level > 0:
		# arched window with moonlight
		var wc := r.get_center() + Vector2(0, -6)
		draw_rect(Rect2(wc + Vector2(-15, -18), Vector2(30, 40)), Color("12102a"))
		draw_circle(wc + Vector2(0, -18), 15.0, Color("12102a"))
		draw_rect(Rect2(wc + Vector2(-12, -18), Vector2(24, 37)), Color("2a3a7a"))
		draw_circle(wc + Vector2(0, -18), 12.0, Color("2a3a7a"))
		draw_rect(Rect2(wc + Vector2(-12, -6), Vector2(24, 25)), Color("223068"))
		draw_rect(Rect2(wc + Vector2(-1, -30), Vector2(2, 49)), Color("12102a"))
		draw_rect(Rect2(wc + Vector2(-12, -4), Vector2(24, 2)), Color("12102a"))
		draw_rect(Rect2(wc + Vector2(-9, -24), Vector2(3, 6)), Color(0.7, 0.8, 1.0, 0.5))
		draw_rect(Rect2(wc + Vector2(-16, 20), Vector2(32, 4)), Color("4a4478"))
	var c := r.get_center() + Vector2(0, 30)
	var a := 0.25 + 0.15 * sin(t * 2.0 + float(slot + level))
	draw_line(c + Vector2(-8, 0), c + Vector2(8, 0), Color(0.8, 0.6, 1.0, a + 0.15), 3.0)
	draw_line(c + Vector2(0, -8), c + Vector2(0, 8), Color(0.8, 0.6, 1.0, a + 0.15), 3.0)
	# cobweb corner
	var cp := r.position + Vector2(4, 4)
	draw_line(cp, cp + Vector2(22, 0), Color(1, 1, 1, 0.12), 1.0)
	draw_line(cp, cp + Vector2(0, 22), Color(1, 1, 1, 0.12), 1.0)
	draw_line(cp, cp + Vector2(16, 16), Color(1, 1, 1, 0.12), 1.0)
	draw_arc(cp, 12.0, 0.0, PI * 0.5, 6, Color(1, 1, 1, 0.1), 1.0)

func _draw_lobby(lr: Rect2) -> void:
	_draw_bricks(lr, Color("3a3456"))
	_room_interior(lr, Color("3a3456"), Color("ffb060"), 0.0)
	draw_rect(lr.grow(-4.0), Color(0, 0, 0, 0.25))
	var floor_y := lr.end.y - 8.0
	# grand hall decor
	for i in range(5):
		var bx := lr.position.x + 120.0 + float(i) * 190.0
		DarkArt.prop(self, "banner", Vector2(bx, floor_y), 1.0, t, Color("a0101e"), float(i))
		DarkArt.prop(self, "candelabra", Vector2(bx + 90.0, floor_y), 1.0, t, Color.ORANGE, float(i) + 0.5)
	DarkArt.prop(self, "gargoyle", Vector2(lr.position.x + 40.0, floor_y), 1.1, t, Color.WHITE, 3.0)
	DarkArt.prop(self, "statue", Vector2(lr.position.x + lr.size.x * 0.5, floor_y), 1.3, t, Color.WHITE, 3.0)
	# the gate: an open archway in the east wall, out to the road
	var gx := lr.end.x
	draw_rect(Rect2(gx - 70.0, floor_y - 100.0, 70.0, 100.0), Color("0a0608"))
	draw_circle(Vector2(gx - 35.0, floor_y - 100.0), 35.0, Color("0a0608"))
	draw_rect(Rect2(gx - 76.0, floor_y - 100.0, 6.0, 100.0), DarkArt.STONE)
	draw_arc(Vector2(gx - 35.0, floor_y - 100.0), 38.0, PI, TAU, 16, DarkArt.STONE, 6.0)
	var lift_up := 0.5 + 0.5 * sin(t * 0.3)
	for i in range(5):
		var px := gx - 64.0 + float(i) * 14.0
		draw_line(Vector2(px, floor_y - 134.0), Vector2(px, floor_y - 100.0 - lift_up * 4.0), DarkArt.IRON, 2.0)
	DarkArt.prop(self, "torch", Vector2(gx - 92.0, floor_y - 50.0), 1.2, t, Color.ORANGE, 1.0)
	var font := ThemeDB.fallback_font
	_text(font, Vector2(lr.position.x + 8.0, lr.position.y + 18.0), "DARK TOWER GATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.8, 0.7, 0.8))
	draw_rect(Rect2(lr.position.x, lr.end.y - 8.0, lr.size.x, 8.0), Color("2e2a4a"))
	draw_rect(Rect2(lr.position.x, lr.end.y - 8.0, lr.size.x, 2.0), Color("5a5288"))

func _draw_room(key: String) -> void:
	var r: Dictionary = Game.rooms[key]
	var id := String(r["id"])
	var d := Game.room_def(id)
	var level := int(r["level"])
	var slot := int(r["slot"])
	var w := Game.room_width(id)
	var rect := slot_rect(level, slot, w)
	var wall := Color(String(d.get("wall", "#2a2430")))
	var accent := Color(String(d.get("accent", "#ffffff")))
	var cond := float(r["cond"])
	wall = wall.lerp(accent, 0.1).lightened(0.1)
	_draw_bricks(rect, wall)
	_room_interior(rect, wall, accent, float(level * 7 + slot * 3))
	var floor_p := Vector2(rect.position.x, rect.end.y - 8.0)
	var props: Array = d.get("props", [])
	var seed := float(level * 7 + slot * 3)
	var scale := 1.0
	for pr in props:
		var arr: Array = pr
		var px := rect.position.x + float(arr[1]) * rect.size.x
		var py_frac := float(arr[2])
		var py := floor_p.y - (1.0 - py_frac) * (rect.size.y - 8.0)
		var prop_scale := scale * (1.0 + 0.06 * float(mini(int(r["lvl"]), 5) - 1))
		DarkArt.prop(self, String(arr[0]), Vector2(px, py), prop_scale, t, accent, seed)
		seed += 1.7
	_room_facade(rect, accent, float(level * 13 + slot * 5))
	if not Game.is_finished(r):
		_draw_construction(rect, key)
	else:
		_draw_mood(r, d, rect)
		if cond < 40.0:
			_draw_haunt(rect, cond)
		if String(r["em"]) != "":
			DarkArt.emergency(self, rect.grow(-2.0), String(r["em"]), t)
	# label strip
	var font := ThemeDB.fallback_font
	_text(font, rect.position + Vector2(8, 18), String(d["name"]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40.0, 13, accent.lightened(0.35))
	var lv := int(r["lvl"])
	var star_c := Color("ffcc40") if lv <= 5 else (Color("7affd0") if lv <= 10 else Color("ff7ae0"))
	for i in range(((lv - 1) % 5) + 1):
		_star(rect.position + Vector2(rect.size.x - 12.0 - i * 10.0, 13.0), 4.0, star_c)
	# condition bar
	var bar := Rect2(rect.position + Vector2(6, rect.size.y - 6.0), Vector2((rect.size.x - 12.0), 3.0))
	draw_rect(bar, Color(0, 0, 0, 0.6))
	var cc := Color("60d070") if cond >= 70.0 else (Color("e0b040") if cond >= 40.0 else Color("e03030"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * cond / 100.0, bar.size.y)), cc)

## Cottage-style front: timber posts, a little shingle awning, hanging
## wisteria and flower pots, so each room reads like a cozy house.
func _room_facade(rect: Rect2, accent: Color, seed: float) -> void:
	var wood := Color("4a2e1c")
	var wood_hi := Color("7a5236")
	# timber posts
	for x in [rect.position.x + 1.0, rect.end.x - 6.0]:
		draw_rect(Rect2(x, rect.position.y + 5.0, 5.0, rect.size.y - 13.0), wood)
		draw_rect(Rect2(x, rect.position.y + 5.0, 1.0, rect.size.y - 13.0), wood_hi)
	# shingle awning under the ceiling
	var roof := Color("4a2e7a").lerp(accent, 0.22)
	var ay := rect.position.y + 5.0
	draw_rect(Rect2(rect.position.x, ay, rect.size.x, 7.0), roof.darkened(0.35))
	var sx := rect.position.x
	var i := 0
	while sx < rect.end.x:
		var w := minf(10.0, rect.end.x - sx)
		draw_rect(Rect2(sx, ay, w - 1.0, 6.0), roof if i % 2 == 0 else roof.lightened(0.08))
		draw_rect(Rect2(sx, ay, w - 1.0, 1.0), roof.lightened(0.3))
		draw_rect(Rect2(sx + 1.0, ay + 6.0, w - 3.0, 2.0), roof.darkened(0.2))
		sx += 10.0
		i += 1
	if Season.festive():
		draw_rect(Rect2(rect.position.x, ay - 2.0, rect.size.x, 3.0), Color("f4f8ff"))
		var bx := rect.position.x + 6.0
		var bi := int(seed)
		while bx < rect.end.x - 4.0:
			var on := sin(t * 3.0 + float(bi) * 1.7) > -0.3
			var bc: Color = [Color("ff4050"), Color("50ff80"), Color("ffd040"), Color("50b0ff")][bi % 4]
			var by := ay + 9.0 + sin(bx * 0.25) * 1.5
			draw_rect(Rect2(bx, by, 3.0, 3.0), bc if on else bc.darkened(0.6))
			if on:
				DarkArt.glow(self, Vector2(bx + 1.5, by + 1.5), 5.0, bc, 0.35)
			bx += 14.0
			bi += 1
	# wisteria strands
	var n := maxi(1, int(rect.size.x / 70.0))
	for k in range(n):
		if _h(int(seed) + k, 71.0) < 0.35:
			continue
		var vx := rect.position.x + 10.0 + _h(int(seed) + k, 72.0) * (rect.size.x - 20.0)
		var ln := 10.0 + _h(int(seed) + k, 73.0) * 16.0
		var sw := sin(t * 1.4 + seed + float(k)) * 1.5
		draw_line(Vector2(vx, ay + 7.0), Vector2(vx + sw, ay + 7.0 + ln), Color("2a4a3a"), 1.0)
		var yy := 3.0
		while yy < ln:
			draw_rect(Rect2(vx + sw * yy / ln - 2.0, ay + 7.0 + yy, 4.0, 3.0), Color("b07af0") if int(yy) % 2 == 0 else Color("8a5ad8"))
			yy += 4.0
	# flower pot by a post
	if _h(int(seed), 74.0) > 0.4:
		var pp := Vector2(rect.end.x - 16.0, rect.end.y - 20.0)
		draw_rect(Rect2(pp + Vector2(-4, -6), Vector2(8, 6)), Color("8a4a2a"))
		draw_rect(Rect2(pp + Vector2(-4, -6), Vector2(8, 1)), Color("b06a3a"))
		var fc: Color = [Color("ff7ab0"), Color("8ab0ff"), Color("f0f0ff"), Color("c08aff")][int(seed) % 4]
		draw_rect(Rect2(pp + Vector2(-4, -11), Vector2(3, 3)), fc)
		draw_rect(Rect2(pp + Vector2(1, -12), Vector2(3, 3)), fc.lightened(0.2))
		draw_rect(Rect2(pp + Vector2(-1, -9), Vector2(2, 3)), Color("3a8a4a"))

func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, col)

func _draw_mood(r: Dictionary, d: Dictionary, rect: Rect2) -> void:
	if String(d.get("cat", "")) == "dwelling" and float(r["happy"]) < 35.0:
		var cp := rect.position + Vector2(rect.size.x * 0.5, 38.0)
		for j in range(3):
			draw_circle(cp + Vector2(-10 + j * 10, sin(t * 2.0 + j) * 2.0), 8.0, Color(0.15, 0.12, 0.2, 0.85))
		draw_line(cp + Vector2(0, 6), cp + Vector2(-4, 16), Color("ffe060"), 2.0)
		draw_line(cp + Vector2(-4, 16), cp + Vector2(2, 16), Color("ffe060"), 2.0)
		draw_line(cp + Vector2(2, 16), cp + Vector2(-2, 26), Color("ffe060"), 2.0)

func _draw_agents(view: Rect2) -> void:
	for a in crowd.agents:
		var st := String(a["state"])
		if st == "away" or st == "ride" or st == "stairs":
			continue
		var p := Vector2(float(a["x"]), Crowd.floor_y(int(a["level"])))
		if not view.grow(60.0).has_point(p):
			continue
		var walking := st in ["walk", "to_lift", "outside", "return"] or (st == "idle" and absf(float(a["x"]) - float(a["target_x"])) > 1.0)
		Races.draw(self, String(a["race"]), p, 1.45, t, float(a["facing"]), walking, float(int(a["id"])))

func _draw_haunt(rect: Rect2, cond: float) -> void:
	var a := (40.0 - cond) / 40.0
	draw_rect(rect, Color(0.25, 0.4, 0.25, 0.22 * a + 0.08))
	# cracks
	var c0 := rect.position + Vector2(rect.size.x * 0.7, 26.0)
	draw_line(c0, c0 + Vector2(-12, 20), Color(0, 0, 0, 0.7), 2.0)
	draw_line(c0 + Vector2(-12, 20), c0 + Vector2(-6, 40), Color(0, 0, 0, 0.7), 2.0)
	draw_line(c0 + Vector2(-12, 20), c0 + Vector2(-26, 30), Color(0, 0, 0, 0.7), 1.5)
	# wandering wisp
	var wp := rect.position + Vector2(rect.size.x * (0.5 + 0.35 * sin(t * 0.9)), 50.0 + 10.0 * sin(t * 1.7))
	DarkArt.glow(self, wp, 14.0, Color("8aff9a"), 0.6)
	draw_circle(wp, 3.0, Color("d0ffd8"))

func _draw_construction(rect: Rect2, key: String) -> void:
	draw_rect(rect, Color(0.05, 0.03, 0.06, 0.55))
	_scaffold(rect)
	var prog := 0.0
	var waiting := true
	var idx := 0
	for j in Game.jobs:
		var jd: Dictionary = j
		if String(jd["kind"]) in ["room", "upgrade"] and Game.key_of(int(jd["level"]), int(jd["slot"])) == key:
			prog = 1.0 - float(jd["left"]) / maxf(0.01, float(jd["total"]))
			waiting = idx >= Game.total_workers()
			break
		idx += 1
	var bar := Rect2(rect.get_center() + Vector2(-60, 14), Vector2(120, 10))
	draw_rect(bar, Color(0, 0, 0, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * prog, bar.size.y)), Color("b070ff"))
	draw_rect(bar, Color("d8c0ff"), false, 1.0)
	var font := ThemeDB.fallback_font
	var txt := "WAITING FOR GARGOYLES" if waiting else "BUILDING %d%%" % int(prog * 100.0)
	_text(font, bar.position + Vector2(0, -6), txt, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 12, Color("e8d8ff"))
	if not waiting:
		var bp := rect.position + Vector2(rect.size.x * (0.5 + 0.3 * sin(t * 1.3)), 40.0 + sin(t * 4.0) * 6.0)
		DarkArt.builder(self, bp, 1.0, t)

func _scaffold(rect: Rect2) -> void:
	var col := Color("6a4a30")
	var x := rect.position.x + 10.0
	while x < rect.end.x:
		draw_line(Vector2(x, rect.position.y + 4.0), Vector2(x, rect.end.y), col, 3.0)
		x += 46.0
	for y in [rect.position.y + 34.0, rect.position.y + 80.0]:
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), col, 3.0)
	var x2 := rect.position.x + 10.0
	while x2 + 46.0 < rect.end.x:
		draw_line(Vector2(x2, rect.position.y + 34.0), Vector2(x2 + 46.0, rect.position.y + 80.0), col.darkened(0.3), 2.0)
		x2 += 46.0

func _draw_pending_floors() -> void:
	var idx := 0
	for j in Game.jobs:
		var jd: Dictionary = j
		var kind := String(jd["kind"])
		if kind == "floor" or kind == "crypt":
			var level := int(jd["level"])
			var lr := level_rect(level)
			var prog := 1.0 - float(jd["left"]) / maxf(0.01, float(jd["total"]))
			var waiting := idx >= Game.total_workers()
			if kind == "floor":
				var h := lr.size.y * maxf(0.08, prog)
				var built := Rect2(lr.position.x, lr.end.y - h, lr.size.x, h)
				_draw_bricks(built, Color("2a2430"))
				_scaffold(lr)
			else:
				draw_rect(lr, Color("120a0c"))
				var w := lr.size.x * maxf(0.05, prog)
				_draw_bricks(Rect2(lr.position.x, lr.position.y, w, lr.size.y), Color("1c1416"))
				draw_circle(Vector2(lr.position.x + w, lr.get_center().y), 26.0, Color("3a2a26"))
			var font := ThemeDB.fallback_font
			var txt := ("WAITING FOR GARGOYLES" if waiting else "%s %d%%" % ["BUILDING" if kind == "floor" else "DIGGING", int(prog * 100.0)])
			_text(font, lr.get_center() + Vector2(-90, 4), txt, HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color("e8d8ff"))
			if not waiting:
				DarkArt.builder(self, lr.position + Vector2(lr.size.x * (0.5 + 0.35 * sin(t * 1.1)), 30.0 + sin(t * 3.0) * 8.0), 1.1, t)
				DarkArt.builder(self, lr.position + Vector2(lr.size.x * (0.5 - 0.3 * sin(t * 0.9 + 1.0)), 50.0 + sin(t * 2.6) * 8.0), 1.0, t + 2.0)
		idx += 1

func _roof_level() -> int:
	var lvl := Game.top + 1
	for j in Game.jobs:
		if String(j["kind"]) == "floor":
			lvl = maxi(lvl, int(j["level"]) + 1)
	return lvl

func _draw_roof() -> void:
	var lvl := _roof_level()
	var base_y := -float(lvl) * FLOOR_H
	var x0 := SHAFT_X - 14.0
	var x1 := ROOMS_X + TOWER_W + 14.0
	var col := Color("3a3660")
	var col2 := Color("4a2a7a")
	# battlement
	draw_rect(Rect2(x0, base_y - 14.0, x1 - x0, 14.0), col2)
	var x := x0
	while x < x1:
		draw_rect(Rect2(x, base_y - 26.0, 16.0, 12.0), col2)
		x += 30.0
	# three gothic spires
	var centers := [x0 + 70.0, (x0 + x1) * 0.5, x1 - 70.0]
	var heights := [150.0, 240.0, 150.0]
	for i in range(3):
		var cx: float = centers[i]
		var h: float = heights[i]
		var w := 46.0 if i == 1 else 34.0
		draw_rect(Rect2(cx - w * 0.5, base_y - 26.0 - h * 0.35, w, h * 0.35), col)
		var ra := Vector2(cx - w * 0.5 - 6.0, base_y - 26.0 - h * 0.35)
		var rb := Vector2(cx, base_y - 26.0 - h)
		var rc := Vector2(cx + w * 0.5 + 6.0, base_y - 26.0 - h * 0.35)
		draw_colored_polygon(PackedVector2Array([ra, rb, rc]), col2)
		draw_colored_polygon(PackedVector2Array([ra, rb, Vector2(cx - 2.0, ra.y)]), Color("6a42a8"))
		for k in range(1, 6):
			var fk := float(k) / 6.0
			var ya := lerpf(rb.y, ra.y, fk)
			var half := (rc.x - ra.x) * 0.5 * fk
			draw_line(Vector2(cx - half, ya), Vector2(cx + half, ya), Color("2a1650"), 1.0)
		var win := Vector2(cx, base_y - 26.0 - h * 0.2)
		var f := 0.6 + 0.4 * sin(t * 1.5 + float(i))
		DarkArt.glow(self, win, 22.0, Color("ffc060"), 0.35 * f)
		draw_rect(Rect2(win + Vector2(-5, -8), Vector2(10, 16)), Color(1.0, 0.82, 0.45, 0.7 * f + 0.3))
		draw_circle(win + Vector2(0, -8), 5.0, Color(1.0, 0.82, 0.45, 0.7 * f + 0.3))
		draw_line(win + Vector2(0, -12), win + Vector2(0, 8), Color("3a2a22"), 1.0)
		# flag
		var tip := Vector2(cx, base_y - 26.0 - h)
		draw_line(tip, tip + Vector2(0, -24), DarkArt.IRON, 2.0)
		var sway := sin(t * 2.0 + float(i)) * 4.0
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -24), tip + Vector2(22, -20 + sway), tip + Vector2(0, -14)]), Color("9a4ae0"))
	if Season.festive():
		draw_rect(Rect2(x0 - 2.0, base_y - 30.0, x1 - x0 + 4.0, 4.0), Color("f4f8ff"))
		for i in range(3):
			var scx: float = centers[i]
			var sh: float = heights[i]
			var sw := 46.0 if i == 1 else 34.0
			var tip2 := Vector2(scx, base_y - 26.0 - sh)
			draw_colored_polygon(PackedVector2Array([tip2, tip2 + Vector2(-(sw * 0.5 + 6.0) * 0.35, sh * 0.65 * 0.35), tip2 + Vector2((sw * 0.5 + 6.0) * 0.35, sh * 0.65 * 0.35)]), Color("f4f8ff"))
		# string lights along the battlement
		var lx := x0 + 6.0
		var li := 0
		while lx < x1:
			var on := sin(t * 3.0 + float(li) * 1.3) > -0.3
			var lc: Color = [Color("ff4050"), Color("50ff80"), Color("ffd040"), Color("50b0ff")][li % 4]
			var ly := base_y - 8.0 + absf(sin(float(li) * 0.9)) * 3.0
			draw_rect(Rect2(lx, ly, 3.0, 3.0), lc if on else lc.darkened(0.6))
			if on:
				DarkArt.glow(self, Vector2(lx + 1.5, ly + 1.5), 6.0, lc, 0.4)
			lx += 12.0
			li += 1
	# wisteria hanging from the battlement
	var vx := x0 + 20.0
	var vi := 0
	while vx < x1 - 10.0:
		var len := 18.0 + _h(vi, 61.0) * 36.0
		var sw := sin(t * 1.5 + float(vi)) * 2.0
		draw_line(Vector2(vx, base_y), Vector2(vx + sw, base_y + len), Color("2a4a3a"), 2.0)
		var yy := 6.0
		while yy < len:
			var pc := Color("b07af0") if int(yy) % 3 == 0 else Color("8a5ad8")
			draw_rect(Rect2(vx + sw * yy / len - 3.0, base_y + yy, 6.0, 4.0), pc)
			yy += 6.0
		vx += 26.0 + _h(vi, 62.0) * 40.0
		vi += 1
	var font := ThemeDB.fallback_font
	_text(font, Vector2(x0, base_y - 300.0), "Tap the sky to raise a new floor", HORIZONTAL_ALIGNMENT_CENTER, x1 - x0, 14, Color(1, 1, 1, 0.35 + 0.15 * sin(t * 2.0)))

func _draw_lift() -> void:
	var y_top := -float(Game.top + 1) * FLOOR_H
	var y_bot := -float(Game.bottom) * FLOOR_H
	var shaft := Rect2(SHAFT_X, y_top, SHAFT_W, y_bot - y_top)
	draw_rect(shaft, Color("0e0a12"))
	draw_line(Vector2(SHAFT_X + 6.0, y_top), Vector2(SHAFT_X + 6.0, y_bot), DarkArt.BONE.darkened(0.4), 2.0)
	draw_line(Vector2(SHAFT_X + SHAFT_W - 6.0, y_top), Vector2(SHAFT_X + SHAFT_W - 6.0, y_bot), DarkArt.BONE.darkened(0.4), 2.0)
	for level in range(Game.bottom, Game.top + 1):
		var fy := -float(level) * FLOOR_H
		draw_rect(Rect2(SHAFT_X, fy - 6.0, SHAFT_W, 6.0), Color("1c1820"))
		# call lamp: lit when someone waits on this floor
		var lit := crowd.waiting_count(level) > 0
		draw_rect(Rect2(SHAFT_X + SHAFT_W + 2.0, fy - 46.0, 6.0, 6.0), Color("ff9040") if lit else Color("3a2a30"))
	var lift: Dictionary = crowd.lift
	var pos := float(lift["pos"])
	var car_y := -pos * FLOOR_H - 8.0
	var car := Rect2(SHAFT_X + 6.0, car_y - 74.0, SHAFT_W - 12.0, 74.0)
	draw_line(Vector2(SHAFT_X + SHAFT_W * 0.5, y_top), car.position + Vector2(car.size.x * 0.5, 0), DarkArt.IRON, 1.5)
	draw_rect(car, Color("3a2e2a"))
	draw_rect(car.grow(-3.0), Color("1a1012"))
	DarkArt.glow(self, car.get_center(), 18.0, Color("ffb060"), 0.25)
	var riders: Array = lift["riders"]
	var i := 0
	for id in riders:
		var a := crowd._agent_by_id(int(id))
		if a.is_empty():
			continue
		var px := car.position.x + 10.0 + float(i % 4) * 9.0
		Races.draw(self, String(a["race"]), Vector2(px, car.end.y - 3.0), 1.05, t, 1.0, false, float(int(a["id"])))
		i += 1
	# doors slide open while stopped
	var open := clampf(float(lift["door"]) / 0.3, 0.0, 1.0) if float(lift["door"]) > 0.0 else 0.0
	var half := car.size.x * 0.5 * (1.0 - open * 0.85)
	draw_rect(Rect2(car.position, Vector2(half, car.size.y)), Color(0.35, 0.28, 0.25, 0.85))
	draw_rect(Rect2(car.end.x - half, car.position.y, half, car.size.y), Color(0.35, 0.28, 0.25, 0.85))
	draw_rect(car, DarkArt.BONE.darkened(0.2), false, 2.0)
	for k in range(Game.lift_level):
		_star(car.position + Vector2(8.0 + k * 8.0, -6.0), 3.0, Color("ffcc40"))

func _draw_tower_frame() -> void:
	var y_top := -float(Game.top + 1) * FLOOR_H
	var y_bot := -float(Game.bottom) * FLOOR_H
	var x0 := SHAFT_X - WALL
	var x1 := ROOMS_X + TOWER_W
	var col := Color("3a3660")
	draw_rect(Rect2(x0, y_top, WALL, y_bot - y_top), col)
	draw_rect(Rect2(x0, y_top, 2.0, y_bot - y_top), Color("6a62a0"))
	draw_rect(Rect2(x1, y_top, WALL, -FLOOR_H - y_top + 30.0), col)
	draw_rect(Rect2(x1, 0.0, WALL, y_bot), col)
	draw_rect(Rect2(SHAFT_X + SHAFT_W, y_top, ROOMS_X - SHAFT_X - SHAFT_W, y_bot - y_top), col)
	# buttresses every few floors
	for level in range(Game.bottom, Game.top + 1):
		if level <= 0:
			continue
		var fy := -float(level) * FLOOR_H
		draw_colored_polygon(PackedVector2Array([Vector2(x1 + WALL, fy), Vector2(x1 + WALL + 12.0, fy - 10.0), Vector2(x1 + WALL + 12.0, fy - FLOOR_H + 20.0), Vector2(x1 + WALL, fy - FLOOR_H + 10.0)]), Color("2e2a50"))
		draw_colored_polygon(PackedVector2Array([Vector2(x0, fy), Vector2(x0 - 12.0, fy - 10.0), Vector2(x0 - 12.0, fy - FLOOR_H + 20.0), Vector2(x0, fy - FLOOR_H + 10.0)]), Color("4a4478"))
		if level % 2 == 1:
			var lp := Vector2(x1 + WALL + 14.0, fy - FLOOR_H * 0.55)
			draw_rect(Rect2(lp + Vector2(-4, -6), Vector2(8, 10)), Color("1a1830"))
			draw_rect(Rect2(lp + Vector2(-2, -4), Vector2(4, 6)), Color("ffd070"))
			DarkArt.glow(self, lp, 16.0, Color("ffb040"), 0.5 * DarkArt.flicker(t, float(level)))
	# underground rock edge
	draw_rect(Rect2(x0 - 4.0, 0.0, x1 + WALL - x0 + 8.0, 4.0), Color("3a2a26"))

## Falling snow (screen-fixed field so it covers any zoom).
func _draw_snowfall(view: Rect2) -> void:
	var sc := view.size.x / 720.0
	for i in range(90):
		var sp := 20.0 + _h(i, 101.0) * 30.0
		var x := fmod(_h(i, 102.0) * 760.0 + sin(t * 0.8 + float(i)) * 18.0 + t * 6.0, 760.0) - 20.0
		var y := fmod(_h(i, 103.0) * 1400.0 + t * sp, 1400.0) - 60.0
		var size := 1.5 + _h(i, 104.0) * 2.0
		var wp := view.position + Vector2(x, y) * sc
		draw_rect(Rect2(wp, Vector2(size, size) * sc), Color(1, 1, 1, 0.55 + 0.35 * _h(i, 105.0)))

## Christmas decorations around the tower base and gate.
func _draw_festive_ground(view: Rect2) -> void:
	var gy := 0.0
	if view.end.y < gy - 200.0:
		return
	# snow blanket over the grass
	draw_rect(Rect2(view.position.x - 10.0, gy - 10.0, view.size.x + 20.0, 6.0), Color("e8f0ff"))
	var x := floorf(view.position.x / 12.0) * 12.0
	while x < view.end.x:
		var hh := 2.0 + _h(int(x / 12.0), 111.0) * 4.0
		draw_rect(Rect2(x, gy - 10.0 - hh, 12.0, hh), Color("f4f8ff"))
		draw_rect(Rect2(x, gy - 10.0 - hh, 12.0, 1.0), Color.WHITE)
		x += 12.0
	draw_rect(Rect2(view.position.x - 10.0, gy - 4.0, view.size.x + 20.0, 2.0), Color("a8b8e0"))
	# christmas tree beside the gate road
	var tp := Vector2(GATE_X + 100.0, gy - 8.0)
	draw_rect(Rect2(tp + Vector2(-5, -12), Vector2(10, 12)), Color("5a3a22"))
	for k in range(4):
		var w := 46.0 - float(k) * 10.0
		var y0 := tp.y - 10.0 - float(k) * 26.0
		var tri := PackedVector2Array([Vector2(tp.x - w, y0), Vector2(tp.x, y0 - 40.0), Vector2(tp.x + w, y0)])
		draw_colored_polygon(tri, Color("1e5a3a"))
		draw_colored_polygon(PackedVector2Array([Vector2(tp.x - w, y0), Vector2(tp.x, y0 - 40.0), Vector2(tp.x - w * 0.3, y0)]), Color("2a7a4a"))
		draw_rect(Rect2(tp.x - w, y0 - 3.0, w * 2.0, 3.0), Color("f4f8ff"))
		for b in range(5):
			var bx := tp.x - w * 0.8 + float(b) * w * 0.4
			var by := y0 - 6.0 - float(b % 2) * 6.0
			var bc: Color = [Color("ff4050"), Color("ffd040"), Color("50b0ff"), Color("ff80d0"), Color("50ff90")][(b + k) % 5]
			var on := sin(t * 4.0 + float(b * 3 + k)) > -0.4
			draw_rect(Rect2(bx - 2.0, by - 2.0, 4.0, 4.0), bc if on else bc.darkened(0.5))
			if on:
				DarkArt.glow(self, Vector2(bx, by), 7.0, bc, 0.4)
	var star_p := Vector2(tp.x, tp.y - 10.0 - 3.0 * 26.0 - 42.0)
	DarkArt.glow(self, star_p, 24.0, Color("ffe060"), 0.5 + 0.2 * sin(t * 3.0))
	_star(star_p, 8.0, Color("ffe060"))
	# presents
	var gifts := [[-30.0, Color("c02838"), Color("ffd040")], [24.0, Color("2a6ac0"), Color("f0f0ff")], [40.0, Color("3a9a4a"), Color("ff4050")]]
	for g in gifts:
		var gp := tp + Vector2(float(g[0]), -8.0)
		draw_rect(Rect2(gp + Vector2(-8, -12), Vector2(16, 12)), g[1])
		draw_rect(Rect2(gp + Vector2(-8, -12), Vector2(16, 2)), (g[1] as Color).lightened(0.25))
		draw_rect(Rect2(gp + Vector2(-1.5, -12), Vector2(3, 12)), g[2])
		draw_rect(Rect2(gp + Vector2(-5, -16), Vector2(4, 4)), g[2])
		draw_rect(Rect2(gp + Vector2(1, -16), Vector2(4, 4)), g[2])
	# wreath on the gate
	var wc := Vector2(GATE_X - 35.0, -FLOOR_H * 0.0 - 8.0 - 118.0)
	draw_arc(wc, 11.0, 0.0, TAU, 16, Color("1e6a3a"), 6.0)
	for k in range(6):
		var ang := float(k) / 6.0 * TAU
		draw_rect(Rect2(wc + Vector2(cos(ang), sin(ang)) * 11.0 - Vector2(1.5, 1.5), Vector2(3, 3)), Color("ff4050"))
	draw_rect(Rect2(wc + Vector2(-4, 8), Vector2(8, 5)), Color("d02030"))
	# snowman by the fence
	var sm := Vector2(-150.0, gy - 10.0)
	draw_circle(sm + Vector2(0, -10), 11.0, Color("f4f8ff"))
	draw_circle(sm + Vector2(0, -27), 8.0, Color("f4f8ff"))
	draw_arc(sm + Vector2(0, -10), 11.0, PI * 0.2, PI * 0.8, 6, Color("a8b8e0"), 2.0)
	draw_rect(Rect2(sm + Vector2(-2, -30), Vector2(2, 2)), Color("1a1a2a"))
	draw_rect(Rect2(sm + Vector2(3, -30), Vector2(2, 2)), Color("1a1a2a"))
	draw_colored_polygon(PackedVector2Array([sm + Vector2(1, -27), sm + Vector2(9, -26), sm + Vector2(1, -25)]), Color("ff8020"))
	draw_rect(Rect2(sm + Vector2(-8, -36), Vector2(16, 3)), Color("1a1a2a"))
	draw_rect(Rect2(sm + Vector2(-5, -45), Vector2(10, 9)), Color("1a1a2a"))
	draw_rect(Rect2(sm + Vector2(-8, -21), Vector2(16, 3)), Color("c02838"))

func _draw_fog(view: Rect2) -> void:
	for f in _fog:
		var v: Vector3 = f
		var x := fmod(v.x + t * (6.0 + v.z * 0.05), 1000.0) - 140.0
		var p := Vector2(x, v.y)
		if p.y > view.position.y - 100.0 and p.y < view.end.y + 100.0:
			draw_circle(p, v.z * 0.8, Color(0.6, 0.5, 0.65, 0.035))

func _draw_bats(view: Rect2) -> void:
	for i in range(5):
		var speed := 40.0 + float(i) * 13.0
		var x := fmod(t * speed + float(i) * 300.0, 1100.0) - 200.0
		var y := view.position.y + 160.0 + float(i) * 60.0 + sin(t * 2.0 + float(i)) * 20.0
		if y < -20.0:
			DarkArt.bat(self, Vector2(x, y), 1.2, t + float(i))

func _draw_selection() -> void:
	if selected.x == 9999:
		return
	var k := Game.occupant(selected.x, selected.y)
	var rect := slot_rect(selected.x, selected.y)
	if k != "":
		var r: Dictionary = Game.rooms[k]
		rect = slot_rect(int(r["level"]), int(r["slot"]), Game.room_width(String(r["id"])))
	var a := 0.6 + 0.4 * sin(t * 5.0)
	draw_rect(rect.grow(-2.0), Color(0.85, 0.6, 1.0, a), false, 3.0)

func clear_selection() -> void:
	selected = Vector2i(9999, -1)
