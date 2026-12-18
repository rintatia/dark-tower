extends Control

func _ready() -> void:
	var l := Label.new()
	l.text = "Godot engine OK\n%s\n%s\n%s" % [Engine.get_version_info().string, OS.get_name(), RenderingServer.get_video_adapter_name()]
	l.add_theme_font_size_override("font_size", 40)
	l.position = Vector2(40, 400)
	add_child(l)
