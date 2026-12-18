extends Control
## Pixel-art farm plot: soil, tombstone, and a crop that grows in stages.

var plot_index: int = 0
var _t: float = 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("1a1220"))
	draw_rect(Rect2(0, 0, w, h * 0.55), Color("221838"))
	for i in range(5):
		draw_rect(Rect2(fmod(float(i) * 23.0 + _t * 2.0, w), 2.0 + float(i % 3) * 3.0, 1, 1), Color(1, 1, 1, 0.5))
	# tombstone
	var ts := Vector2(w * 0.85, h * 0.62)
	draw_rect(Rect2(ts + Vector2(-5, -12), Vector2(10, 12)), Color("4a4652"))
	draw_rect(Rect2(ts + Vector2(-4, -14), Vector2(8, 2)), Color("4a4652"))
	draw_rect(Rect2(ts + Vector2(-1, -11), Vector2(2, 6)), Color("2a2730"))
	draw_rect(Rect2(ts + Vector2(-3, -9), Vector2(6, 2)), Color("2a2730"))
	# soil
	var soil := Rect2(w * 0.08, h * 0.6, w * 0.7, h * 0.3)
	draw_rect(soil, Color("3a2418"))
	draw_rect(Rect2(soil.position, Vector2(soil.size.x, 2)), Color("5a3a24"))
	for i in range(4):
		draw_rect(Rect2(soil.position.x + 3.0 + float(i) * soil.size.x / 4.0, soil.position.y + 5.0, soil.size.x / 4.0 - 6.0, 1), Color("24160c"))
	if plot_index >= Game.plots.size():
		return
	var p: Dictionary = Game.plots[plot_index]
	var seed := String(p["seed"])
	if seed == "":
		return
	var s := Game.item_def(seed)
	var crop := Game.item_def(String(s.get("grows", "")))
	var col := Color(String(crop.get("color", "#6ad06a")))
	var prog := 1.0 - float(p["left"]) / maxf(1.0, float(p["total"]))
	var stem := Color("3a7a3a")
	for i in range(3):
		var base := Vector2(soil.position.x + soil.size.x * (0.2 + 0.3 * float(i)), soil.position.y)
		var sway := roundf(sin(_t * 1.5 + float(i)) * 0.6)
		var ht := roundf(3.0 + prog * 10.0)
		draw_rect(Rect2(base + Vector2(sway, -ht), Vector2(1, ht)), stem)
		if prog > 0.3:
			draw_rect(Rect2(base + Vector2(sway - 2, -ht * 0.6), Vector2(2, 1)), stem.lightened(0.2))
			draw_rect(Rect2(base + Vector2(sway + 1, -ht * 0.45), Vector2(2, 1)), stem.lightened(0.2))
		if prog > 0.65:
			var r := 1.0 if prog < 1.0 else 2.0
			draw_rect(Rect2(base + Vector2(sway - r, -ht - r), Vector2(r * 2 + 1, r * 2 + 1)), col)
	if prog >= 1.0:
		var blink := 0.5 + 0.5 * sin(_t * 6.0)
		draw_rect(Rect2(soil.get_center() + Vector2(0, -h * 0.45), Vector2(2, 2)), Color(1, 1, 0.6, blink))
		draw_rect(Rect2(soil.get_center() + Vector2(-10, -h * 0.35), Vector2(1, 1)), Color(1, 1, 0.6, 1.0 - blink))
