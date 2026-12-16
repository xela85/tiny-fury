extends RefCounted
## Painted decor pictures (assets/ai/props), drawn from the props' own _draw().
## Animations stay in code: sway = rotation or squash around the anchor.

static var _cache := {}


static func texture(picture: String) -> Texture2D:
	if not _cache.has(picture):
		_cache[picture] = load("res://assets/ai/props/%s.png" % picture)
	return _cache[picture]


## Draws `picture` `height` px high (width follows), its `anchor` point
## (0..1 of the picture) on `at`. `s` is the prop's own scale: the canvas is
## left with that scale, as the props' _draw() expects.
static func stand(ci: CanvasItem, picture: String, height: float, s := 1.0, at := Vector2.ZERO,
		anchor := Vector2(0.5, 1.0), rot := 0.0, squash := Vector2.ONE) -> void:
	var tex := texture(picture)
	var dim := Vector2(tex.get_width() * height / tex.get_height(), height)
	ci.draw_set_transform(at * s, rot, squash * s)
	ci.draw_texture_rect(tex, Rect2(-dim * anchor, dim), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))


## Stretches the part `src` (0..1) of `picture` over `rect`.
static func fit(ci: CanvasItem, picture: String, rect: Rect2, src := Rect2(0, 0, 1, 1)) -> void:
	var tex := texture(picture)
	var dim := tex.get_size()
	ci.draw_texture_rect_region(tex, rect, Rect2(src.position * dim, src.size * dim))
