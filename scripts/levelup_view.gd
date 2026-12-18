extends Control
## Full-screen Tower Level celebration: light rays, pixel confetti, a huge
## pixel star with the level number, rewards, newly unlocked buildings.

signal collected

const PixelFrame := preload("res://scripts/pixel_frame.gd")
const RoomPreview := preload("res://scripts/room_preview.gd")

var level: int = 1
var unlocked: Array = []
var gold_reward: float = 0.0
var shard_reward: int = 1
var t: float = 0.0
var confetti: Array = []
var font: Font

const STAR := [
	"......kk......",
	".....kyyk.....",
	".....kyyk.....",
	"....kywyyk....",
	"kkkkkywyyykkkk",
	"kyyyyywyyyyyok",
	".kyyyyyyyyyok.",
	"..kyyyyyyyok..",
	"...kyyyyyok...",
	"...kyyyyyyok..",
	"..kyyyokyyyok.",
	"..kyyok.kyyok.",
	".kyok....kyok.",
	".kkk......kkk.",
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	font = load("res://fonts/Nunito-ExtraBold.woff2")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cols := [Color("ff5a7a"), Color("ffd84a"), Color("7affd0"), Color("b070ff"), Color("6ab0ff"), Color("ff9040")]
	for i in range(90):
		confetti.append({
			"x": rng.randf_range(0.0, 720.0), "y": rng.randf_range(-1300.0, 0.0),
			"vy": rng.randf_range(90.0, 220.0), "vx": rng.randf_range(-30.0, 30.0),
			"c": cols[rng.randi_range(0, cols.size() - 1)], "ph": rng.randf() * TAU, "w": rng.randi_range(1, 3),
		})
	_build()

func _build() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = size.y * 0.0
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 12)
	v.offset_bottom = -90
	v.offset_left = 40
	v.offset_right = -40
	add_child(v)
	var title := Label.new()
	title.text = "LEVEL %d!" % level
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color("ffd84a"))
	title.add_theme_color_override("font_outline_color", Color("a02010"))
	title.add_theme_constant_override("outline_size", 16)
	v.add_child(title)
	var sub := Label.new()
	sub.text = "Your tower grows darker and grander. XP comes from new rooms, floors, crypts, quests, hunts, harvests and alchemy."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color("d8c8e8"))
	v.add_child(sub)
	var rew := HBoxContainer.new()
	rew.alignment = BoxContainer.ALIGNMENT_CENTER
	rew.add_theme_constant_override("separation", 16)
	rew.add_child(_chip("coin", "+%s" % _fmt(gold_reward), Color("ffd84a")))
	rew.add_child(_chip("shard", "+%d" % shard_reward, Color("7affd0")))
	rew.add_child(_chip("torch", "refilled", Color("ffb060")))
	v.add_child(rew)
	if not unlocked.is_empty():
		var u := Label.new()
		u.text = "UNLOCKED"
		u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		u.add_theme_font_size_override("font_size", 22)
		u.add_theme_color_override("font_color", Color("8a7a9a"))
		v.add_child(u)
		var g := HBoxContainer.new()
		g.alignment = BoxContainer.ALIGNMENT_CENTER
		g.add_theme_constant_override("separation", 10)
		var shown := 0
		for id in unlocked:
			if shown >= 4:
				break
			shown += 1
			var d := Game.room_def(String(id))
			if d.is_empty():
				continue
			var tile := VBoxContainer.new()
			tile.custom_minimum_size = Vector2(140, 0)
			tile.add_theme_constant_override("separation", 4)
			var box := PanelContainer.new()
			box.add_theme_stylebox_override("panel", PixelUI.box(Color(String(d["wall"])).darkened(0.2), Color(String(d["accent"])).darkened(0.2), Color("0a070c"), 4))
			var p: Control = RoomPreview.new()
			p.set("room_id", String(id))
			var frame: SubViewportContainer = PixelFrame.new()
			frame.setup(p, Vector2(128, 90))
			box.add_child(frame)
			tile.add_child(box)
			var nl := Label.new()
			nl.text = String(d["name"])
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nl.add_theme_font_size_override("font_size", 14)
			tile.add_child(nl)
			g.add_child(tile)
		v.add_child(g)
		if unlocked.size() > 4:
			var more := Label.new()
			more.text = "+%d more in the Build menu" % (unlocked.size() - 4)
			more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			more.add_theme_font_size_override("font_size", 15)
			v.add_child(more)
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0, 84)
	btn.add_theme_stylebox_override("normal", PixelUI.box(Color("3a9a4a"), Color("7ae08a"), Color("1e5a2a")))
	btn.add_theme_stylebox_override("hover", PixelUI.box(Color("4aaa5a"), Color("8af09a"), Color("2a6a3a")))
	btn.add_theme_stylebox_override("pressed", PixelUI.box(Color("1e5a2a"), Color("1e5a2a"), Color("3a9a4a")))
	PixelUI.center_content(btn, "COLLECT", null, 34)
	btn.pressed.connect(func() -> void:
		Sfx.play("coin")
		collected.emit())
	v.add_child(btn)

