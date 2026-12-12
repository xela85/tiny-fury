"""Draws the beach boss, the Crab King (idle, walk_1, walk_2, roar, dizzy, hug): 256x256 PNG,
feet on the bottom edge, facing LEFT. CC0, made for Tiny Fury.
Same big-eyed friendly look as tools/crab_png.py, but bigger, with a golden crown
and a (kind) tantrum. Run from repo root: python3 tools/crab_king_png.py
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

S = 4  # supersampling
W = 256
INK = (92, 36, 52, 255)  # soft plum, thin painted line
RED = (240, 90, 70, 255)
DARK = (205, 62, 52, 255)
LIGHT = (255, 150, 120, 255)
GOLD = (255, 214, 64, 255)
WHITE = (255, 255, 255, 255)
BLUE = (110, 190, 255, 255)
PINK = (255, 111, 216, 255)
OUT = Path("assets/sprites/enemies/crab_king")


def paint_volume(im: Image.Image) -> Image.Image:
	"""Light from the top-right like the painted decor: warm highlight, cool shadow on the far side
	(same idea as tools/paint/svg_volume.py), applied to coloured pixels only (not ink or white)."""
	import numpy as np
	a = np.asarray(im).astype(np.float32) / 255.0
	h, w = a.shape[:2]
	ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
	k = ((xs / w) * 0.6 - (ys / h) * 0.9)  # high = top-right
	k = (k - k.min()) / (k.max() - k.min())
	rgb = a[..., :3]
	lum = rgb.mean(axis=2)
	sat = rgb.max(axis=2) - rgb.min(axis=2)
	mask = ((sat > 0.18) & (lum > 0.3))[..., None]
	warm = np.array([1.0, 0.93, 0.8], np.float32)
	cool = np.array([0.78, 0.62, 0.8], np.float32)
	t = k[..., None]
	shade = cool + (warm - cool) * t * 1.0
	a[..., :3] = np.where(mask, np.clip(rgb * shade * 1.08, 0, 1), rgb)
	return Image.fromarray((a * 255).astype(np.uint8), "RGBA")


def king(name: str, step: int = 0, pose: str = "idle") -> None:
	im = Image.new("RGBA", (W * S, W * S), (0, 0, 0, 0))
	d = ImageDraw.Draw(im)

	def ell(box, fill, width=3):
		d.ellipse([v * S for v in box], fill=fill, outline=INK, width=max(1, int(round(width * 0.5 * S))) if width else 0)

	def line(pts, width=4, fill=INK):
		d.line([(x * S, y * S) for x, y in pts], fill=fill, width=width * S, joint="curve")

	bob = 0
	# legs (4 per side), feet on the bottom edge
	for i in range(4):
		for side in (-1, 1):
			x = 128 + side * (50 + i * 14)
			lift = 8 if (i + step) % 2 and pose in ("walk", "idle") else 0
			line([(128 + side * (30 + i * 10), 190), (x, 216 - lift), (x + side * 6, 248 - lift)], 7)
			line([(128 + side * (30 + i * 10), 190), (x, 216 - lift), (x + side * 6, 248 - lift)], 5, RED)
	# claws
	up = pose in ("roar",)
	droop = pose in ("dizzy",)
	hug = pose == "hug"
	for side in (-1, 1):
		if hug:
			base, tip = (128 + side * 60, 170), (128 + side * 22, 150)
		elif up:
			base, tip = (128 + side * 70, 150), (128 + side * 96, 56)
		elif droop:
			base, tip = (128 + side * 70, 180), (128 + side * 92, 228)
		else:
			base, tip = (128 + side * 70, 160), (128 + side * 92, 108 + step * 6)
		line([base, tip], 13)
		line([base, tip], 10, RED)
		cx, cy = tip
		ell((cx - 30, cy - 30, cx + 30, cy + 30), RED, 4)
		# pincer notch
		line([(cx, cy), (cx + side * 4, cy - 30)], 5)
		ell((cx - 17, cy - 14, cx - 3, cy + 0), LIGHT, 0)
	# body
	ell((46, 100, 210, 220), RED, 5)
	ell((70, 118, 190, 200), LIGHT, 0)
	for sx in (96, 128, 160):  # shell dots
		ell((sx - 5, 196 - (6 if sx == 128 else 0), sx + 5, 206), DARK, 0)
	if hug:  # the doudou
		ell((100, 128, 156, 176), (255, 236, 150, 255), 3)
		ell((92, 120, 112, 140), (255, 236, 150, 255), 3)
		ell((144, 120, 164, 140), (255, 236, 150, 255), 3)
		line([(118, 150), (122, 154)], 3)
		line([(134, 150), (138, 154)], 3)
	# eyes on stalks
	for side in (-1, 1):
		ex = 128 + side * 34
		line([(ex, 112), (ex, 78)], 8)
		line([(ex, 112), (ex, 78)], 6, RED)
		ell((ex - 22, 36, ex + 22, 82), WHITE, 4)
		if pose == "dizzy":
			pts = [(ex + math.cos(t / 2) * t * 0.9 * 0.9, 59 + math.sin(t / 2) * t * 0.9) for t in range(0, 36, 2)]
			line(pts, 2)
		elif pose == "hug":
			d.arc([(ex - 12) * S, 52 * S, (ex + 12) * S, 70 * S], 200, 340, fill=INK, width=2 * S)
		else:
			ell((ex - 11 - 3, 48, ex + 7 - 3, 70), INK, 0)
			ell((ex - 8, 50, ex - 3, 56), WHITE, 0)
	# mouth + cheeks
	if pose == "roar":
		ell((100, 150, 156, 192), INK, 3)
		ell((112, 172, 144, 190), PINK, 0)
	elif pose == "dizzy":
		d.arc([104 * S, 156 * S, 152 * S, 184 * S], 200, 340, fill=INK, width=2 * S)
	elif pose == "hug":
		d.arc([100 * S, 150 * S, 156 * S, 190 * S], 20, 160, fill=INK, width=2 * S)
	else:  # grumpy but cute: small flat mouth, angry brows
		d.arc([108 * S, 156 * S, 148 * S, 180 * S], 200, 340, fill=INK, width=2 * S)
		for side in (-1, 1):
			ex = 128 + side * 34
			line([(ex - side * 20, 30), (ex + side * 18, 40)], 3)
	for side in (-1, 1):
		ell((128 + side * 52 - 9, 150, 128 + side * 52 + 9, 164), (255, 120, 140, 200), 0)
	# crown
	crown = [(100, 40), (104, 10), (116, 28), (128, 4), (140, 28), (152, 10), (156, 40)]
	d.polygon([(x * S, y * S) for x, y in crown], fill=GOLD, outline=INK, width=2 * S)
	ell((124, 12, 132, 20), PINK, 2)
	if pose == "dizzy":  # little stars going round
		for k in range(3):
			a = k * 2.1
			cx, cy = 128 + math.cos(a) * 60, 12 + math.sin(a) * 8
			ell((cx - 6, cy - 6, cx + 6, cy + 6), GOLD, 2)
	OUT.mkdir(parents=True, exist_ok=True)
	im = im.resize((W, W), Image.LANCZOS)
	paint_volume(im).save(OUT / f"{name}.png")


if __name__ == "__main__":
	king("idle")
	king("walk_1", 0, "walk")
	king("walk_2", 1, "walk")
	king("roar", 0, "roar")
	king("dizzy", 0, "dizzy")
	king("hug", 0, "hug")
