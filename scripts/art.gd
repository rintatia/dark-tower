class_name DarkArt
extends RefCounted
## Procedural asset library for Dark Tower. Every sprite in the game is drawn
## here with canvas primitives — no external image files are used.

const BONE := Color("e8dcc0")
const IRON := Color("4a4652")
const IRON_DARK := Color("2a2730")
const WOOD := Color("5a3a24")
const WOOD_DARK := Color("3a2416")
const STONE := Color("5c5866")
const STONE_DARK := Color("37343f")
const FLAME := Color("ffb040")
const FLAME_CORE := Color("fff0a0")
const BLOOD := Color("a0101e")
const SOUL := Color("7affd0")

static func flicker(t: float, seed: float) -> float:
	return 0.75 + 0.25 * sin(t * 9.0 + seed * 13.1) * sin(t * 5.3 + seed * 3.7)

## Soft light: one radial-gradient sprite (smooth falloff, one draw call).
static var _glow_tex: Texture2D

static func _glow_texture() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.set_offset(0, 0.0)
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		g.add_point(0.7, Color(1, 1, 1, 0.12))
		g.set_offset(g.get_point_count() - 1, 1.0)
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_glow_tex = gt
	return _glow_tex

static func glow(ci: CanvasItem, p: Vector2, r: float, col: Color, strength: float = 0.35) -> void:
	var rr := r * 1.25
	ci.draw_texture_rect(_glow_texture(), Rect2(p - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, Color(col.r, col.g, col.b, clampf(strength * 0.9, 0.0, 1.0)))

static func flame(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float, col: Color = FLAME) -> void:
	var f := flicker(t, seed)
	var h := 9.0 * s * f
	var w := 3.6 * s
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 0), p + Vector2(0, -h), p + Vector2(w, 0), p + Vector2(0, w * 0.6)]), col)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.45, 0), p + Vector2(0, -h * 0.6), p + Vector2(w * 0.45, 0)]), FLAME_CORE)
	glow(ci, p + Vector2(0, -h * 0.4), 10.0 * s, col, 0.5 * f)

# ------------------------------------------------------------------ props
## p = bottom-centre of the prop on the floor line, s = scale, accent = room accent.
static func prop(ci: CanvasItem, name: String, p: Vector2, s: float, t: float, accent: Color, seed: float) -> void:
	match name:
		"bed": _bed(ci, p, s, accent)
		"candle": _candle(ci, p, s, t, seed)
		"banner": _banner(ci, p, s, t, accent)
		"cauldron": _cauldron(ci, p, s, t, accent, seed)
		"potion_shelf": _potion_shelf(ci, p, s, t, accent)
		"coffin": _coffin(ci, p, s, accent)
		"candelabra": _candelabra(ci, p, s, t, seed)
		"window_arch": _window_arch(ci, p, s, t, accent)
		"bookshelf": _bookshelf(ci, p, s, accent)
		"skull": _skull(ci, p, s)
		"desk": _desk(ci, p, s)
		"chains": _chains(ci, p, s, t)
		"ghost": _ghost(ci, p, s, t, accent, seed)
		"throne": _throne(ci, p, s, accent)
		"crystal": _crystal(ci, p, s, t, accent, seed)
		"counter": _counter(ci, p, s, accent)
		"barrel": _barrel(ci, p, s)
		"table": _table(ci, p, s)
		"anvil": _anvil(ci, p, s, t)
		"fire": _fire(ci, p, s, t, seed)
		"weapon_rack": _weapon_rack(ci, p, s, accent)
		"bones": _bones(ci, p, s)
		"cage": _cage(ci, p, s)
		"raven": _raven(ci, p, s, t, seed)
		"vault": _vault(ci, p, s, accent)
		"plant": _plant(ci, p, s, t, accent, seed)
		"statue": _statue(ci, p, s)
		"altar": _altar(ci, p, s, t, accent)
		"pool": _pool(ci, p, s, t, accent)
		"lute": _lute(ci, p, s, accent)
		"well": _well(ci, p, s, t, accent)
		"furnace": _furnace(ci, p, s, t, seed)
		"tank": _tank(ci, p, s, t, accent, seed)
		"pump": _pump(ci, p, s, t, accent)
		"rune_circle": _rune_circle(ci, p, s, t, accent)
		"gargoyle": _gargoyle(ci, p, s, t, seed)
		"gate": _gate(ci, p, s, t, accent)
		"torch": _torch(ci, p, s, t, seed)
		"relic_case": _relic_case(ci, p, s, t, accent)
		"moon": _moon(ci, p, s, t, accent)
		_:
			ci.draw_rect(Rect2(p + Vector2(-8, -16) * s, Vector2(16, 16) * s), accent)

