extends Node2D
## Draws the Dark Tower cross-section (sky, crypts, floors, rooms, lift,
## residents, weather) and turns taps into slot selections.

signal slot_tapped(level: int, slot: int)
signal lift_tapped
signal sky_tapped
signal crypt_dig_tapped
signal agent_tapped(agent_id: int)

const FLOOR_H := 130.0
const SLOT_W := 93.0
## Left wing of 3 units (rental home), lift, right wing of 9 units (1:3).
const WING_SLOTS := 3
const WING_W := SLOT_W * 3.0
const LIFT_GAP := 80.0
const TOWER_W := SLOT_W * 12.0 + LIFT_GAP
const GATE_X := ROOMS_X + TOWER_W
const MIN_SCALE := 0.35
const MAX_SCALE := 1.8
const ROOMS_X := 40.0
const SHAFT_W := 64.0
const SHAFT_X := ROOMS_X + WING_W + (LIFT_GAP - SHAFT_W) * 0.5
const RIGHT_X := ROOMS_X + WING_W + LIFT_GAP
const LEFT_EDGE := ROOMS_X - 16.0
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
const CROWD_STEP := 1.0 / 30.0
var _crowd_acc: float = 0.0

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 666
	for i in range(140):
		_stars.append(Vector3(rng.randf_range(-200.0, 920.0), rng.randf_range(0.0, 1.0), rng.randf_range(0.5, 2.0)))
	for i in range(18):
		_fog.append(Vector3(rng.randf_range(-100.0, 820.0), rng.randf_range(-30.0, 10.0), rng.randf_range(40.0, 110.0)))
	cam.position = Vector2(360.0, -FLOOR_H * 1.2)
	crowd.rooms_x = ROOMS_X
	crowd.tower_w = TOWER_W
	crowd.lift_wait_x = SHAFT_X - 14.0
	crowd.shaft_l = ROOMS_X + WING_W
	crowd.balcony_x = ROOMS_X - WALL - 26.0
	crowd.shaft_r = RIGHT_X
	crowd.slot_w = SLOT_W
	crowd.lift_gap = LIFT_GAP
	crowd.wing_slots = WING_SLOTS

func _process(delta: float) -> void:
	t += delta
	# Characters move in fixed 1/30 s steps so their behaviour is the same
	# at any frame rate (slow frames no longer change walking or the lift).
	_crowd_acc = minf(_crowd_acc + delta, 0.2)
	while _crowd_acc >= CROWD_STEP:
		_crowd_acc -= CROWD_STEP
		crowd.update(CROWD_STEP)
	_clamp_camera()
	queue_redraw()

# ------------------------------------------------------------------ geometry
static func level_rect(level: int) -> Rect2:
	return Rect2(ROOMS_X, -float(level + 1) * FLOOR_H, TOWER_W, FLOOR_H)

static func slot_rect(level: int, slot: int, width: int = 1) -> Rect2:
	return Rect2(slot_x(slot), -float(level + 1) * FLOOR_H, SLOT_W * float(width), FLOOR_H)

static func slot_x(slot: int) -> float:
	return ROOMS_X + float(slot) * SLOT_W + (LIFT_GAP if slot >= WING_SLOTS else 0.0)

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
	# a character with a request ("!") takes the tap first
	var oa := crowd.offer_agent()
	if not oa.is_empty() and String(oa["state"]) not in ["ride", "stairs", "away", "sleep"]:
		var ap := Vector2(float(oa["x"]), Crowd.floor_y(int(oa["level"])))
		if absf(world.x - ap.x) < 26.0 and world.y < ap.y + 8.0 and world.y > ap.y - 78.0:
			agent_tapped.emit(int(oa["id"]))
			return
	if world.x >= SHAFT_X and world.x < SHAFT_X + SHAFT_W and Game.floor_exists(level):
		lift_tapped.emit()
		return
	if world.x < ROOMS_X or world.x >= ROOMS_X + TOWER_W:
		return
	var slot := int((world.x - ROOMS_X) / SLOT_W)
	if world.x >= ROOMS_X + WING_W:
		if world.x < RIGHT_X:
			return
		slot = WING_SLOTS + int((world.x - RIGHT_X) / SLOT_W)
	var plus_up := Vector2(ROOMS_X + TOWER_W * 0.5, -float(Game.top + 1) * FLOOR_H - 40.0)
	var plus_down := Vector2(ROOMS_X + TOWER_W * 0.5, float(-Game.bottom) * FLOOR_H + 40.0)
	if level > Game.top:
		if world.distance_to(plus_up) < 32.0:
			sky_tapped.emit()
		return
	if level < Game.bottom:
		if world.distance_to(plus_down) < 32.0:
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
	_draw_ghost_train(view)
	_draw_agents(view)
	_draw_fog(view)
	_draw_bats(view)
	if Season.festive():
		_draw_snowfall(view)
	if Season.new_year():
		_draw_fireworks(view)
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
			x += 6.0
			var y := base_y + sin(wx * 0.006 + t * 0.25 + float(band)) * 34.0 + sin(wx * 0.017 - t * 0.4) * 10.0
			var hgt := 50.0 + 30.0 * sin(wx * 0.011 + t * 0.3 + float(band) * 2.0)
			var c: Color = cols[band]
			var pulse := 0.5 + 0.5 * sin(wx * 0.02 + t * 0.8 + float(band))
			draw_rect(Rect2(x - 12.0, y, 12.0, hgt), Color(c.r, c.g, c.b, 0.07 * a * (0.5 + pulse)))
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

const BG_LAYERS := {
	"mountains": [preload("res://art/bg/mountains.png"), preload("res://art/bg/mountains_snow.png")],
	"town": [preload("res://art/bg/town.png"), preload("res://art/bg/town_snow.png")],
	"forest_far": [preload("res://art/bg/forest_far.png"), preload("res://art/bg/forest_far_snow.png")],
	"forest_near": [preload("res://art/bg/forest_near.png"), preload("res://art/bg/forest_near_snow.png")],
	"hills": [preload("res://art/bg/hills.png"), preload("res://art/bg/hills_snow.png")],
}

## One pre-rendered pixel-art layer, tiled sideways with parallax.
## bottom = world y of the layer's lowest row (before parallax).
func _bg_layer(view: Rect2, name: String, par: float, bottom: float, day: float) -> void:
	var tex: Texture2D = BG_LAYERS[name][1 if Season.festive() else 0]
	var o := _layer_origin(par)
	var tw := float(tex.get_width()) * 2.0
	var th := float(tex.get_height()) * 2.0
	var y0 := o.y + bottom - th
	if y0 > view.end.y or y0 + th < view.position.y:
		return
	var x0 := floorf((view.position.x - o.x) / tw) * tw + o.x
	var tint := Color.WHITE.lerp(Color("c8b0e0"), day * 0.6)
	draw_texture_rect(tex, Rect2(x0, y0, view.end.x - x0 + tw, th), true, tint)

