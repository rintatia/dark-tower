extends Control
## Diagnostic entry (Android "diag" build): autoloads run, the tower UI does not.

func _ready() -> void:
	var l := Label.new()
	l.text = "Dark Tower systems OK\nRooms: %d  Items: %d\nLevel %d  Gold %d\n%s" % [Game.rooms_data.size(), Game.items_data.size(), Game.tower_level, int(Game.gold), RenderingServer.get_video_adapter_name()]
	l.add_theme_font_size_override("font_size", 34)
	l.position = Vector2(30, 400)
	add_child(l)