static func _bed(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-22, -14) * s, Vector2(44, 10) * s), WOOD)
	ci.draw_rect(Rect2(p + Vector2(-22, -4) * s, Vector2(4, 4) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(18, -4) * s, Vector2(4, 4) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(-22, -24) * s, Vector2(5, 20) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(-16, -19) * s, Vector2(36, 6) * s), a.darkened(0.3))
	ci.draw_rect(Rect2(p + Vector2(-17, -21) * s, Vector2(9, 5) * s), Color("cfc6b8"))

static func _candle(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-6, -3) * s, Vector2(12, 3) * s), IRON)
	ci.draw_rect(Rect2(p + Vector2(-2.5, -15) * s, Vector2(5, 12) * s), Color("e6dcc4"))
	ci.draw_rect(Rect2(p + Vector2(1, -14) * s, Vector2(1.5, 6) * s), Color("c8bca4"))
	flame(ci, p + Vector2(0, -15) * s, s, t, seed)

static func _banner(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	var top := p + Vector2(0, -92) * s
	var sway := sin(t * 1.3) * 1.5 * s
	ci.draw_line(top + Vector2(-12, 0) * s, top + Vector2(12, 0) * s, IRON, 2.0 * s)
	var pts := PackedVector2Array([top + Vector2(-10, 0) * s, top + Vector2(10, 0) * s, top + Vector2(10 * s + sway, 34 * s), top + Vector2(sway, 28 * s), top + Vector2(-10 * s + sway, 34 * s)])
	ci.draw_colored_polygon(pts, a.darkened(0.35))
	ci.draw_circle(top + Vector2(sway * 0.5, 14 * s), 4.5 * s, BONE)
	ci.draw_circle(top + Vector2(sway * 0.5 - 1.6 * s, 13.5 * s), 1.1 * s, Color.BLACK)
	ci.draw_circle(top + Vector2(sway * 0.5 + 1.6 * s, 13.5 * s), 1.1 * s, Color.BLACK)

static func _cauldron(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color, seed: float) -> void:
	flame(ci, p + Vector2(-6, -1) * s, s * 0.8, t, seed)
	flame(ci, p + Vector2(6, -1) * s, s * 0.8, t, seed + 1.0)
	ci.draw_circle(p + Vector2(0, -16) * s, 14 * s, IRON_DARK)
	ci.draw_rect(Rect2(p + Vector2(-15, -30) * s, Vector2(30, 6) * s), IRON)
	ci.draw_rect(Rect2(p + Vector2(-13, -29) * s, Vector2(26, 3) * s), a)
	for i in range(3):
		var ph := fmod(t * 0.7 + float(i) * 0.33 + seed, 1.0)
		ci.draw_circle(p + Vector2(-6 + i * 6, -30 - ph * 18) * s, (2.5 - ph * 1.5) * s, Color(a.r, a.g, a.b, 1.0 - ph))
	glow(ci, p + Vector2(0, -30) * s, 14 * s, a, 0.35)

static func _potion_shelf(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-20, -62) * s, Vector2(40, 62) * s), WOOD_DARK)
	var cols := [a, Color("d84a6a"), Color("6a8aff"), Color("e8c040"), Color("b06aff")]
	for row in range(3):
		var y := -6.0 - row * 19.0
		ci.draw_rect(Rect2(p + Vector2(-20, y) * s, Vector2(40, 3) * s), WOOD)
		for i in range(4):
			var c: Color = cols[(row * 2 + i) % cols.size()]
			var bx := -15.0 + i * 10.0
			ci.draw_rect(Rect2(p + Vector2(bx - 3, y - 10) * s, Vector2(6, 10) * s), c.darkened(0.1))
			ci.draw_rect(Rect2(p + Vector2(bx - 1, y - 14) * s, Vector2(2, 4) * s), Color("b8a890"))
			ci.draw_circle(p + Vector2(bx, y - 6) * s, 1.4 * s, Color(1, 1, 1, 0.35 + 0.2 * sin(t * 2.0 + i + row)))

static func _coffin(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(-7, 0) * s, p + Vector2(-11, -38) * s, p + Vector2(-6, -52) * s, p + Vector2(6, -52) * s, p + Vector2(11, -38) * s, p + Vector2(7, 0) * s])
	ci.draw_colored_polygon(pts, WOOD_DARK)
	var inner := PackedVector2Array([p + Vector2(-5, -3) * s, p + Vector2(-8, -38) * s, p + Vector2(-4, -49) * s, p + Vector2(4, -49) * s, p + Vector2(8, -38) * s, p + Vector2(5, -3) * s])
	ci.draw_colored_polygon(inner, WOOD)
	ci.draw_rect(Rect2(p + Vector2(-1, -42) * s, Vector2(2, 20) * s), a)
	ci.draw_rect(Rect2(p + Vector2(-6, -36) * s, Vector2(12, 2) * s), a)