func _draw_world(view: Rect2, day: float) -> void:
	_bg_layer(view, "mountains", 0.08, 10.0, day)
	_layer_dragon(view)
	_bg_layer(view, "town", 0.22, 60.0, day)
	_bg_layer(view, "forest_far", 0.32, 40.0, day)
	_layer_wisps(view)
	_bg_layer(view, "forest_near", 0.45, 46.0, day)
	_bg_layer(view, "hills", 0.65, 44.0, day)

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
		if side < 0.5 and (rx < LEFT_EDGE - 10.0 or rx > ROOMS_X + TOWER_W + 20.0):
			draw_circle(Vector2(rx, y), rr, Color("2a2238"))
			draw_circle(Vector2(rx - rr * 0.3, y - rr * 0.3), rr * 0.45, Color("4a3e5a"))
			if rr > 11.0:
				draw_rect(Rect2(Vector2(rx + rr * 0.2, y - 2.0), Vector2(3, 3)), Color(0.5, 1.0, 0.9, 0.5 + 0.3 * sin(t * 2.0 + rx)))
		var bx := rng.randf_range(x0, x1)
		if bx < LEFT_EDGE - 20.0 or bx > ROOMS_X + TOWER_W + 30.0:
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
		if hv > 0.86 and (gxx < LEFT_EDGE - 16.0 or gxx > GATE_X + 8.0):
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
	for fx in range(-300, int(LEFT_EDGE) - 30, 18):
		draw_rect(Rect2(float(fx), gy - 26.0, 4.0, 20.0), Color("3a2a22"))
		draw_rect(Rect2(float(fx), gy - 27.0, 4.0, 2.0), Color("6a4a36"))
	draw_rect(Rect2(-300.0, gy - 22.0, LEFT_EDGE - 30.0 + 300.0, 3.0), Color("4a3428"))
	draw_rect(Rect2(-300.0, gy - 14.0, LEFT_EDGE - 30.0 + 300.0, 3.0), Color("4a3428"))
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

## Bricks come from one grey tile texture, tinted per room and repeated:
## one draw call per wall instead of hundreds of rectangles each frame.
static var _brick_tex: ImageTexture
static var _shingle_tex: ImageTexture

