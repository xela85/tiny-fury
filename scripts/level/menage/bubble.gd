extends RefCounted
## A soft soap-bubble picture (made once), shared by every bubble of the flat.

static var _tex: ImageTexture


static func texture() -> ImageTexture:
	if _tex == null:
		var n := 48
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE
				var r := p.length()
				var rim := smoothstep(0.62, 0.86, r) * (1.0 - smoothstep(0.9, 1.0, r))
				var glint := 1.0 - smoothstep(0.0, 0.26, p.distance_to(Vector2(-0.36, -0.4)))
				var a := clampf(rim * 0.9 + glint + (0.14 if r < 0.9 else 0.0), 0.0, 1.0)
				img.set_pixel(x, y, Color(0.82 + 0.18 * glint, 0.95, 1.0, a))
		_tex = ImageTexture.create_from_image(img)
	return _tex