static func _candelabra(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-7, -3) * s, Vector2(14, 3) * s), IRON)
	ci.draw_rect(Rect2(p + Vector2(-1.5, -40) * s, Vector2(3, 37) * s), IRON)
	ci.draw_line(p + Vector2(-12, -40) * s, p + Vector2(12, -40) * s, IRON, 2.0 * s)
	for x in [-12.0, 0.0, 12.0]:
		ci.draw_rect(Rect2(p + Vector2(x - 2, -48) * s, Vector2(4, 8) * s), Color("e6dcc4"))
		flame(ci, p + Vector2(x, -48) * s, s * 0.8, t, seed + x)

static func _window_arch(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	var c := p + Vector2(0, -70) * s
	var r := 14.0 * s
	ci.draw_rect(Rect2(c + Vector2(-r - 3 * s, 0), Vector2(2 * r + 6 * s, 34 * s)), STONE_DARK)
	ci.draw_circle(c, r + 3 * s, STONE_DARK)
	var sky := Color("1a1030").lerp(a.darkened(0.6), 0.3)
	ci.draw_rect(Rect2(c + Vector2(-r, 0), Vector2(2 * r, 31 * s)), sky)
	ci.draw_circle(c, r, sky)
	ci.draw_circle(c + Vector2(5, -3) * s, 4 * s, Color("f0e8d0", 0.8))
	ci.draw_line(c + Vector2(0, -r), c + Vector2(0, 31 * s), STONE_DARK, 2.0 * s)
	ci.draw_line(c + Vector2(-r, 10 * s), c + Vector2(r, 10 * s), STONE_DARK, 2.0 * s)

static func _bookshelf(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-20, -70) * s, Vector2(40, 70) * s), WOOD_DARK)
	var cols := [Color("6a2a2a"), Color("2a4a6a"), Color("4a5a2a"), a.darkened(0.3), Color("5a3a6a")]
	for row in range(4):
		var y := -4.0 - row * 16.5
		ci.draw_rect(Rect2(p + Vector2(-20, y) * s, Vector2(40, 2.5) * s), WOOD)
		var x := -17.0
		var i := 0
		while x < 15.0:
			var w := 3.0 + float((row * 7 + i * 3) % 3)
			var h := 10.0 + float((row + i * 5) % 4)
			ci.draw_rect(Rect2(p + Vector2(x, y - h) * s, Vector2(w, h) * s), cols[(row + i) % cols.size()])
			x += w + 0.8
			i += 1

static func _skull(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_circle(p + Vector2(0, -7) * s, 5.5 * s, BONE)
	ci.draw_rect(Rect2(p + Vector2(-3.5, -3) * s, Vector2(7, 3) * s), BONE)
	ci.draw_circle(p + Vector2(-2.2, -7) * s, 1.5 * s, Color.BLACK)
	ci.draw_circle(p + Vector2(2.2, -7) * s, 1.5 * s, Color.BLACK)
	ci.draw_line(p + Vector2(-2, -1) * s, p + Vector2(2, -1) * s, Color("605848"), 1.0)

static func _desk(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-22, -26) * s, Vector2(44, 5) * s), WOOD)
	ci.draw_rect(Rect2(p + Vector2(-20, -21) * s, Vector2(4, 21) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(16, -21) * s, Vector2(4, 21) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(4, -30) * s, Vector2(12, 4) * s), Color("8a2a2a"))
	ci.draw_rect(Rect2(p + Vector2(-16, -28) * s, Vector2(10, 2) * s), Color("d8cfa8"))

static func _chains(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var top := p + Vector2(0, -28) * s
	var sway := sin(t * 1.1 + p.x * 0.05) * 2.0
	for i in range(7):
		var q := top + Vector2(sway * float(i) / 7.0 * s, i * 7.0 * s)
		ci.draw_arc(q, 3.0 * s, 0, TAU, 8, IRON, 1.5 * s)

static func _ghost(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color, seed: float) -> void:
	var bob := sin(t * 1.8 + seed * 4.0) * 4.0 * s
	var c := p + Vector2(sin(t * 0.6 + seed) * 6.0 * s, -34 * s + bob)
	var col := Color(a.r, a.g, a.b, 0.55)
	glow(ci, c, 18 * s, a, 0.25)
	ci.draw_circle(c, 11 * s, col)
	var pts := PackedVector2Array([c + Vector2(-11, 0) * s, c + Vector2(11, 0) * s, c + Vector2(11, 18) * s, c + Vector2(6, 14) * s, c + Vector2(2, 19) * s, c + Vector2(-3, 14) * s, c + Vector2(-7, 19) * s, c + Vector2(-11, 15) * s])
	ci.draw_colored_polygon(pts, col)
	ci.draw_circle(c + Vector2(-4, -2) * s, 2 * s, Color(0, 0, 0, 0.7))
	ci.draw_circle(c + Vector2(4, -2) * s, 2 * s, Color(0, 0, 0, 0.7))
	ci.draw_circle(c + Vector2(0, 5) * s, 2.2 * s, Color(0, 0, 0, 0.5))

static func _throne(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-16, -70) * s, Vector2(32, 70) * s), STONE_DARK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, -70) * s, p + Vector2(-10, -84) * s, p + Vector2(-4, -70) * s]), STONE_DARK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(4, -70) * s, p + Vector2(10, -84) * s, p + Vector2(16, -70) * s]), STONE_DARK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -70) * s, p + Vector2(0, -90) * s, p + Vector2(4, -70) * s]), STONE_DARK)
	ci.draw_rect(Rect2(p + Vector2(-11, -62) * s, Vector2(22, 34) * s), a.darkened(0.45))
	ci.draw_rect(Rect2(p + Vector2(-20, -30) * s, Vector2(40, 8) * s), STONE)
	ci.draw_rect(Rect2(p + Vector2(-20, -22) * s, Vector2(6, 22) * s), STONE)
	ci.draw_rect(Rect2(p + Vector2(14, -22) * s, Vector2(6, 22) * s), STONE)
	_skull(ci, p + Vector2(0, -64) * s, s * 0.9)

