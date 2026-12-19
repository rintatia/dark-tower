extends Control
## Loading screen: pixel-art tower under a blood moon, progress bar and tips.
## Loads the main scene in the background, then fades into it.

const MAIN := "res://scenes/main.tscn"
const MIN_TIME := 2.2
const PX := 6.0
const TIPS := [
	"Tip: Rooms that like each other earn +25% when side by side or stacked.",
	"Tip: Mana and Blood come only from the crypts. Run short and everything slows.",
	"Tip: Any two items can be brewed together. Matched rarities climb higher.",
	"Tip: Vampires pay more rent at night.",
	"Tip: Every Tower Level unlocks new buildings.",
	"Tip: Sell 'HOT' items at the Black Market for extra gold.",
	"Tip: Retreat from the catacombs before you fall, or lose half your loot.",
]

var t: float = 0.0
var progress: float = 0.0
var font: Font
var title_font: Font
var tip: String
var _done: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font = load("res://fonts/Nunito-ExtraBold.woff2")
	title_font = load("res://fonts/GrenzeGotisch-Bold.woff2")
	tip = TIPS[randi() % TIPS.size()]

func _process(delta: float) -> void:
	t += delta
	progress = minf(1.0, t / MIN_TIME)
	queue_redraw()
	if not _done and t >= MIN_TIME:
		_done = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func() -> void: get_tree().change_scene_to_file(MAIN))

func _px(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(floorf(x / PX) * PX, floorf(y / PX) * PX, ceilf(w / PX) * PX, ceilf(h / PX) * PX), c)

