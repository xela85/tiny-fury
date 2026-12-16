extends RefCounted
## Off-screen test for code-drawn decor. A `_draw` that is re-recorded every frame
## (animated props, dancing animals...) costs CPU even when the item is far outside the
## view, and a level is 17 000 px wide: skip `queue_redraw()` while off screen
## (the last picture stays, nobody sees it, and it is redrawn as soon as it comes back).


## Pure: is a point at `screen_pos` (viewport pixels) within `margin_px` of `view`?
static func near_view(screen_pos: Vector2, view: Rect2, margin_px: float) -> bool:
	return view.grow(margin_px).has_point(screen_pos)


## Is `item` (its origin) within `margin` world px of the visible area?
## `margin` must cover the item's drawn extent around its origin.
static func on_screen(item: CanvasItem, margin: float) -> bool:
	var viewport := item.get_viewport()
	if viewport == null or not item.is_inside_tree():
		return true
	var xf := item.get_global_transform_with_canvas()
	return near_view(xf.origin, viewport.get_visible_rect(), margin * viewport.canvas_transform.x.length())
