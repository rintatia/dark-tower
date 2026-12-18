extends Control
## Small live thumbnail of a room's unique design, used in the build menu.

var room_id: String = ""
var _t: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var d := Game.room_def(room_id)
	if d.is_empty():
		return
	var wall := Color(String(d.get("wall", "#2a2430")))
	var accent := Color(String(d.get("accent", "#ffffff")))
	var w := float(Game.room_width(room_id))
	# render at native room size then scale down to the control
	var native := Vector2(186.0 * w, 130.0)
	var sc := minf(size.x / native.x, size.y / native.y)
	var off := (size - native * sc) * 0.5
	draw_set_transform(off, 0.0, Vector2(sc, sc))
	draw_rect(Rect2(Vector2.ZERO, native), wall)
	for i in range(9):
		draw_line(Vector2(0, i * 16.0), Vector2(native.x, i * 16.0), wall.darkened(0.25), 1.0)
	DarkArt.glow(self, native * 0.5 + Vector2(0, 10), minf(native.x * 0.3, 42.0), accent, 0.16)
	draw_rect(Rect2(0, native.y - 22.0, native.x, 14.0), wall.darkened(0.35))
	var seed := 1.0
	for pr in d.get("props", []):
		var arr: Array = pr
		var px := float(arr[1]) * native.x
		var py := (native.y - 8.0) - (1.0 - float(arr[2])) * (native.y - 8.0)
		DarkArt.prop(self, String(arr[0]), Vector2(px, py), 1.0, _t, accent, seed)
		seed += 1.7
	draw_rect(Rect2(0, native.y - 8.0, native.x, 8.0), Color("1c1820"))
	draw_rect(Rect2(Vector2.ZERO, native), accent.darkened(0.2), false, 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
