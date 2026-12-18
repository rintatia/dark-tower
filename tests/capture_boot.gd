extends Node
var frames := 0
func _process(_d: float) -> void:
	frames += 1
	if frames == 40:
		get_viewport().get_texture().get_image().save_png("res://screenshots/loading.png")
		get_tree().quit()