func _chip(icon: String, text: String, col: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", PixelUI.box(Color("1a1428"), Color("2e2440"), Color("0a070c"), 8))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	var tr := TextureRect.new()
	tr.texture = PixelUI.icon_texture(icon, 3)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	h.add_child(tr)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	p.add_child(h)
	return p

func _fmt(v: float) -> String:
	if v >= 1_000_000.0:
		return "%.1fM" % (v / 1_000_000.0)
	if v >= 10_000.0:
		return "%.1fK" % (v / 1000.0)
	return str(int(v))

func _process(delta: float) -> void:
	t += delta
	for c in confetti:
		c["y"] = float(c["y"]) + float(c["vy"]) * delta
		c["x"] = float(c["x"]) + float(c["vx"]) * delta + sin(t * 3.0 + float(c["ph"])) * 0.6
		if float(c["y"]) > size.y + 20.0:
			c["y"] = -20.0
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a0814"))
	var c := Vector2(w * 0.5, h * 0.36)
	# rotating light rays
	for i in range(14):
		var a0 := t * 0.25 + float(i) * TAU / 14.0
		var a1 := a0 + TAU / 28.0
		draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * 1400.0, c + Vector2(cos(a1), sin(a1)) * 1400.0]), Color(0.35, 0.3, 0.6, 0.18))
	for r in range(6, 0, -1):
		draw_circle(c, float(r) * 45.0, Color(0.5, 0.4, 0.8, 0.05))
	# pixel star
	var px := 18.0 + sin(t * 4.0) * 0.6
	var pop := minf(1.0, t * 3.0)
	px *= 0.6 + 0.4 * pop
	var sw := 14.0 * px
	var origin := c - Vector2(sw, sw) * 0.5
	for y in range(STAR.size()):
		var row := String(STAR[y])
		for x in range(row.length()):
			var ch := row[x]
			if ch == ".":
				continue
			var col := Color("0c0810")
			match ch:
				"y": col = Color("ffd030")
				"o": col = Color("f08a20")
				"w": col = Color("fff4c0")
			draw_rect(Rect2(origin + Vector2(x, y) * px, Vector2(px + 0.5, px + 0.5)), col)
	var num := str(level)
	var fs := 96 if num.length() <= 2 else (72 if num.length() == 3 else 54)
	draw_string_outline(font, c + Vector2(-200, fs * 0.35), num, HORIZONTAL_ALIGNMENT_CENTER, 400, fs, 14, Color("fff0a0"))
	draw_string(font, c + Vector2(-200, fs * 0.35), num, HORIZONTAL_ALIGNMENT_CENTER, 400, fs, Color("6a2a10"))
	# confetti
	for cf in confetti:
		var wv := int(cf["w"])
		var cc: Color = cf["c"]
		var wob := sin(t * 6.0 + float(cf["ph"]))
		draw_rect(Rect2(float(cf["x"]), float(cf["y"]), 4.0 * float(wv) * absf(wob) + 3.0, 6.0), cc)