static func _make_tiles() -> void:
	if _brick_tex != null:
		return
	# a large brick sheet so the pattern never looks repeated: shade varies
	# per brick, with chipped corners, cracks and a little moss
	var tw := 240
	var th := 128
	var img := Image.create(tw, th, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for row in range(th / 16):
		var off := 0 if row % 2 == 0 else 15
		for bx in range(-1, tw / 30 + 1):
			var x0 := bx * 30 + off
			var base := rng.randf_range(0.74, 0.92)
			var mossy := rng.randf() < 0.08
			var cracked := rng.randf() < 0.12
			for y in range(row * 16, row * 16 + 16):
				for x in range(x0, x0 + 30):
					var xx := posmod(x, tw)
					var ly := y - row * 16
					var lx := x - x0
					var g := base
					if ly == 0 or lx == 0:
						g = 0.56
					elif ly == 1 or lx == 1:
						g = minf(1.0, base + 0.12)
					elif ly == 15 or lx == 29:
						g = base - 0.1
					elif (lx + ly * 3) % 7 == 0 and rng.randf() < 0.3:
						g = base - 0.04
					if (lx <= 2 and ly <= 2) and rng.randf() < 0.4:
						g = 0.6
					var c := Color(g, g, g)
					if cracked and lx == 10 + ly / 3 and ly > 3:
						c = Color(0.55, 0.55, 0.58)
					if mossy and ly >= 11 and rng.randf() < 0.55:
						c = Color(0.55, 0.78, 0.6)
					img.set_pixel(xx, y, c)
	_brick_tex = ImageTexture.create_from_image(img)
	var sh := Image.create(10, 9, false, Image.FORMAT_RGBA8)
	for y in range(9):
		for x in range(10):
			var g2 := 0.86
			if x == 9:
				g2 = 0.55
			elif y == 0:
				g2 = 1.0
			elif y >= 6:
				g2 = 0.62
			sh.set_pixel(x, y, Color(g2, g2, g2))
	_shingle_tex = ImageTexture.create_from_image(sh)

func _draw_bricks(r: Rect2, base: Color) -> void:
	_make_tiles()
	draw_texture_rect(_brick_tex, r, true, Color(minf(base.r * 1.18, 1.0), minf(base.g * 1.18, 1.0), minf(base.b * 1.18, 1.0)))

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
		if s == WING_SLOTS:
			continue
		var x := slot_x(s)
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
	var is_home := String(d.get("cat", "")) == "dwelling"
	for pr in props:
		var arr: Array = pr
		if is_home and String(arr[0]) in ["bed", "coffin", "ghost"]:
			continue
		var px := rect.position.x + float(arr[1]) * rect.size.x
		var py_frac := float(arr[2])
		var py := floor_p.y - (1.0 - py_frac) * (rect.size.y - 8.0)
		var prop_scale := scale * (1.0 + 0.06 * float(mini(int(r["lvl"]), 5) - 1))
		DarkArt.prop(self, String(arr[0]), Vector2(px, py), prop_scale, t, accent, seed)
		seed += 1.7
	if is_home and Game.is_finished(r):
		_draw_beds(rect, d, accent)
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
	_make_tiles()
	draw_texture_rect(_shingle_tex, Rect2(rect.position.x, ay, rect.size.x, 9.0), true, roof.lightened(0.15))
	if Season.festive():
		draw_rect(Rect2(rect.position.x, ay - 2.0, rect.size.x, 3.0), Color("f4f8ff"))
		var bx := rect.position.x + 6.0
		var bi := int(seed)
		while bx < rect.end.x - 4.0:
			var on := sin(t * 3.0 + float(bi) * 1.7) > -0.3
			var bc: Color = [Color("ff4050"), Color("50ff80"), Color("ffd040"), Color("50b0ff")][bi % 4]
			var by := ay + 9.0 + sin(bx * 0.25) * 1.5
			if on:
				draw_rect(Rect2(bx - 1.5, by - 1.5, 6.0, 6.0), Color(bc.r, bc.g, bc.b, 0.3))
			draw_rect(Rect2(bx, by, 3.0, 3.0), bc if on else bc.darkened(0.6))
			bx += 14.0
			bi += 1
	if Season.festive():
		_room_festive(rect, seed)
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

## Christmas / New Year touches inside each room: wreath, stockings, a
## little tree in the corner; balloons and a banner at New Year.
func _room_festive(rect: Rect2, seed: float) -> void:
	var fy := rect.end.y - 20.0
	# wreath on the back wall
	var wc := Vector2(rect.position.x + rect.size.x * (0.3 if rect.size.x > SLOT_W * 1.5 else 0.5), rect.position.y + 40.0)
	draw_arc(wc, 7.0, 0.0, TAU, 12, Color("1e6a3a"), 4.0)
	draw_rect(Rect2(wc + Vector2(-3, 5), Vector2(6, 4)), Color("d02030"))
	for k in range(4):
		var ang := float(k) / 4.0 * TAU + 0.4
		draw_rect(Rect2(wc + Vector2(cos(ang), sin(ang)) * 7.0 - Vector2(1, 1), Vector2(2, 2)), Color("ff4050"))
	# stockings under the awning
	var n := clampi(int(rect.size.x / 70.0), 1, 3)
	for k in range(n):
		var sx := rect.position.x + rect.size.x * (float(k) + 0.6) / float(n + 0.4)
		var sy := rect.position.y + 16.0
		var sc: Color = [Color("d02030"), Color("2a8a4a"), Color("d02030")][k % 3]
		draw_rect(Rect2(sx, sy, 5.0, 8.0), sc)
		draw_rect(Rect2(sx, sy + 6.0, 8.0, 4.0), sc)
		draw_rect(Rect2(sx, sy, 5.0, 2.0), Color("f4f8ff"))
	# small tree in the corner (wide rooms only)
	if rect.size.x > SLOT_W * 1.5:
		var tp := Vector2(rect.end.x - 24.0, fy)
		draw_rect(Rect2(tp + Vector2(-2, -4), Vector2(4, 4)), Color("5a3a22"))
		for k in range(3):
			var w := 10.0 - float(k) * 3.0
			var y0 := tp.y - 4.0 - float(k) * 7.0
			draw_colored_polygon(PackedVector2Array([Vector2(tp.x - w, y0), Vector2(tp.x, y0 - 10.0), Vector2(tp.x + w, y0)]), Color("1e6a3a"))
		for k in range(4):
			var on := sin(t * 4.0 + float(k) + seed) > -0.3
			var bc: Color = [Color("ff4050"), Color("ffd040"), Color("50b0ff"), Color("ff80d0")][k]
			draw_rect(Rect2(tp + Vector2(-6 + k * 4, -8 - (k % 2) * 7), Vector2(2, 2)), bc if on else bc.darkened(0.5))
		draw_rect(Rect2(tp + Vector2(-1.5, -27), Vector2(3, 3)), Color("ffe060"))
	if Season.new_year():
		# balloons and a little banner
		for k in range(2):
			var bxp := rect.position.x + 14.0 + float(k) * 10.0
			var byp := rect.position.y + 36.0 + sin(t * 1.5 + seed + float(k)) * 2.0
			var bcol: Color = [Color("ffd84a"), Color("c080ff")][k]
			draw_line(Vector2(bxp, byp + 6.0), Vector2(bxp + 2.0, fy), Color(1, 1, 1, 0.4), 1.0)
			draw_circle(Vector2(bxp, byp), 5.0, bcol)
			draw_rect(Rect2(bxp - 2.0, byp - 3.0, 2.0, 2.0), Color(1, 1, 1, 0.7))
		if rect.size.x > SLOT_W * 1.5:
			var yr := str(Season.new_year_number())
			var bx := rect.get_center().x - float(yr.length()) * 5.0
			for i in range(yr.length()):
				var fc := Rect2(bx + float(i) * 10.0, rect.position.y + 20.0, 8.0, 9.0)
				draw_rect(fc, Color("ffd84a") if i % 2 == 0 else Color("c080ff"))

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
		if st == "sleep":
			_draw_sleeper(a, p)
			continue
		var walking := st in ["walk", "to_lift", "outside", "return", "to_bed"] or (st == "idle" and absf(float(a["x"]) - float(a["target_x"])) > 1.0)
		Races.draw(self, String(a["race"]), p, 1.45, t, float(a["facing"]), walking, float(int(a["id"])))
		if bool(a.get("offer", false)):
			_draw_offer_mark(p + Vector2(0, -62))
		elif a.has("emote"):
			_draw_emote(p + Vector2(10, -58), String(a["emote"]), float(a.get("emote_t", 1.0)))

## One bed per tenant, at the same spots the crowd uses (Crowd.bed_x).
func _bed_x(rect: Rect2, k: int, n: int) -> float:
	var x0 := rect.position.x + 12.0
	var x1 := rect.end.x - 12.0
	return x0 + (x1 - x0) * (float(k) + 0.5) / float(n)

## How tenants sleep depends on the kind of home.
const SLEEP_STYLES := {
	"cultist_cell": "straw", "witch_loft": "hammock", "vampire_crypt": "coffin",
	"necro_study": "slab", "wraith_hall": "float", "lich_penthouse": "canopy",
}

static func sleep_style(d: Dictionary) -> String:
	return String(SLEEP_STYLES.get(String(d.get("base", d.get("id", ""))), "bed"))

func _draw_beds(rect: Rect2, d: Dictionary, accent: Color) -> void:
	var n := Crowd.beds_for(d)
	var fy := rect.end.y - 8.0
	var style := sleep_style(d)
	for k in range(n):
		var bx := _bed_x(rect, k, n)
		match style:
			"coffin":
				# an upright coffin standing against the wall
				var c := PackedVector2Array([Vector2(bx - 8, fy), Vector2(bx - 13, fy - 30), Vector2(bx - 8, fy - 44), Vector2(bx + 8, fy - 44), Vector2(bx + 13, fy - 30), Vector2(bx + 8, fy)])
				draw_colored_polygon(c, Color("1a0a0c"))
				draw_polyline(PackedVector2Array(Array(c) + [c[0]]), Color("0c0810"), 2.0)
				var inner := PackedVector2Array([Vector2(bx - 6, fy - 2), Vector2(bx - 10, fy - 30), Vector2(bx - 6, fy - 41), Vector2(bx + 6, fy - 41), Vector2(bx + 10, fy - 30), Vector2(bx + 6, fy - 2)])
				draw_colored_polygon(inner, Color("6a0a18"))
			"hammock":
				for px in [bx - 22.0, bx + 22.0]:
					draw_rect(Rect2(px - 1.5, fy - 34.0, 3.0, 34.0), Color("4a2e1c"))
					draw_rect(Rect2(px - 1.5, fy - 34.0, 3.0, 2.0), Color("8a5e3a"))
			"slab":
				draw_rect(Rect2(bx - 21.0, fy - 12.0, 42.0, 12.0).grow(1.0), Color("0c0810"))
				draw_rect(Rect2(bx - 21.0, fy - 12.0, 42.0, 12.0), Color("5a566a"))
				draw_rect(Rect2(bx - 21.0, fy - 12.0, 42.0, 2.0), Color("8a86a0"))
				draw_rect(Rect2(bx - 4.0, fy - 8.0, 8.0, 4.0), Color("3a3648"))
				DarkArt.glow(self, Vector2(bx, fy - 8.0), 22.0, Color("7affd0"), 0.25)
			"float":
				DarkArt.glow(self, Vector2(bx, fy - 26.0), 24.0, Color("b9d6ff"), 0.3)
			"straw":
				draw_rect(Rect2(bx - 20.0, fy - 6.0, 40.0, 6.0), Color("0c0810"))
				draw_rect(Rect2(bx - 19.0, fy - 6.0, 38.0, 5.0), Color("c8a050"))
				for sx in range(6):
					draw_rect(Rect2(bx - 18.0 + float(sx) * 7.0, fy - 7.0, 1.0, 3.0), Color("e8c870"))
				draw_rect(Rect2(bx - 18.0, fy - 9.0, 8.0, 3.0), Color("8a6a40"))
			_:
				_draw_plain_bed(bx, fy, accent, style == "canopy")

func _draw_plain_bed(bx: float, fy: float, accent: Color, canopy: bool) -> void:
	var bed := Rect2(bx - 20.0, fy - 12.0, 40.0, 8.0)
	draw_rect(Rect2(bed.position.x, fy - 4.0, 3.0, 4.0), Color("3a2414"))
	draw_rect(Rect2(bed.end.x - 3.0, fy - 4.0, 3.0, 4.0), Color("3a2414"))
	draw_rect(bed.grow(1.0), Color("0c0810"))
	draw_rect(bed, Color("6a4428"))
	draw_rect(Rect2(bed.position + Vector2(1, -3), Vector2(bed.size.x - 2.0, 4.0)), Color("e8e4f4"))
	draw_rect(Rect2(bed.position + Vector2(2, -6), Vector2(9, 4)), Color("fff8ff"))
	draw_rect(Rect2(bed.position.x - 3.0, fy - 22.0, 4.0, 18.0), Color("4a2e1c"))
	draw_rect(Rect2(bed.position.x - 3.0, fy - 22.0, 4.0, 2.0), Color("8a5e3a"))
	draw_rect(Rect2(bed.position.x + 12.0, bed.position.y - 2.0, bed.size.x - 13.0, 3.0), accent.darkened(0.2))
	if canopy:
		for px in [bed.position.x - 2.0, bed.end.x]:
			draw_rect(Rect2(px, fy - 44.0, 3.0, 40.0), Color("3a2a4a"))
		draw_rect(Rect2(bed.position.x - 4.0, fy - 46.0, bed.size.x + 9.0, 4.0), Color("4a2a6a"))
		var drape := accent.lerp(Color("6a3a9a"), 0.5)
		draw_colored_polygon(PackedVector2Array([Vector2(bed.position.x - 2.0, fy - 42.0), Vector2(bed.position.x + 10.0, fy - 42.0), Vector2(bed.position.x, fy - 20.0)]), Color(drape.r, drape.g, drape.b, 0.85))
		draw_colored_polygon(PackedVector2Array([Vector2(bed.end.x + 3.0, fy - 42.0), Vector2(bed.end.x - 9.0, fy - 42.0), Vector2(bed.end.x + 1.0, fy - 20.0)]), Color(drape.r, drape.g, drape.b, 0.85))

## Gold "!" bubble: this character has a request for you.
func _draw_offer_mark(c: Vector2) -> void:
	var bob := sin(t * 5.0) * 3.0
	c.y += bob
	DarkArt.glow(self, c, 18.0, Color("ffd84a"), 0.5)
	draw_circle(c, 10.0, Color("0c0810"))
	draw_circle(c, 8.5, Color("ffd84a"))
	draw_rect(Rect2(c + Vector2(-1.5, -6), Vector2(3, 8)), Color("2a1a08"))
	draw_rect(Rect2(c + Vector2(-1.5, 3), Vector2(3, 3)), Color("2a1a08"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 7), c + Vector2(3, 7), c + Vector2(0, 13)]), Color("ffd84a"))