static func _crystal(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color, seed: float) -> void:
	var f := 0.7 + 0.3 * sin(t * 2.0 + seed * 5.0)
	glow(ci, p + Vector2(0, -24) * s, 22 * s, a, 0.45 * f)
	ci.draw_rect(Rect2(p + Vector2(-10, -6) * s, Vector2(20, 6) * s), STONE_DARK)
	var bob := sin(t * 1.5 + seed) * 2.0 * s
	var c := p + Vector2(0, -26) * s + Vector2(0, bob)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16) * s, c + Vector2(8, -2) * s, c + Vector2(0, 14) * s, c + Vector2(-8, -2) * s]), a)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16) * s, c + Vector2(3, -2) * s, c + Vector2(0, 14) * s, c + Vector2(-8, -2) * s]), a.lightened(0.35))

static func _counter(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-26, -26) * s, Vector2(52, 26) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(-28, -29) * s, Vector2(56, 4) * s), WOOD)
	ci.draw_rect(Rect2(p + Vector2(-20, -20) * s, Vector2(40, 3) * s), a.darkened(0.4))

static func _barrel(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-11, -30) * s, Vector2(22, 30) * s), WOOD)
	ci.draw_rect(Rect2(p + Vector2(-12, -26) * s, Vector2(24, 3) * s), IRON)
	ci.draw_rect(Rect2(p + Vector2(-12, -7) * s, Vector2(24, 3) * s), IRON)
	ci.draw_rect(Rect2(p + Vector2(-2, -18) * s, Vector2(4, 4) * s), WOOD_DARK)

static func _table(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-24, -22) * s, Vector2(48, 5) * s), WOOD)
	ci.draw_rect(Rect2(p + Vector2(-3, -17) * s, Vector2(6, 17) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(-12, -3) * s, Vector2(24, 3) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(10, -29) * s, Vector2(6, 7) * s), Color("a08050"))

static func _anvil(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-8, -14) * s, Vector2(16, 14) * s), WOOD_DARK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, -24) * s, p + Vector2(14, -24) * s, p + Vector2(20, -20) * s, p + Vector2(8, -14) * s, p + Vector2(-8, -14) * s, p + Vector2(-14, -20) * s]), IRON)
	var hit := absf(sin(t * 3.0))
	var hp := p + Vector2(4, -30 - hit * 14) * s
	ci.draw_line(hp, hp + Vector2(10, -8) * s, WOOD, 2.5 * s)
	ci.draw_rect(Rect2(hp + Vector2(-4, -3) * s, Vector2(8, 6) * s), IRON_DARK)
	if hit < 0.15:
		for i in range(4):
			var ang := -PI * 0.5 + (float(i) - 1.5) * 0.5
			ci.draw_line(p + Vector2(4, -25) * s, p + Vector2(4, -25) * s + Vector2(cos(ang), sin(ang)) * 9.0 * s, FLAME, 1.5)

static func _fire(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-16, -10) * s, Vector2(32, 10) * s), STONE_DARK)
	for i in range(3):
		flame(ci, p + Vector2(-8 + i * 8, -10) * s, s * 1.4, t, seed + i)

static func _weapon_rack(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-18, -50) * s, Vector2(36, 4) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(-18, -10) * s, Vector2(36, 4) * s), WOOD_DARK)
	for i in range(3):
		var x := -11.0 + i * 11.0
		ci.draw_line(p + Vector2(x, -4) * s, p + Vector2(x, -62) * s, Color("b8b8c8"), 2.5 * s)
		ci.draw_line(p + Vector2(x - 4, -14) * s, p + Vector2(x + 4, -14) * s, a, 2.5 * s)

static func _bones(ci: CanvasItem, p: Vector2, s: float) -> void:
	for i in range(5):
		var x := -14.0 + i * 7.0
		var y := -3.0 - float(i % 2) * 5.0
		ci.draw_line(p + Vector2(x - 6, y) * s, p + Vector2(x + 6, y - 2) * s, BONE, 2.5 * s)
		ci.draw_circle(p + Vector2(x - 6, y) * s, 2 * s, BONE)
		ci.draw_circle(p + Vector2(x + 6, y - 2) * s, 2 * s, BONE)
	_skull(ci, p + Vector2(-2, -9) * s, s)

