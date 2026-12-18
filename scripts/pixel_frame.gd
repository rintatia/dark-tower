extends SubViewportContainer
## Hosts any Control inside a 1/3-resolution SubViewport so it renders as
## crisp, chunky pixel art (used for room previews and farm plots).

var view: SubViewport

func setup(content: Control, min_size: Vector2) -> void:
	custom_minimum_size = min_size
	stretch = true
	stretch_shrink = 3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view = SubViewport.new()
	view.transparent_bg = true
	view.gui_disable_input = true
	view.snap_2d_vertices_to_pixel = true
	add_child(view)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(content)