## Small speech bubble with a pixel emotion icon.
func _draw_emote(c: Vector2, kind: String, life: float) -> void:
	var pop := clampf((Crowd.EMOTE_TIME - life) * 6.0, 0.0, 1.0)
	var s2 := 0.6 + 0.4 * pop
	var box := Rect2(c - Vector2(11, 10) * s2, Vector2(22, 18) * s2)
	draw_rect(box.grow(1.5), Color("0c0810"))
	draw_rect(box, Color("f4f0ff"))
	draw_colored_polygon(PackedVector2Array([box.position + Vector2(4, box.size.y), box.position + Vector2(10, box.size.y), box.position + Vector2(3, box.size.y + 6)]), Color("f4f0ff"))
	var m := box.get_center()
	match kind:
		"happy":
			for d in [Vector2(-3, -1), Vector2(3, -1)]:
				draw_circle(m + d * s2 + Vector2(0, -1), 3.0 * s2, Color("e0304a"))
			draw_colored_polygon(PackedVector2Array([m + Vector2(-6, -1) * s2, m + Vector2(6, -1) * s2, m + Vector2(0, 6) * s2]), Color("e0304a"))
		"sad":
			draw_rect(Rect2(m + Vector2(-5, -3) * s2, Vector2(2, 2) * s2), Color("2a3a6a"))
			draw_rect(Rect2(m + Vector2(3, -3) * s2, Vector2(2, 2) * s2), Color("2a3a6a"))
			draw_arc(m + Vector2(0, 5) * s2, 4.0 * s2, PI * 1.1, PI * 1.9, 6, Color("2a3a6a"), 1.5)
			draw_rect(Rect2(m + Vector2(-5, -1) * s2, Vector2(1.5, 4) * s2), Color("4aa8ff"))
		"confused":
			draw_arc(m + Vector2(0, -2) * s2, 4.0 * s2, PI, TAU + PI * 0.5, 8, Color("8a5ad8"), 2.0)
			draw_rect(Rect2(m + Vector2(-1, 2) * s2, Vector2(2, 2) * s2), Color("8a5ad8"))
			draw_rect(Rect2(m + Vector2(-1, 5) * s2, Vector2(2, 2) * s2), Color("8a5ad8"))
		"angry":
			for d in [Vector2(-3, -3), Vector2(3, 3), Vector2(3, -3), Vector2(-3, 3)]:
				draw_line(m, m + d * s2 * 1.4, Color("e0304a"), 2.0)
		"note":
			draw_rect(Rect2(m + Vector2(1, -6) * s2, Vector2(2, 9) * s2), Color("2a1a40"))
			draw_rect(Rect2(m + Vector2(1, -6) * s2, Vector2(5, 2) * s2), Color("2a1a40"))
			draw_circle(m + Vector2(-1, 4) * s2, 2.5 * s2, Color("2a1a40"))
		"coin":
			draw_circle(m, 5.0 * s2, Color("c88a10"))
			draw_circle(m, 3.8 * s2, Color("ffd84a"))
			draw_rect(Rect2(m + Vector2(-0.5, -2.5) * s2, Vector2(1, 5) * s2), Color("c88a10"))
		"wow":
			draw_rect(Rect2(m + Vector2(-1, -6) * s2, Vector2(2, 8) * s2), Color("e08a20"))
			draw_rect(Rect2(m + Vector2(-1, 4) * s2, Vector2(2, 2) * s2), Color("e08a20"))

