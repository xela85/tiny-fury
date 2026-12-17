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


def raw(name: str, seed: int) -> Image.Image:
	return Image.open(f"{RAW}/{name}_{seed}.png").convert("RGB")


def cut(name: str, seed: int) -> Image.Image:
	"""The painted object without its green background, cropped to its pixels."""
	a = np.asarray(raw(name, seed), np.float32)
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


def shade(img: Image.Image, k: float) -> Image.Image:
	"""Darker, so the ground and the characters stand out in front."""
	out = ImageEnhance.Brightness(img.convert("RGB")).enhance(k).convert("RGBA")
	out.putalpha(img.getchannel("A"))
	return out


def wall() -> None:
	a = np.asarray(raw("wall", 7).resize((2160, 1320), Image.LANCZOS))
	a = seamless(seamless(a, 240, 1), 240, 0)
	out = Image.fromarray(a).convert("RGBA")
	# A huge faded clock dial in the middle, with its candle glow.
	yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
	d = np.hypot(xx - W / 2, yy - H / 2)
	glow = np.zeros((H, W, 4), np.uint8)
	glow[..., :3] = (255, 200, 97)
	glow[..., 3] = (np.clip(1 - d / 700, 0, 1) ** 1.5 * 120).astype(np.uint8)
	out.alpha_composite(Image.fromarray(glow, "RGBA"))
	face = cut("face", 21).resize((880, 880), Image.LANCZOS)
	face.putalpha(face.getchannel("A").point(lambda v: int(v * 0.5)))
	out.alpha_composite(face, ((W - 880) // 2, (H - 880) // 2))
	shade(out, 0.88).convert("RGB").save(f"{OUT}/bg_1_wall.png", optimize=True)


def gears_far() -> None:
	c = Image.new("RGBA", (W, H))
	# The weights hang on rods that run the whole height, so they tile.
	weight = cut("weight", 7)
	rod_row = weight.crop((0, 4, weight.width, 5))
	for x, y in [(700, 620), (1330, 330), (1860, 800)]:
		k = 90 / weight.width
		rod = tone(rod_row.resize((90, H)), "#5a3620", 0.55)
		paste_wrapped(c, rod, x, H / 2)
		bottom = weight.crop((0, weight.height - int(weight.width * 1.9), weight.width, weight.height))
		bottom = bottom.resize((90, int(bottom.height * k)), Image.LANCZOS)
		paste_wrapped(c, tone(bottom, "#5a3620", 0.45), x, y)
	for name, seed, x, y, r, angle in [("gear_a", 21, 220, 260, 215, 7), ("gear_b", 7, 560, 120, 125, 31),
			("gear_b", 21, 1160, 700, 265, 0), ("gear_c", 7, 1700, 300, 175, 18), ("gear_a", 7, 880, 980, 145, 40),
			("gear_c", 21, 1500, 900, 112, 3), ("gear_b", 7, 380, 760, 92, 12)]:
		g = cut(name, seed).resize((r * 2, r * 2), Image.LANCZOS).rotate(angle, Image.BICUBIC)
		shadow = Image.new("RGBA", g.size, "#2a160e")
		shadow.putalpha(g.getchannel("A").point(lambda v: int(v * 0.4)))
		paste_wrapped(c, shadow, x + 12, y + 16)
		paste_wrapped(c, tone(g, "#6e4026", 0.48), x, y)
	shade(c, 0.8).save(f"{OUT}/bg_2_gears.png", optimize=True)


def beams_near() -> None:
	c = Image.new("RGBA", (W, H))
	beam = cut("beam", 7)
	for (x0, y0), (x1, y1), w in [((0, 160), (W, 160), 54), ((-200, 1080), (700, 300), 46), ((1300, 1080), (2100, 520), 46)]:
		length = int(np.hypot(x1 - x0, y1 - y0))
		n = 2 if length > 1400 else 1
		piece = beam.resize((length // n, w), Image.LANCZOS)
		strip = Image.new("RGBA", (length, w))
		for i in range(n):
			strip.paste(piece, (i * piece.width, 0))
		strip = tone(strip, "#321a0e", 0.62).rotate(-np.degrees(np.arctan2(y1 - y0, x1 - x0)), Image.BICUBIC, expand=True)
		paste_wrapped(c, strip, (x0 + x1) / 2, (y0 + y1) / 2)
	shade(c, 0.72).save(f"{OUT}/bg_3_beams.png", optimize=True)


def floor() -> None:
	# Two paintings side by side: 512x128, four boards 32 px high, repeating.
	a = np.asarray(raw("floor", 7).resize((288, 128), Image.LANCZOS), np.float32)
	b = np.asarray(raw("floor", 21).resize((288, 128), Image.LANCZOS), np.float32)
	t = np.linspace(0, 1, 32)[None, :, None]
	join = a[:, -32:] * (1 - t) + b[:, :32] * t
	row = np.concatenate([a[:, :-32], join, b[:, 32:]], axis=1)
	img = Image.fromarray(seamless(row, 32, 1))
	ImageEnhance.Brightness(ImageEnhance.Color(img).enhance(1.15)).enhance(0.86).save(f"{OUT}/floor.png", optimize=True)
	rail = cut("trim", 7)
	rail = rail.crop((int(rail.width * 0.04), 0, int(rail.width * 0.96), rail.height))
	rail = rail.resize((int(rail.width * 18 / rail.height), 18), Image.LANCZOS)
	rail.convert("RGB").save(f"{OUT}/trim.png", optimize=True)


def parts() -> None:
	for out, name, seed, size in [("gear", "gear_a", 7, (384, 384)), ("gear_small", "gear_c", 7, (256, 256)),
			("face", "face", 7, (320, 320)), ("plank", "plank", 21, (384, 64)), ("bob", "bob", 21, (144, 144)),
			("tile", "tile", 7, (128, 128))]:
		cut(name, seed).resize(size, Image.LANCZOS).save(f"{OUT}/{out}.png", optimize=True)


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