func _draw() -> void:
	var w := size.x
	var h := size.y
	# sky bands (dithered gradient)
	var bands := [Color("07040e"), Color("0e0818"), Color("170a1e"), Color("220c20"), Color("2e0e20"), Color("3a1020")]
	var bh := h * 0.62 / float(bands.size())
	for i in range(bands.size()):
		_px(0, float(i) * bh, w, bh + PX, bands[i])
	for i in range(60):
		var sx := fmod(float(i) * 137.0, w)
		var sy := fmod(float(i) * 71.0, h * 0.5)
		if sin(t * 2.0 + float(i)) > -0.3:
			_px(sx, sy, PX, PX, Color(1, 0.9, 0.95, 0.7))
	# blood moon
	var mc := Vector2(w * 0.72, h * 0.2)
	for r in range(10, 0, -1):
		var rr := float(r) * PX * 1.4
		var a := 0.06 if r > 6 else 1.0
		var c := Color("ff3040") if r <= 6 else Color(1, 0.2, 0.25, a)
		for y in range(-r, r + 1):
			var half := sqrt(float(r * r - y * y))
			_px(mc.x - half * PX * 1.4, mc.y + float(y) * PX * 1.4, half * 2.0 * PX * 1.4, PX * 1.4, c if r <= 6 else Color(c.r, c.g, c.b, 0.08))
	_px(mc.x - 30, mc.y + 6, 12, 12, Color("c01828"))
	_px(mc.x + 18, mc.y - 24, 6, 6, Color("c01828"))
	_px(mc.x + 6, mc.y + 24, 18, 6, Color("c01828"))
	# tower silhouette
	var cx := w * 0.5
	var base := h * 0.66
	var dark := Color("0a0610")
	_px(cx - 90, base - 420, 180, 420, dark)
	_px(cx - 120, base - 300, 30, 300, dark)
	_px(cx + 90, base - 300, 30, 300, dark)
	for i in range(18):
		_px(cx - 18 + float(i) * 2.0 - 18.0, base - 420 - float(i) * 12.0, 72 - float(i) * 4.0, 12, dark)
	for i in range(6):
		_px(cx - 120 + float(i) * 48.0, base - 312, 24, 12, dark)
	# lit windows
	var wins := [Vector2(-50, -380), Vector2(26, -330), Vector2(-50, -270), Vector2(26, -210), Vector2(-50, -150), Vector2(26, -90)]
	var wc := [Color("ffb040"), Color("b070ff"), Color("7affd0"), Color("ff3a4a"), Color("ffb040"), Color("6ab0ff")]
	for i in range(wins.size()):
		var flick := 0.7 + 0.3 * sin(t * 3.0 + float(i) * 1.7)
		var c: Color = wc[i]
		_px(cx + wins[i].x, base + wins[i].y, 24, 30, Color(c.r, c.g, c.b, flick))
	_px(cx - 24, base - 60, 48, 60, Color("1a0e14"))
	# ground and graves
	_px(0, base, w, h - base, Color("120a0c"))
	for gx in [0.1, 0.22, 0.78, 0.9]:
		_px(w * gx, base - 30, 18, 30, Color("2a2430"))
		_px(w * gx + 6, base - 24, 6, 18, Color("120a0c"))
	# bats
	for i in range(3):
		var bx := fmod(t * (60.0 + float(i) * 25.0) + float(i) * 240.0, w + 80.0) - 40.0
		var by := h * 0.12 + float(i) * 50.0 + sin(t * 3.0 + float(i)) * 12.0
		var flap := 6.0 if fmod(t * 8.0 + float(i), 2.0) < 1.0 else 0.0
		_px(bx - 12, by - flap, 12, 6, dark)
		_px(bx, by, 6, 6, dark)
		_px(bx + 6, by - flap, 12, 6, dark)
	# title
	var title := "DARK TOWER"
	var ty := h * 0.74
	draw_string_outline(title_font, Vector2(0, ty), title, HORIZONTAL_ALIGNMENT_CENTER, w, 104, 18, Color("3a0010"))
	draw_string_outline(title_font, Vector2(0, ty), title, HORIZONTAL_ALIGNMENT_CENTER, w, 104, 8, Color("0c0810"))
	draw_string(title_font, Vector2(0, ty), title, HORIZONTAL_ALIGNMENT_CENTER, w, 104, Color("ffd0d8"))
	draw_string(font, Vector2(0, ty + 44), "a dark fantasy tower builder", HORIZONTAL_ALIGNMENT_CENTER, w, 24, Color("a898b8"))
	if Season.festive():
		var greet := ("Happy New Year %d!" % Season.new_year_number()) if Season.new_year() else "Merry Christmas!  Winter Festival"
		draw_string_outline(font, Vector2(0, ty + 86), greet, HORIZONTAL_ALIGNMENT_CENTER, w, 28, 6, Color("0c0810"))
		draw_string(font, Vector2(0, ty + 86), greet, HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color("ff6070").lerp(Color("7affa0"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.003)))
		for i in range(60):
			var sx := fmod(float(i) * 131.0 + sin(Time.get_ticks_msec() * 0.001 + float(i)) * 12.0, w)
			var sy := fmod(float(i) * 97.0 + Time.get_ticks_msec() * 0.04 * (0.6 + float(i % 5) * 0.15), size.y)
			draw_rect(Rect2(sx, sy, 3, 3), Color(1, 1, 1, 0.7))
	# progress bar
	var bar := Rect2(w * 0.15, h * 0.84, w * 0.7, 30)
	draw_rect(bar.grow(6), Color("0c0810"))
	draw_rect(bar.grow(3), Color("3a2a48"))
	draw_rect(bar, Color("0e0a12"))
	var fillw := floorf(bar.size.x * progress / PX) * PX
	draw_rect(Rect2(bar.position, Vector2(fillw, bar.size.y)), Color("9a2ad0"))
	draw_rect(Rect2(bar.position, Vector2(fillw, PX)), Color("d090ff"))
	draw_string(font, Vector2(0, bar.end.y + 40), "Summoning the tower... %d%%" % int(progress * 100.0), HORIZONTAL_ALIGNMENT_CENTER, w, 22, Color("e8d8ff"))
	draw_multiline_string(font, Vector2(w * 0.08, h * 0.93), tip, HORIZONTAL_ALIGNMENT_CENTER, w * 0.84, 18, 3, Color("8a7a98"))