static func _cage(ci: CanvasItem, p: Vector2, s: float) -> void:
	var c := p + Vector2(0, -20) * s
	ci.draw_line(c + Vector2(0, -30) * s, c + Vector2(0, -20) * s, IRON, 1.5 * s)
	ci.draw_arc(c + Vector2(0, -8) * s, 12 * s, PI, TAU, 12, IRON, 2 * s)
	for i in range(5):
		var x := -12.0 + i * 6.0
		ci.draw_line(c + Vector2(x, -8) * s, c + Vector2(x, 14) * s, IRON, 1.5 * s)
	ci.draw_line(c + Vector2(-13, 14) * s, c + Vector2(13, 14) * s, IRON, 2.5 * s)

static func _raven(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float) -> void:
	var hop := maxf(0.0, sin(t * 2.0 + seed * 7.0)) * 2.0 * s
	var c := p + Vector2(0, -8) * s - Vector2(0, hop)
	ci.draw_circle(c, 6 * s, Color("15141a"))
	ci.draw_circle(c + Vector2(5, -5) * s, 3.5 * s, Color("15141a"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(8, -6) * s, c + Vector2(13, -4) * s, c + Vector2(8, -3) * s]), Color("504a40"))
	ci.draw_circle(c + Vector2(6, -6) * s, 0.9 * s, Color("ff3030"))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 0) * s, c + Vector2(-12, 3) * s, c + Vector2(-4, 4) * s]), Color("0c0b10"))

static func _vault(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-20, -46) * s, Vector2(40, 46) * s), IRON_DARK)
	ci.draw_rect(Rect2(p + Vector2(-17, -43) * s, Vector2(34, 40) * s), IRON)
	ci.draw_circle(p + Vector2(0, -23) * s, 9 * s, IRON_DARK)
	ci.draw_arc(p + Vector2(0, -23) * s, 7 * s, 0, TAU, 12, a, 2 * s)
	for i in range(4):
		var ang := float(i) * PI * 0.5 + 0.4
		ci.draw_line(p + Vector2(0, -23) * s, p + Vector2(0, -23) * s + Vector2(cos(ang), sin(ang)) * 7.0 * s, a, 1.5 * s)

static func _plant(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color, seed: float) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 0) * s, p + Vector2(-11, -14) * s, p + Vector2(11, -14) * s, p + Vector2(9, 0) * s]), STONE)
	var sway := sin(t * 1.2 + seed * 3.0) * 3.0
	for i in range(5):
		var ang := -PI * 0.5 + (float(i) - 2.0) * 0.38
		var tip := p + Vector2(0, -14) * s + Vector2(cos(ang) * 22.0 + sway, sin(ang) * 30.0) * s
		ci.draw_line(p + Vector2(0, -14) * s, tip, a.darkened(0.35), 2.5 * s)
		ci.draw_circle(tip, 3.0 * s, a.darkened(0.1) if i % 2 == 0 else Color("8a2a5a"))

static func _statue(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-12, -12) * s, Vector2(24, 12) * s), STONE_DARK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -12) * s, p + Vector2(-7, -48) * s, p + Vector2(7, -48) * s, p + Vector2(9, -12) * s]), STONE)
	ci.draw_circle(p + Vector2(0, -54) * s, 7 * s, STONE)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -54) * s, p + Vector2(0, -66) * s, p + Vector2(8, -54) * s, p + Vector2(0, -50) * s]), STONE_DARK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -44) * s, p + Vector2(-24, -60) * s, p + Vector2(-18, -36) * s]), STONE_DARK)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(7, -44) * s, p + Vector2(24, -60) * s, p + Vector2(18, -36) * s]), STONE_DARK)

static func _altar(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-24, -22) * s, Vector2(48, 22) * s), STONE_DARK)
	ci.draw_rect(Rect2(p + Vector2(-27, -26) * s, Vector2(54, 5) * s), STONE)
	ci.draw_rect(Rect2(p + Vector2(-27, -24) * s, Vector2(54, 2) * s), a.darkened(0.3))
	var f := 0.6 + 0.4 * sin(t * 1.7)
	glow(ci, p + Vector2(0, -34) * s, 16 * s, a, 0.5 * f)
	ci.draw_circle(p + Vector2(0, -34) * s, 5 * s, a.lightened(0.2))