## A tenant asleep in bed, with Z z z drifting up.
func _draw_sleeper(a: Dictionary, p: Vector2) -> void:
	var seed := float(int(a["id"]))
	var hk := String(a["home"])
	var style := "bed"
	if Game.rooms.has(hk):
		style = sleep_style(Game.room_def(String(Game.rooms[hk]["id"])))
	var bc = a.get("color", null)
	var blanket: Color = (bc as Color).lightened(0.3) if bc is Color else Color("8a5ab0")
	var breathe := sin(t * 2.0 + seed) * 0.7
	match style:
		"coffin":
			# standing asleep inside the open coffin, lid swung aside
			Races.draw(self, String(a["race"]), p + Vector2(0, -3), 1.15, 0.0, 1.0, false, seed)
			var lid := PackedVector2Array([p + Vector2(10, -2), p + Vector2(16, -30), p + Vector2(12, -43), p + Vector2(20, -42), p + Vector2(23, -29), p + Vector2(17, -1)])
			draw_colored_polygon(lid, Color("2a1012"))
			draw_polyline(PackedVector2Array(Array(lid) + [lid[0]]), Color("0c0810"), 1.5)
			draw_rect(Rect2(p + Vector2(16, -30), Vector2(2, 8)), Color("c8a040"))
			draw_rect(Rect2(p + Vector2(14, -27), Vector2(6, 2)), Color("c8a040"))
		"hammock":
			var sw := sin(t * 1.2 + seed) * 2.5
			var mid := p + Vector2(sw, -14.0)
			draw_line(p + Vector2(-22, -32), mid + Vector2(-14, -2), Color("8a6a40"), 1.0)
			draw_line(p + Vector2(22, -32), mid + Vector2(14, -2), Color("8a6a40"), 1.0)
			draw_set_transform(mid + Vector2(14, -3), -PI * 0.5 + sw * 0.02, Vector2.ONE)
			Races.draw(self, String(a["race"]), Vector2.ZERO, 0.95, 0.0, 1.0, false, seed)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var cloth := PackedVector2Array([mid + Vector2(-16, -4), mid + Vector2(16, -4), mid + Vector2(10, 4), mid + Vector2(-10, 4)])
			draw_colored_polygon(cloth, Color("4a8a5a"))
			draw_polyline(PackedVector2Array(Array(cloth) + [cloth[0]]), Color("0c0810"), 1.0)
		"float":
			var bob := sin(t * 1.5 + seed) * 3.0
			draw_set_transform(p + Vector2(15, -26 + bob), -PI * 0.5, Vector2.ONE)
			Races.draw(self, String(a["race"]), Vector2.ZERO, 1.0, 0.0, 1.0, false, seed)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"slab", "straw":
			var lift := 3.0 if style == "slab" else 9.0
			draw_set_transform(p + Vector2(15, -15 + lift), -PI * 0.5, Vector2.ONE)
			Races.draw(self, String(a["race"]), Vector2.ZERO, 1.0, 0.0, 1.0, false, seed)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if style == "straw":
				var bl2 := Rect2(p + Vector2(-4, -12 - breathe), Vector2(22, 7 + breathe))
				draw_rect(bl2.grow(1.0), Color("0c0810"))
				draw_rect(bl2, Color("8a6a4a"))
		_:
			# bed or canopy bed: head on the pillow, under the blanket
			draw_set_transform(p + Vector2(15, -15), -PI * 0.5, Vector2.ONE)
			Races.draw(self, String(a["race"]), Vector2.ZERO, 1.0, 0.0, 1.0, false, seed)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var bl := Rect2(p + Vector2(-6, -20 - breathe), Vector2(26, 9 + breathe))
			draw_rect(bl.grow(1.0), Color("0c0810"))
			draw_rect(bl, blanket)
			draw_rect(Rect2(bl.position, Vector2(bl.size.x, 2.0)), blanket.lightened(0.3))
			draw_rect(Rect2(bl.position + Vector2(0, 2), Vector2(3, bl.size.y - 2.0)), Color("f0ecf8"))
	if style == "coffin":
		p = p + Vector2(4, -26)
	elif style == "float":
		p = p + Vector2(0, -12)
	# Z z z
	for i in range(3):
		var ph := fmod(t * 0.45 + float(i) / 3.0 + seed * 0.13, 1.0)
		var zp := p + Vector2(-10 + ph * 14.0 + sin(ph * 6.0 + seed) * 3.0, -22 - ph * 34.0)
		var zs := 3.0 + ph * 4.0
		var za := sin(ph * PI)
		var zc := Color(0.85, 0.9, 1.0, za)
		draw_line(zp, zp + Vector2(zs, 0), zc, 1.5)
		draw_line(zp + Vector2(zs, 0), zp + Vector2(0, zs), zc, 1.5)
		draw_line(zp + Vector2(0, zs), zp + Vector2(zs, zs), zc, 1.5)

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
	var bw := minf(120.0, rect.size.x - 16.0)
	var bar := Rect2(rect.get_center() + Vector2(-bw * 0.5, 14), Vector2(bw, 10))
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
	var x0 := ROOMS_X - WALL - 14.0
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
			if on:
				draw_rect(Rect2(lx - 1.5, ly - 1.5, 6.0, 6.0), Color(lc.r, lc.g, lc.b, 0.3))
			draw_rect(Rect2(lx, ly, 3.0, 3.0), lc if on else lc.darkened(0.6))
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

## Lift look per upgrade tier: 0 Bone Cage, 1 Oak, 2 Gothic Iron,
## 3 Gilded, 4 Crystal, 5 Astral.
static func lift_tier(level: int) -> int:
	if level <= 1:
		return 0
	if level <= 3:
		return 1
	if level <= 5:
		return 2
	if level <= 7:
		return 3
	if level <= 9:
		return 4
	return 5

const LIFT_STYLES := [
	{"name": "Bone Cage", "shaft": "120e16", "rail": "d8ccb0", "car": "6a5a48", "car_d": "3a3028", "trim": "e8dcc0", "glass": "1a1210", "light": "ffb060"},
	{"name": "Oak Lift", "shaft": "1a1410", "rail": "8a5a34", "car": "7a4a2a", "car_d": "4a2a16", "trim": "c08a4a", "glass": "2a1a10", "light": "ffc070"},
	{"name": "Gothic Iron Lift", "shaft": "16141e", "rail": "6a6a7a", "car": "3a3a48", "car_d": "1e1e28", "trim": "9a9ab0", "glass": "1a2030", "light": "ffd080"},
	{"name": "Gilded Lift", "shaft": "1e1018", "rail": "e0b040", "car": "7a1a2a", "car_d": "4a0a16", "trim": "f0c850", "glass": "2a0a14", "light": "ffe090"},
	{"name": "Crystal Lift", "shaft": "120e24", "rail": "b080ff", "car": "4a2a8a", "car_d": "2a1a50", "trim": "e0c0ff", "glass": "6a4ab0", "light": "d0a0ff"},
	{"name": "Astral Lift", "shaft": "080818", "rail": "7affd0", "car": "141a3a", "car_d": "0a0c20", "trim": "a0fff0", "glass": "1a2a5a", "light": "7affd0"},
]

