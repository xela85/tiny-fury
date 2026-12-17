extends RefCounted
## Draws a painted horizontal bar (rounded ends) at any length: both ends keep
## their shape, only the middle stretches.


static func bar(ci: CanvasItem, picture: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	var size := Vector2(picture.get_size())
	var cap := size.y
	var end := minf(rect.size.y, rect.size.x / 2.0)
	ci.draw_texture_rect_region(picture, Rect2(rect.position, Vector2(end, rect.size.y)),
			Rect2(0, 0, cap, size.y), tint)
	ci.draw_texture_rect_region(picture, Rect2(rect.position + Vector2(end, 0), Vector2(rect.size.x - 2.0 * end, rect.size.y)),
			Rect2(cap, 0, size.x - 2.0 * cap, size.y), tint)
	ci.draw_texture_rect_region(picture, Rect2(rect.position + Vector2(rect.size.x - end, 0), Vector2(end, rect.size.y)),
			Rect2(size.x - cap, 0, cap, size.y), tint)