static func _pool(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	var w := 46.0
	ci.draw_rect(Rect2(p + Vector2(-w - 4, -16) * s, Vector2(w * 2 + 8, 16) * s), STONE_DARK)
	ci.draw_rect(Rect2(p + Vector2(-w, -14) * s, Vector2(w * 2, 12) * s), a.darkened(0.25))
	for i in range(6):
		var x := -w + 6.0 + i * (w * 2.0 - 12.0) / 5.0
		var y := -14.0 + sin(t * 2.0 + i) * 1.2
		ci.draw_line(p + Vector2(x - 4, y) * s, p + Vector2(x + 4, y) * s, a.lightened(0.35), 1.5 * s)
	for i in range(3):
		var ph := fmod(t * 0.4 + float(i) * 0.33, 1.0)
		ci.draw_circle(p + Vector2(-20 + i * 20, -20 - ph * 26) * s, (4.0 - ph * 2.0) * s, Color(1, 1, 1, 0.12 * (1.0 - ph)))

static func _lute(ci: CanvasItem, p: Vector2, s: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-2, -18) * s, Vector2(4, 18) * s), WOOD_DARK)
	var c := p + Vector2(0, -36) * s
	ci.draw_circle(c + Vector2(0, 6) * s, 10 * s, WOOD)
	ci.draw_circle(c + Vector2(0, 6) * s, 3 * s, WOOD_DARK)
	ci.draw_line(c, c + Vector2(14, -26) * s, WOOD_DARK, 3 * s)
	ci.draw_line(c + Vector2(0, 6) * s, c + Vector2(14, -26) * s, a.lightened(0.3), 0.8)

static func _well(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-24, -24) * s, Vector2(48, 24) * s), STONE)
	for i in range(4):
		ci.draw_line(p + Vector2(-24 + i * 12, -24) * s, p + Vector2(-24 + i * 12, 0) * s, STONE_DARK, 1.5)
	ci.draw_line(p + Vector2(-24, -12) * s, p + Vector2(24, -12) * s, STONE_DARK, 1.5)
	var f := 0.6 + 0.4 * sin(t * 2.5)
	ci.draw_rect(Rect2(p + Vector2(-20, -28) * s, Vector2(40, 5) * s), a)
	glow(ci, p + Vector2(0, -34) * s, 26 * s, a, 0.5 * f)
	for i in range(4):
		var ph := fmod(t * 0.5 + float(i) * 0.25, 1.0)
		ci.draw_circle(p + Vector2(-12 + i * 8, -30 - ph * 40) * s, 2.0 * s, Color(a.r, a.g, a.b, 1.0 - ph))

static func _furnace(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-30, -64) * s, Vector2(60, 64) * s), STONE_DARK)
	ci.draw_rect(Rect2(p + Vector2(-10, -96) * s, Vector2(20, 32) * s), STONE_DARK)
	ci.draw_circle(p + Vector2(0, -30) * s, 18 * s, Color("200808"))
	ci.draw_rect(Rect2(p + Vector2(-18, -30) * s, Vector2(36, 26) * s), Color("200808"))
	for i in range(4):
		flame(ci, p + Vector2(-12 + i * 8, -6) * s, s * 1.6, t, seed + i, Color("ff6a2a"))
	glow(ci, p + Vector2(0, -28) * s, 22 * s, Color("ff6a2a"), 0.5)
	# soul wisps entering the forge
	for i in range(3):
		var ph := fmod(t * 0.35 + float(i) * 0.33 + seed, 1.0)
		ci.draw_circle(p + Vector2(-40 + ph * 40, -60 + ph * 30) * s, 2.5 * s, Color(SOUL.r, SOUL.g, SOUL.b, 1.0 - ph))

static func _tank(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color, seed: float) -> void:
	ci.draw_rect(Rect2(p + Vector2(-18, -60) * s, Vector2(36, 60) * s), IRON_DARK)
	ci.draw_rect(Rect2(p + Vector2(-14, -56) * s, Vector2(28, 52) * s), Color("1a0a0e"))
	var level := 0.55 + 0.15 * sin(t * 0.8 + seed * 2.0)
	var h := 52.0 * level
	ci.draw_rect(Rect2(p + Vector2(-14, -4 - h) * s, Vector2(28, h) * s), a.darkened(0.2))
	ci.draw_rect(Rect2(p + Vector2(-14, -4 - h) * s, Vector2(28, 2) * s), a.lightened(0.25))
	for y in [-50.0, -30.0, -10.0]:
		ci.draw_rect(Rect2(p + Vector2(-19, y) * s, Vector2(38, 3) * s), IRON)

static func _pump(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-26, -30) * s, Vector2(52, 30) * s), IRON_DARK)
	var pist := sin(t * 3.0) * 10.0
	ci.draw_rect(Rect2(p + Vector2(-6, -70 + pist) * s, Vector2(12, 40) * s), IRON)
	ci.draw_rect(Rect2(p + Vector2(-30, -78) * s, Vector2(60, 8) * s), IRON_DARK)
	ci.draw_line(p + Vector2(26, -18) * s, p + Vector2(46, -18) * s, a.darkened(0.2), 5 * s)
	var drip := fmod(t, 1.0)
	ci.draw_circle(p + Vector2(46, -14 + drip * 12) * s, 2.5 * s, a)
	_skull(ci, p + Vector2(-14, -10) * s, s * 0.9)