func _draw_lift() -> void:
	var tier := lift_tier(Game.lift_level)
	var st: Dictionary = LIFT_STYLES[tier]
	var shaft_c := Color(String(st["shaft"]))
	var rail := Color(String(st["rail"]))
	var trim := Color(String(st["trim"]))
	var light := Color(String(st["light"]))
	var y_top := -float(Game.top + 1) * FLOOR_H
	var y_bot := -float(Game.bottom) * FLOOR_H
	var shaft := Rect2(SHAFT_X, y_top, SHAFT_W, y_bot - y_top)
	draw_rect(shaft, shaft_c)
	# back wall pattern per tier
	if tier >= 2:
		var yy := y_top
		while yy < y_bot:
			draw_rect(Rect2(SHAFT_X + 10.0, yy, SHAFT_W - 20.0, 1.0), shaft_c.lightened(0.08))
			yy += 16.0
	if tier >= 4:
		for i in range(int((y_bot - y_top) / 90.0)):
			var sp := Vector2(SHAFT_X + 14.0 + _h(i, 121.0) * (SHAFT_W - 28.0), y_top + float(i) * 90.0 + 40.0)
			var tw := 0.4 + 0.6 * sin(t * 2.0 + float(i))
			draw_rect(Rect2(sp, Vector2(2, 2)), Color(light.r, light.g, light.b, 0.5 * tw))
	# guide rails
	for rx in [SHAFT_X + 5.0, SHAFT_X + SHAFT_W - 8.0]:
		draw_rect(Rect2(rx, y_top, 3.0, y_bot - y_top), rail.darkened(0.3))
		draw_rect(Rect2(rx, y_top, 1.0, y_bot - y_top), rail)
		if tier == 0:
			var by := y_top
			while by < y_bot:
				draw_rect(Rect2(rx - 1.0, by, 5.0, 3.0), rail)
				by += 22.0
	# floor landings and call lamps
	for level in range(Game.bottom, Game.top + 1):
		var fy := -float(level) * FLOOR_H
		draw_rect(Rect2(SHAFT_X, fy - 6.0, SHAFT_W, 6.0), Color("2e2a4a"))
		draw_rect(Rect2(SHAFT_X, fy - 6.0, SHAFT_W, 1.0), trim.darkened(0.2))
		var lit := crowd.waiting_count(level) > 0
		var lamp := Rect2(SHAFT_X + SHAFT_W + 1.0, fy - 48.0, 7.0, 7.0)
		draw_rect(lamp.grow(1.0), Color("0c0810"))
		draw_rect(lamp, light if lit else Color("3a2a30"))
		if lit:
			draw_rect(lamp.grow(3.0), Color(light.r, light.g, light.b, 0.25))
	# winch wheel at the top
	var wheel := Vector2(SHAFT_X + SHAFT_W * 0.5, y_top - 10.0)
	var pos := float(crowd.lift["pos"])
	var spin := pos * 2.2
	draw_circle(wheel, 15.0, Color("0c0810"))
	draw_circle(wheel, 13.0, rail.darkened(0.2))
	draw_circle(wheel, 9.0, shaft_c)
	for k in range(6):
		var ang := spin + float(k) * TAU / 6.0
		draw_line(wheel, wheel + Vector2(cos(ang), sin(ang)) * 12.0, rail, 2.0)
	draw_circle(wheel, 3.0, trim)
	# the car
	var lift: Dictionary = crowd.lift
	var car_y := -pos * FLOOR_H - 8.0
	var car := Rect2(SHAFT_X + 8.0, car_y - 76.0, SHAFT_W - 16.0, 76.0)
	var cable_c := Color("8a7a60") if tier < 2 else (Color("6a6a7a") if tier < 4 else light)
	draw_line(Vector2(wheel.x - 3.0, wheel.y), Vector2(wheel.x - 3.0, car.position.y - 8.0), cable_c, 1.5)
	draw_line(Vector2(wheel.x + 3.0, wheel.y), Vector2(wheel.x + 3.0, car.position.y - 8.0), cable_c, 1.0)
	_draw_lift_car(car, tier, st)
	# riders
	var riders: Array = lift["riders"]
	var i := 0
	for id in riders:
		var a := crowd._agent_by_id(int(id))
		if a.is_empty():
			continue
		i += 1
	var shown: Array = []
	for id in riders:
		var a2 := crowd._agent_by_id(int(id))
		if not a2.is_empty():
			shown.append(a2)
	var front := mini(shown.size(), 4)
	for j in range(shown.size()):
		var ag: Dictionary = shown[j]
		var back_row := j >= 4
		var slots := front if not back_row else maxi(1, shown.size() - 4)
		var idx := j if not back_row else j - 4
		var px := car.position.x + 8.0 + (car.size.x - 16.0) * (float(idx) + 0.5) / float(maxi(slots, 1))
		var py := car.end.y - 5.0 - (4.0 if back_row else 0.0)
		var face := 1.0 if int(ag["id"]) % 2 == 0 else -1.0
		Races.draw(self, String(ag["race"]), Vector2(px, py), 0.95 if back_row else 1.05, t, face, false, float(int(ag["id"])))
	# doors slide open while stopped
	var open := clampf(float(lift["door"]) / 0.3, 0.0, 1.0) if float(lift["door"]) > 0.0 else 0.0
	var inner := car.grow(-4.0)
	inner.position.y += 6.0
	inner.size.y -= 8.0
	var half := inner.size.x * 0.5 * (1.0 - open * 0.88)
	var door_c := Color(String(st["car"])).lightened(0.05)
	if tier == 0:
		# bone bars instead of doors
		for k in range(5):
			var bx := inner.position.x + 3.0 + float(k) * (inner.size.x - 6.0) / 4.0
			if absf(bx - inner.get_center().x) > inner.size.x * 0.5 * open * 0.9:
				draw_rect(Rect2(bx - 1.0, inner.position.y, 2.0, inner.size.y), trim)
	else:
		for side in [0, 1]:
			var dr := Rect2(inner.position, Vector2(half, inner.size.y)) if side == 0 else Rect2(inner.end.x - half, inner.position.y, half, inner.size.y)
			if dr.size.x < 1.0:
				continue
			draw_rect(dr, Color(door_c.r, door_c.g, door_c.b, 0.42))
			draw_rect(Rect2(dr.position, Vector2(dr.size.x, 1.0)), trim)
			if tier >= 3 and dr.size.x > 6.0:
				draw_rect(Rect2(dr.position + Vector2(2, 6), Vector2(dr.size.x - 4.0, dr.size.y - 12.0)), trim.darkened(0.3), false, 1.0)
			if tier >= 4 and dr.size.x > 6.0:
				draw_rect(Rect2(dr.position + Vector2(3, 8), Vector2(dr.size.x - 6.0, 14.0)), Color(light.r, light.g, light.b, 0.35))
	# level stars
	for k in range(mini(Game.lift_level, 6)):
		_star(car.position + Vector2(6.0 + k * 8.0, -16.0), 3.0, Color("ffcc40"))

func _draw_lift_car(car: Rect2, tier: int, st: Dictionary) -> void:
	var body := Color(String(st["car"]))
	var body_d := Color(String(st["car_d"]))
	var trim := Color(String(st["trim"]))
	var glass := Color(String(st["glass"]))
	var light := Color(String(st["light"]))
	# glow from the car lamp
	DarkArt.glow(self, car.get_center() + Vector2(0, -10), 34.0, light, 0.28)
	# roof per tier
	var rt := car.position
	match tier:
		0:
			draw_rect(Rect2(rt + Vector2(-2, -6), Vector2(car.size.x + 4.0, 6.0)), trim)
			DarkArt.prop(self, "skull", rt + Vector2(car.size.x * 0.5, 0), 0.8, t, Color.WHITE, 0.0)
		1:
			draw_colored_polygon(PackedVector2Array([rt + Vector2(-4, 0), rt + Vector2(car.size.x * 0.5, -12), rt + Vector2(car.size.x + 4.0, 0)]), body_d)
			draw_line(rt + Vector2(-4, 0), rt + Vector2(car.size.x * 0.5, -12), trim, 1.0)
		2:
			draw_rect(Rect2(rt + Vector2(-3, -5), Vector2(car.size.x + 6.0, 5.0)), body_d)
			draw_arc(rt + Vector2(car.size.x * 0.5, 0), car.size.x * 0.4, PI, TAU, 10, trim, 2.0)
			for k in range(3):
				draw_rect(Rect2(rt + Vector2(4.0 + k * (car.size.x - 12.0) / 2.0, -10), Vector2(4, 6)), trim)
		3:
			draw_colored_polygon(PackedVector2Array([rt + Vector2(-4, 0), rt + Vector2(car.size.x * 0.5, -16), rt + Vector2(car.size.x + 4.0, 0)]), body_d)
			draw_polyline(PackedVector2Array([rt + Vector2(-4, 0), rt + Vector2(car.size.x * 0.5, -16), rt + Vector2(car.size.x + 4.0, 0)]), trim, 2.0)
			draw_circle(rt + Vector2(car.size.x * 0.5, -18), 3.0, trim)
		4:
			for k in range(3):
				var cx := rt.x + 6.0 + float(k) * (car.size.x - 12.0) / 2.0
				var h := 10.0 if k != 1 else 16.0
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 4.0, rt.y), Vector2(cx, rt.y - h), Vector2(cx + 4.0, rt.y)]), trim)
				draw_line(Vector2(cx, rt.y - h), Vector2(cx - 2.0, rt.y), Color.WHITE, 1.0)
		5:
			var rc := rt + Vector2(car.size.x * 0.5, -8)
			draw_arc(rc, 12.0 + sin(t * 2.0) * 1.5, 0.0, TAU, 16, Color(light.r, light.g, light.b, 0.8), 1.5)
			draw_arc(rc, 6.0, t, t + PI * 1.4, 10, trim, 1.5)
			draw_circle(rc, 2.5, Color.WHITE)
	# body
	draw_rect(car.grow(1.5), Color("0c0810"))
	draw_rect(car, body)
	draw_rect(Rect2(car.position, Vector2(car.size.x, 2.0)), trim)
	draw_rect(Rect2(car.position.x, car.end.y - 4.0, car.size.x, 4.0), body_d)
	draw_rect(Rect2(car.position.x, car.end.y - 4.0, car.size.x, 1.0), trim.darkened(0.2))
	draw_rect(car.grow(-4.0), glass)
	# side pillars
	for x in [car.position.x, car.end.x - 3.0]:
		draw_rect(Rect2(x, car.position.y, 3.0, car.size.y), body_d)
		draw_rect(Rect2(x, car.position.y, 1.0, car.size.y), trim)
	if tier >= 3:
		# chandelier
		var cc := car.position + Vector2(car.size.x * 0.5, 8)
		draw_rect(Rect2(cc + Vector2(-6, 0), Vector2(12, 2)), trim)
		for k in range(3):
			draw_rect(Rect2(cc + Vector2(-5 + k * 5, -3), Vector2(1, 3)), Color(1.0, 0.9, 0.6))
	else:
		var lp := car.position + Vector2(car.size.x * 0.5, 9)
		draw_rect(Rect2(lp - Vector2(2, 3), Vector2(4, 5)), light)

