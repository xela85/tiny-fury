"""Clock world (world 12, inside a giant cuckoo clock): cuts and assembles the
watercolour paintings made by horloge_gen.py into the game textures:
  bg_1_wall / bg_2_gears / bg_3_beams  1920x1080 parallax layers, tiling BOTH
                                       ways (the level is a tall tower)
  floor.png, trim.png                  wood boards and brass rail of the ground
                                       (scripts/fx/painted_ground.gdshader)
  gear, gear_small, face, plank, bob, tile   the moving clock parts
  horloge_atlas.png                    tile shapes (recoloured jungle atlas)
CC0, made for Tiny Fury. Run from repo root:
  python tools/paint/horloge_gen.py <rawdir>
  python tools/paint/horloge.py <rawdir>
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
import jardin  # noqa: E402

OUT = "assets/sprites/tiles/horloge/painted"
W, H = 1920, 1080
RAW = ""


def raw(name: str) -> Image.Image:
	return Image.open(f"{RAW}/{name}.png").convert("RGB")


def cut(name: str) -> Image.Image:
	"""The painted object without its green background, cropped to its pixels."""
	a = np.asarray(raw(name), np.float32)
	r, g, b = a[..., 0], a[..., 1], a[..., 2]
	green = g - np.maximum(r, b)
	alpha = np.clip(1.0 - (green - 12.0) / 50.0, 0, 1)
	g2 = np.where(green > 0, np.maximum(r, b), g)
	img = Image.fromarray(np.dstack([r, g2, b, alpha * 255]).astype(np.uint8), "RGBA")
	img.putalpha(img.getchannel("A").filter(ImageFilter.MinFilter(3)))
	return img.crop(img.getchannel("A").point(lambda v: 255 if v > 128 else 0).getbbox())


def seamless(a: np.ndarray, over: int, axis: int) -> np.ndarray:
	"""Cross-fades the far overlap into the near edge: the picture repeats."""
	a = np.moveaxis(a.astype(np.float32), axis, 0)
	n = a.shape[0] - over
	out = a[:n].copy()
	t = np.linspace(0, 1, over).reshape((over,) + (1,) * (a.ndim - 1))
	out[:over] = a[n:] * (1 - t) + out[:over] * t
	return np.moveaxis(out, 0, axis).clip(0, 255).astype(np.uint8)


def paste_wrapped(canvas: Image.Image, sprite: Image.Image, x: float, y: float) -> None:
	"""Centres `sprite` on (x, y), wrapping over every edge."""
	layer = Image.new("RGBA", canvas.size)
	left, top = int(x - sprite.width / 2), int(y - sprite.height / 2)
	for dx in (-W, 0, W):
		for dy in (-H, 0, H):
			layer.paste(sprite, (left + dx, top + dy), sprite)
			canvas.alpha_composite(layer)
			layer = Image.new("RGBA", canvas.size)


def tone(img: Image.Image, haze: str, amount: float) -> Image.Image:
	"""Pushes a cut-out into the distance: mixed with the haze colour."""
	rgb = img.convert("RGB")
	out = Image.blend(rgb, Image.new("RGB", img.size, haze), amount).convert("RGBA")
	out.putalpha(img.getchannel("A"))
	return out


def glow(canvas: Image.Image, x: float, y: float, radius: int, colour: str, strength: float) -> None:
	"""A soft halo of light around (x, y)."""
	yy, xx = np.mgrid[-radius:radius, -radius:radius].astype(np.float32)
	halo = Image.new("RGBA", (radius * 2, radius * 2), colour)
	halo.putalpha(Image.fromarray((np.clip(1 - np.hypot(xx, yy) / radius, 0, 1) ** 2 * 255 * strength).astype(np.uint8)))
	paste_wrapped(canvas, halo, x, y)


def sized(name: str, width: int) -> Image.Image:
	img = cut(name)
	return img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)


def wall() -> None:
	"""The great moonlit stained-glass clock window between gothic arches."""
	a = np.asarray(raw("window").resize((2310, 1320), Image.LANCZOS))[:, 75:2235]
	out = Image.fromarray(seamless(seamless(a, 240, 1), 240, 0))
	ImageEnhance.Color(out).enhance(1.12).save(f"{OUT}/bg_1_wall.png", optimize=True)


def gears_far() -> None:
	"""Golden machinery lost in the blue night, around the window."""
	c = Image.new("RGBA", (W, H))
	for name, width, x, y, angle in [("wheel", 560, 90, 250, 0), ("cluster", 600, 1840, 850, -8),
			("bell", 250, 1640, 140, 0), ("gear_small", 330, 300, 920, 12), ("gear", 230, 1250, 1050, 30),
			("gear_small", 170, 640, 40, 4)]:
		g = sized(name, width).rotate(angle, Image.BICUBIC, expand=True)
		shadow = Image.new("RGBA", g.size, "#060a1c")
		shadow.putalpha(g.getchannel("A").point(lambda v: int(v * 0.5)))
		paste_wrapped(c, shadow.filter(ImageFilter.GaussianBlur(6)), x + 18, y + 24)
		paste_wrapped(c, tone(g, "#16214a", 0.6), x, y)
	c.save(f"{OUT}/bg_2_gears.png", optimize=True)


def beams_near() -> None:
	"""Glowing lanterns on long chains (no beams: they looked like ledges)."""
	c = Image.new("RGBA", (W, H))
	lantern = cut("lantern")
	# The painted halo mixed with the green: drop the yellow-green fringe.
	a = np.array(lantern)
	a[(a[..., 1].astype(int) >= a[..., 0]) & (a[..., 1].astype(int) > a[..., 2] + 30), 3] = 0
	lantern = Image.fromarray(a, "RGBA")
	# Chain links repeated over the whole height, so the chains tile.
	links = lantern.crop((0, 0, lantern.width, int(lantern.height * 0.3)))
	body = lantern.crop((0, int(lantern.height * 0.36), lantern.width, lantern.height))
	k = 130 / lantern.width
	links = links.resize((130, int(links.height * k)), Image.LANCZOS)
	body = body.resize((130, int(body.height * k)), Image.LANCZOS)
	for x, y in [(130, 470), (1800, 260), (1010, 900)]:
		for top in range(0, H, links.height):
			piece = links.crop((0, 0, 130, min(links.height, H - top)))
			if not (y - body.height / 2 < top < y + body.height / 2):
				paste_wrapped(c, tone(piece, "#10163a", 0.45), x, top + piece.height / 2)
		glow(c, x, y + 20, 260, "#ffb347", 0.55)
		paste_wrapped(c, body, x, y)
		glow(c, x, y + 10, 70, "#fff0b8", 0.6)
	c.save(f"{OUT}/bg_3_beams.png", optimize=True)


def floor() -> None:
	# Chestnut boards (inside the painted frame), mirrored: 512x128, repeats.
	boards = raw("floor").crop((130, 40, 894, 984)).resize((256, 128), Image.LANCZOS)
	row = Image.new("RGB", (512, 128))
	row.paste(boards, (0, 0))
	row.paste(boards.transpose(Image.FLIP_LEFT_RIGHT), (256, 0))
	ImageEnhance.Brightness(ImageEnhance.Color(row).enhance(1.1)).enhance(1.12).save(f"{OUT}/floor.png", optimize=True)
	rail = cut("trim")
	rail = rail.crop((int(rail.width * 0.07), 0, int(rail.width * 0.93), rail.height))
	rail = rail.resize((int(rail.width * 18 / rail.height), 18), Image.LANCZOS)
	ImageEnhance.Brightness(rail.convert("RGB")).enhance(1.15).save(f"{OUT}/trim.png", optimize=True)


def parts() -> None:
	for name, size in [("gear", (384, 384)), ("gear_small", (256, 256)), ("face", (320, 320)), ("plank", (384, 64)),
			("bob", (144, 144)), ("tile", (128, 128))]:
		cut(name).resize(size, Image.LANCZOS).save(f"{OUT}/{name}.png", optimize=True)


def main() -> None:
	global RAW
	RAW = sys.argv[1]
	os.makedirs(OUT, exist_ok=True)
	jardin.recolour(f"{OUT}/horloge_atlas.png", [0.62, 0.38, 0.18], [0.95, 0.74, 0.42], [0.25, 0.14, 0.08], [0.5, 0.31, 0.18])
	wall()
	gears_far()
	beams_near()
	floor()
	parts()


if __name__ == "__main__":
	main()
