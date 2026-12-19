extends Node2D
## Draws every folk in a grid and saves screenshots/folk_gallery.png.
var t := 0.0
func _ready() -> void:
	Season.force = 1
	Season.force_new_year = 0
var frames := 0
func _process(d: float) -> void:
	t += d
	frames += 1
	queue_redraw()
	if frames == 300:
		get_viewport().get_texture().get_image().save_png("res://screenshots/folk_gallery.png")
		get_tree().quit()
func _draw() -> void:
	draw_rect(Rect2(0, 0, 1440, 1280), Color("1a1a3a"))
	var ids := Races.ids()
	var cols := 12
	for i in range(ids.size()):
		var x := 60.0 + float(i % cols) * 110.0
		var y := 130.0 + float(i / cols) * 150.0
		draw_rect(Rect2(x - 50, y - 110, 100, 130), Color("24244a"))
		Races.draw(self, String(ids[i]), Vector2(x, y), 3.0, t, 1.0, false, float(i))