func _draw_tower_frame() -> void:
	var y_top := -float(Game.top + 1) * FLOOR_H
	var y_bot := -float(Game.bottom) * FLOOR_H
	var x0 := ROOMS_X - WALL
	var x1 := ROOMS_X + TOWER_W
	var col := Color("3a3660")
	draw_rect(Rect2(x0, y_top, WALL, y_bot - y_top), col)
	draw_rect(Rect2(x0, y_top, 2.0, y_bot - y_top), Color("6a62a0"))
	draw_rect(Rect2(x1, y_top, WALL, -FLOOR_H - y_top + 30.0), col)
	draw_rect(Rect2(x1, 0.0, WALL, y_bot), col)
	# balconies outside each rented home (left wall)
	for level in range(1, Game.top + 1):
		var hk := Game.key_of(level, 0)
		if not Game.rooms.has(hk) or not Game.is_finished(Game.rooms[hk]):
			continue
		var fy := -float(level) * FLOOR_H - 8.0
		var bx0 := x0 - 52.0
		# doorway in the wall
		draw_rect(Rect2(x0, fy - 46.0, WALL, 46.0), Color("1a1226"))
		draw_rect(Rect2(x0, fy - 50.0, WALL, 4.0), Color("6a62a0"))
		# floor slab with supports
		draw_rect(Rect2(bx0, fy, 52.0, 6.0), Color("0c0810"))
		draw_rect(Rect2(bx0 + 1.0, fy, 50.0, 4.0), Color("5a5288"))
		draw_colored_polygon(PackedVector2Array([Vector2(bx0 + 6.0, fy + 6.0), Vector2(x0, fy + 6.0), Vector2(x0, fy + 22.0)]), Color("2e2a50"))
		# railing
		draw_rect(Rect2(bx0, fy - 22.0, 52.0, 3.0), Color("8a6a40"))
		for k in range(6):
			draw_rect(Rect2(bx0 + 2.0 + float(k) * 9.0, fy - 20.0, 2.0, 20.0), Color("6a4a2a"))
		if Season.festive():
			draw_rect(Rect2(bx0, fy - 24.0, 52.0, 2.0), Color("f4f8ff"))
			for k in range(5):
				var on := sin(t * 3.0 + float(k + level)) > -0.3
				var lc: Color = [Color("ff4050"), Color("50ff80"), Color("ffd040"), Color("50b0ff")][(k + level) % 4]
				draw_rect(Rect2(bx0 + 4.0 + float(k) * 11.0, fy - 21.0, 3.0, 3.0), lc if on else lc.darkened(0.6))
		# a potted plant
		draw_rect(Rect2(bx0 + 4.0, fy - 8.0, 8.0, 8.0), Color("8a4a2a"))
		draw_rect(Rect2(bx0 + 3.0, fy - 14.0, 10.0, 6.0), Color("3a8a4a"))
	# stone pillars on both sides of the central lift
	for px in [ROOMS_X + WING_W, SHAFT_X + SHAFT_W]:
		draw_rect(Rect2(px, y_top, (LIFT_GAP - SHAFT_W) * 0.5, y_bot - y_top), col)
		draw_rect(Rect2(px, y_top, 1.0, y_bot - y_top), Color("6a62a0"))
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

## New Year fireworks over the tower: bursts of sparks that fall and fade.
func _draw_fireworks(view: Rect2) -> void:
	var cols := [Color("ffd84a"), Color("ff6aa8"), Color("7affd0"), Color("8ab0ff"), Color("ff8a4a"), Color("c080ff")]
	for b in range(4):
		var period := 3.2 + float(b) * 0.7
		var age := fmod(t + float(b) * 1.37, period)
		var cyc := int((t + float(b) * 1.37) / period)
		var origin := view.position + Vector2(view.size.x * (0.15 + _h(cyc * 7 + b, 131.0) * 0.7), view.size.y * (0.12 + _h(cyc * 5 + b, 132.0) * 0.22))
		if origin.y > -40.0:
			continue
		var col: Color = cols[(cyc + b) % cols.size()]
		var sc := view.size.x / 720.0
		if age < 0.6:
			# rocket rising with a little trail
			var rp := origin + Vector2(0, (0.6 - age) * 260.0 * sc)
			draw_rect(Rect2(rp - Vector2(1.5, 1.5) * sc, Vector2(3, 3) * sc), Color(1, 0.95, 0.8))
			draw_rect(Rect2(rp + Vector2(-1, 3) * sc, Vector2(2, 10) * sc), Color(col.r, col.g, col.b, 0.5))
			continue
		var e := age - 0.6
		var life := clampf(1.0 - e / 1.8, 0.0, 1.0)
		if life <= 0.0:
			continue
		if e < 0.15:
			DarkArt.glow(self, origin, 60.0 * sc, col, 0.6)
		for k in range(22):
			var ang := float(k) / 22.0 * TAU + float(cyc)
			var spd := (90.0 + 30.0 * _h(k + cyc, 133.0)) * sc
			var pp := origin + Vector2(cos(ang), sin(ang)) * spd * minf(e, 1.2) + Vector2(0, 40.0 * e * e * sc)
			var c2 := col.lerp(Color.WHITE, 0.3 if k % 3 == 0 else 0.0)
			draw_rect(Rect2(pp - Vector2(1.5, 1.5) * sc, Vector2(3, 3) * sc), Color(c2.r, c2.g, c2.b, life))
			if life > 0.5:
				draw_rect(Rect2(pp - Vector2(cos(ang), sin(ang)) * 6.0 * sc - Vector2(1, 1) * sc, Vector2(2, 2) * sc), Color(c2.r, c2.g, c2.b, life * 0.5))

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

## A cursed train full of monsters rumbling through a tunnel below the
## deepest crypt, back and forth.
const TRAIN_PERIOD := 26.0
const TRAIN_CAR := 120.0

