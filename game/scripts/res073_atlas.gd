extends RefCounted

static func draw(layer: Node2D, pages: Array, frames: Array, frame: int,
		origin: Vector2, scale := 1.0, facing := 1.0, angle := 0.0) -> void:
	if frame < 0 or frame >= frames.size() or frames[frame].is_empty():
		return
	var cell: Array = frames[frame]
	var size := Vector2(cell[3], cell[4])
	layer.draw_set_transform(origin, angle, Vector2(facing, 1.0) * scale)
	layer.draw_texture_rect_region(pages[cell[0]], Rect2(Vector2(cell[5], cell[6]), size),
		Rect2(Vector2(cell[1], cell[2]), size))
	layer.draw_set_transform_matrix(Transform2D.IDENTITY)