static func _rune_circle(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	var c := p + Vector2(0, -6) * s
	var f := 0.6 + 0.4 * sin(t * 1.6)
	glow(ci, c + Vector2(0, -24) * s, 24 * s, a, 0.35 * f)
	var scl := Vector2(1.0, 0.3)
	var pts := PackedVector2Array()
	for i in range(33):
		var ang := float(i) / 32.0 * TAU + t * 0.5
		pts.append(c + Vector2(cos(ang), sin(ang)) * scl * 50.0 * s)
	ci.draw_polyline(pts, Color(a.r, a.g, a.b, f), 2.0 * s)
	for i in range(5):
		var ang := float(i) / 5.0 * TAU + t * 0.5
		var ang2 := float(i + 2) / 5.0 * TAU + t * 0.5
		ci.draw_line(c + Vector2(cos(ang), sin(ang)) * scl * 50.0 * s, c + Vector2(cos(ang2), sin(ang2)) * scl * 50.0 * s, Color(a.r, a.g, a.b, 0.7 * f), 1.5 * s)
	for i in range(4):
		var ph := fmod(t * 0.4 + float(i) * 0.25, 1.0)
		ci.draw_rect(Rect2(c + Vector2(-30 + i * 20, -10 - ph * 60) * s, Vector2(3, 3) * s), Color(a.r, a.g, a.b, 1.0 - ph))

static func _gargoyle(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float) -> void:
	var c := p + Vector2(0, -18) * s
	ci.draw_rect(Rect2(p + Vector2(-12, -6) * s, Vector2(24, 6) * s), STONE_DARK)
	var flap := sin(t * 3.0 + seed * 3.0) * 6.0
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -4) * s, c + Vector2(-26, -18 - flap) * s, c + Vector2(-18, 4) * s]), STONE_DARK)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(6, -4) * s, c + Vector2(26, -18 - flap) * s, c + Vector2(18, 4) * s]), STONE_DARK)
	ci.draw_circle(c, 10 * s, STONE)
	ci.draw_circle(c + Vector2(0, -12) * s, 7 * s, STONE)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -16) * s, c + Vector2(-9, -26) * s, c + Vector2(-2, -18) * s]), STONE)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(6, -16) * s, c + Vector2(9, -26) * s, c + Vector2(2, -18) * s]), STONE)
	ci.draw_circle(c + Vector2(-2.5, -13) * s, 1.3 * s, Color("ff4a2a"))
	ci.draw_circle(c + Vector2(2.5, -13) * s, 1.3 * s, Color("ff4a2a"))

static func _gate(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	var w := 60.0
	var h := 86.0
	ci.draw_rect(Rect2(p + Vector2(-w - 10, -h) * s, Vector2(10, h) * s), STONE)
	ci.draw_rect(Rect2(p + Vector2(w, -h) * s, Vector2(10, h) * s), STONE)
	ci.draw_arc(p + Vector2(0, -h + 20) * s, (w + 5) * s, PI, TAU, 24, STONE, 10 * s)
	var f := 0.6 + 0.4 * sin(t * 1.3)
	ci.draw_rect(Rect2(p + Vector2(-w, -h + 20) * s, Vector2(w * 2, h - 20) * s), Color("0a0e08"))
	ci.draw_circle(p + Vector2(0, -h + 20) * s, w * s, Color("0a0e08"))
	glow(ci, p + Vector2(0, -40) * s, 26 * s, a, 0.45 * f)
	# portcullis
	for i in range(7):
		var x := -w + 8.0 + i * (w * 2.0 - 16.0) / 6.0
		ci.draw_line(p + Vector2(x, -h + 6) * s, p + Vector2(x, 0) * s, IRON, 2.5 * s)
	for y in [-60.0, -30.0]:
		ci.draw_line(p + Vector2(-w, y) * s, p + Vector2(w, y) * s, IRON, 2.5 * s)
	_skull(ci, p + Vector2(0, -h - 6) * s, s * 1.3)

static func _torch(ci: CanvasItem, p: Vector2, s: float, t: float, seed: float) -> void:
	ci.draw_line(p + Vector2(-6, 0) * s, p + Vector2(0, -14) * s, IRON, 2.5 * s)
	ci.draw_rect(Rect2(p + Vector2(-4, -20) * s, Vector2(8, 7) * s), WOOD_DARK)
	flame(ci, p + Vector2(0, -20) * s, s * 1.5, t, seed)

static func _relic_case(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-16, -26) * s, Vector2(32, 26) * s), WOOD_DARK)
	ci.draw_rect(Rect2(p + Vector2(-14, -58) * s, Vector2(28, 32) * s), Color(0.6, 0.7, 0.8, 0.18))
	ci.draw_rect(Rect2(p + Vector2(-14, -58) * s, Vector2(28, 32) * s), Color(0.8, 0.85, 0.9, 0.5), false, 1.5)
	var f := 0.7 + 0.3 * sin(t * 2.0 + p.x)
	glow(ci, p + Vector2(0, -42) * s, 12 * s, a, 0.4 * f)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -30) * s, p + Vector2(-4, -46) * s, p + Vector2(4, -46) * s, p + Vector2(6, -30) * s]), a)
	ci.draw_circle(p + Vector2(0, -48) * s, 4 * s, a.lightened(0.3))