func _draw_ghost_train(view: Rect2) -> void:
	var ty := float(-Game.bottom) * FLOOR_H + 210.0
	if ty - 90.0 > view.end.y or ty + 40.0 < view.position.y:
		return
	var x0 := view.position.x - 20.0
	var x1 := view.end.x + 20.0
	# tunnel
	draw_rect(Rect2(x0, ty - 86.0, x1 - x0, 100.0), Color("0c0a16"))
	draw_rect(Rect2(x0, ty - 92.0, x1 - x0, 6.0), Color("2a2440"))
	draw_rect(Rect2(x0, ty + 14.0, x1 - x0, 8.0), Color("1a1626"))
	var ax := floorf(x0 / 160.0) * 160.0
	while ax < x1:
		draw_arc(Vector2(ax + 80.0, ty + 4.0), 84.0, PI * 1.08, PI * 1.92, 14, Color("221e34"), 6.0)
		draw_rect(Rect2(ax + 76.0, ty - 74.0, 8.0, 10.0), Color("1a1830"))
		var fl := DarkArt.flicker(t, ax)
		draw_rect(Rect2(ax + 78.0, ty - 72.0, 4.0, 6.0), Color(0.5, 1.0, 0.7, 0.8 * fl))
		ax += 160.0
	# rails and ties
	var sx := floorf(x0 / 16.0) * 16.0
	while sx < x1:
		draw_rect(Rect2(sx, ty + 6.0, 10.0, 4.0), Color("3a2a1e"))
		sx += 16.0
	draw_rect(Rect2(x0, ty + 4.0, x1 - x0, 2.0), Color("8a8aa0"))
	# the train
	var cycle := fmod(t, TRAIN_PERIOD * 2.0)
	var dir := 1.0 if cycle < TRAIN_PERIOD else -1.0
	var ph := fmod(cycle, TRAIN_PERIOD) / TRAIN_PERIOD
	var span := 2600.0
	var cars := 5
	var length := TRAIN_CAR * float(cars)
	var head := -900.0 + ph * (span + length) if dir > 0.0 else 1700.0 + 900.0 - ph * (span + length)
	if head + length < x0 - 200.0 and dir > 0.0:
		return
	var bob := sin(t * 18.0) * 0.8
	for i in range(cars):
		var cx := head - dir * float(i) * TRAIN_CAR
		var r := Rect2(cx - TRAIN_CAR * 0.5 + 4.0, ty - 56.0 + bob, TRAIN_CAR - 8.0, 52.0)
		if r.end.x < x0 or r.position.x > x1:
			continue
		if i == 0:
			_train_engine(r, dir)
		else:
			_train_car(r, i)
		# wheels
		for wx in [r.position.x + 18.0, r.end.x - 18.0]:
			draw_circle(Vector2(wx, ty + 1.0), 8.0, Color("0c0810"))
			draw_circle(Vector2(wx, ty + 1.0), 6.0, Color("4a4458"))
			var ang := t * 12.0 * dir
			draw_line(Vector2(wx, ty + 1.0), Vector2(wx, ty + 1.0) + Vector2(cos(ang), sin(ang)) * 5.0, Color("b0a8c0"), 2.0)
		if i > 0:
			draw_rect(Rect2(cx + dir * (TRAIN_CAR * 0.5 - 6.0) - 6.0, ty - 16.0 + bob, 12.0, 3.0), Color("2a2438"))

func _train_engine(r: Rect2, dir: float) -> void:
	draw_rect(r.grow(1.5), Color("0c0810"))
	draw_rect(r, Color("2a2238"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3.0)), Color("6a5a8a"))
	var front := r.end.x if dir > 0.0 else r.position.x
	var back := r.position.x if dir > 0.0 else r.end.x
	# cab
	var cab := Rect2(minf(back, back + dir * 40.0) if dir > 0.0 else back - 40.0, r.position.y - 16.0, 40.0, 24.0)
	draw_rect(cab.grow(1.5), Color("0c0810"))
	draw_rect(cab, Color("3a2e4e"))
	draw_rect(Rect2(cab.position + Vector2(10, 5), Vector2(18, 10)), Color(0.5, 1.0, 0.7, 0.9))
	# chimney with purple smoke
	var chx := front - dir * 30.0
	draw_rect(Rect2(chx - 6.0, r.position.y - 22.0, 12.0, 22.0), Color("1a1424"))
	draw_rect(Rect2(chx - 9.0, r.position.y - 26.0, 18.0, 5.0), Color("4a3a6a"))
	for k in range(5):
		var sp := fmod(t * 0.9 + float(k) * 0.2, 1.0)
		var pos := Vector2(chx - dir * sp * 70.0, r.position.y - 30.0 - sp * 40.0)
		draw_circle(pos, 5.0 + sp * 9.0, Color(0.55, 0.35, 0.8, 0.45 * (1.0 - sp)))
	# skull face headlamp with a green beam
	var face := Vector2(front - dir * 8.0, r.get_center().y)
	var beam := PackedVector2Array([face, face + Vector2(dir * 160.0, -26.0), face + Vector2(dir * 160.0, 26.0)])
	draw_colored_polygon(beam, Color(0.5, 1.0, 0.7, 0.12))
	DarkArt.glow(self, face, 22.0, Color("7affb0"), 0.5)
	draw_circle(face, 11.0, Color("0c0810"))
	draw_circle(face, 9.5, DarkArt.BONE)
	draw_circle(face + Vector2(-3.5, -2), 2.5, Color("120a14"))
	draw_circle(face + Vector2(3.5, -2), 2.5, Color("120a14"))
	draw_rect(Rect2(face + Vector2(-1.5, -2), Vector2(1.5, 1.5)), Color("7affb0"))
	draw_rect(Rect2(face + Vector2(2.5, -2), Vector2(1.5, 1.5)), Color("7affb0"))
	draw_rect(Rect2(face + Vector2(-4, 4), Vector2(8, 3)), Color("d8ccb0"))
	# bone cow-catcher
	for k in range(4):
		var by := r.end.y - 4.0 - float(k) * 5.0
		draw_line(Vector2(front, by), Vector2(front + dir * (14.0 - float(k) * 3.0), r.end.y + 2.0), DarkArt.BONE, 2.0)

func _train_car(r: Rect2, i: int) -> void:
	draw_rect(r.grow(1.5), Color("0c0810"))
	draw_rect(r, Color("3a1a2a") if i % 2 == 0 else Color("2a1a3a"))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 3.0)), Color("8a5a9a"))
	draw_rect(Rect2(r.position.x, r.end.y - 6.0, r.size.x, 6.0), Color("1a1020"))
	# windows with monster passengers
	var folk := Races.unlocked(Game.tower_level)
	for w in range(3):
		var wr := Rect2(r.position.x + 8.0 + float(w) * (r.size.x - 16.0) / 3.0, r.position.y + 8.0, (r.size.x - 16.0) / 3.0 - 6.0, 28.0)
		draw_rect(wr, Color(0.35, 0.9, 0.6, 0.35))
		if not folk.is_empty():
			var id := String(folk[(i * 7 + w * 3 + int(Game.tower_level)) % folk.size()])
			Races.draw(self, id, Vector2(wr.get_center().x, wr.end.y + 6.0), 0.95, t, 1.0, false, float(i * 3 + w))
		draw_rect(wr, Color("0c0810"), false, 1.5)
	draw_rect(Rect2(r.position.x, r.position.y + 38.0, r.size.x, 2.0), Color("c8a040"))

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