static func _moon(ci: CanvasItem, p: Vector2, s: float, t: float, a: Color) -> void:
	var c := p + Vector2(0, -10) * s
	var f := 0.8 + 0.2 * sin(t * 0.8)
	glow(ci, c, 30 * s, a, 0.5 * f)
	ci.draw_circle(c, 14 * s, a.lerp(Color("ffe0d0"), 0.35))
	ci.draw_circle(c + Vector2(-4, -3) * s, 3 * s, a.darkened(0.15))
	ci.draw_circle(c + Vector2(5, 4) * s, 2 * s, a.darkened(0.15))

# ------------------------------------------------------------------ characters
## Hooded resident sprite. kind changes the robe colour; walking animates legs.
static func resident(ci: CanvasItem, p: Vector2, s: float, t: float, robe: Color, facing: float, walking: bool) -> void:
	var step := sin(t * 10.0) * 2.5 if walking else 0.0
	ci.draw_line(p + Vector2(-2, -6) * s, p + Vector2(-2 + step, 0) * s, Color("1a1418"), 2.0 * s)
	ci.draw_line(p + Vector2(2, -6) * s, p + Vector2(2 - step, 0) * s, Color("1a1418"), 2.0 * s)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -5) * s, p + Vector2(-4, -20) * s, p + Vector2(4, -20) * s, p + Vector2(6, -5) * s]), robe)
	ci.draw_circle(p + Vector2(0, -22) * s, 5 * s, robe.darkened(0.2))
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -22) * s, p + Vector2(0, -31) * s, p + Vector2(5, -22) * s]), robe.darkened(0.2))
	ci.draw_circle(p + Vector2(1.5 * facing, -22) * s, 2.6 * s, Color("0c0a0e"))
	ci.draw_circle(p + Vector2(2.6 * facing, -22.5) * s, 0.8 * s, Color("ffd060"))

static func bat(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var f := sin(t * 18.0) * 5.0
	var col := Color("0c0810")
	ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(-9, -4 - f) * s, p + Vector2(-5, 1) * s]), col)
	ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(9, -4 - f) * s, p + Vector2(5, 1) * s]), col)
	ci.draw_circle(p, 2.5 * s, col)

## Gargoyle builder flying to a construction site.
static func builder(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	_gargoyle(ci, p + Vector2(0, 18) * s, s * 0.7, t, p.x)
	ci.draw_line(p + Vector2(0, 8) * s, p + Vector2(0, 22) * s, Color("6a6070"), 1.0)
	ci.draw_rect(Rect2(p + Vector2(-6, 22) * s, Vector2(12, 8) * s), STONE)

## Emergency overlays.
static func emergency(ci: CanvasItem, rect: Rect2, kind: String, t: float) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 8.0)
	ci.draw_rect(rect, Color(0.8, 0.05, 0.1, 0.18 + 0.12 * pulse))
	ci.draw_rect(rect, Color(1.0, 0.2, 0.2, 0.6 + 0.4 * pulse), false, 3.0)
	match kind:
		"hellfire":
			var n := int(rect.size.x / 22.0)
			for i in range(n):
				flame(ci, Vector2(rect.position.x + 11.0 + i * 22.0, rect.end.y - 4.0), 2.2, t, float(i), Color("ff3a10"))
		"ghoul":
			for i in range(3):
				var x := rect.position.x + rect.size.x * (0.2 + 0.3 * i) + sin(t * 2.0 + i) * 10.0
				resident(ci, Vector2(x, rect.end.y - 4.0), 1.2, t, Color("4a7a3a"), 1.0 if i % 2 == 0 else -1.0, true)
		"poltergeist":
			for i in range(4):
				var ang := t * 3.0 + float(i) * TAU / 4.0
				var c := rect.get_center() + Vector2(cos(ang) * rect.size.x * 0.3, sin(ang) * 20.0)
				ci.draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color("c8b8ff", 0.8))
		"blood_leak":
			var n := int(rect.size.x / 30.0)
			for i in range(n):
				var ph := fmod(t * 0.8 + float(i) * 0.37, 1.0)
				var x := rect.position.x + 15.0 + i * 30.0
				ci.draw_circle(Vector2(x, rect.position.y + 12.0 + ph * (rect.size.y - 20.0)), 3.0, BLOOD)
			ci.draw_rect(Rect2(rect.position.x, rect.end.y - 8.0, rect.size.x, 8.0), BLOOD)
