"""Clock world (world 12, inside a giant cuckoo clock, climbed from bottom to
top): tile atlas (the painted jungle atlas recoloured: honey wood floors on
dark walnut) and 3 parallax backgrounds (1920x1080) that tile BOTH ways (the
level is a tall tower): a warm walnut back wall with soft light shafts and a
huge faint clock face, far brass gears and hanging chains in the haze, and
near beams with brass rivets. The real, turning gears are drawn in code
(scripts/level/horloge/clock_prop.gd). Watercolour look (painterly noise).
CC0, made for Tiny Fury. Run from repo root: python3 tools/paint/horloge.py
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
import jardin  # noqa: E402
from paintlib import Canvas, hex_rgb, mix, painterly  # noqa: E402

OUT = "assets/sprites/tiles/horloge/painted"
W, H = jardin.W, jardin.H


def mask2(draw_fn, blur: float = 0.0) -> np.ndarray:
	"""Coverage mask that wraps horizontally AND vertically: draw_fn(d, dx, dy)."""
	img = Image.new("L", (W, H), 0)
	d = ImageDraw.Draw(img)
	for dx in (-W, 0, W):
		for dy in (-H, 0, H):
			draw_fn(d, dx, dy)
	if blur > 0:
		img = img.filter(ImageFilter.GaussianBlur(blur))
	return np.asarray(img, np.float32) / 255.0


def gear_poly(cx, cy, r, teeth, depth=0.16, rot=0.0):
	pts = []
	n = teeth * 4
	for i in range(n):
		a = rot + i * 2 * math.pi / n
		k = i % 4
		rr = r if k in (1, 2) else r * (1 - depth)
		pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
	return pts


def draw_gear(d, cx, cy, r, teeth, rot=0.0, hole=0.32, spokes=5):
	d.polygon(gear_poly(cx, cy, r, teeth, rot=rot), fill=255)
	# Cut-outs between the spokes (drawn black = transparent).
	ri, ro = r * hole, r * 0.7
	for s in range(spokes):
		a0 = rot + s * 2 * math.pi / spokes + 0.22
		a1 = rot + (s + 1) * 2 * math.pi / spokes - 0.22
		poly = []
		for k in range(9):
			a = a0 + (a1 - a0) * k / 8
			poly.append((cx + math.cos(a) * ro, cy + math.sin(a) * ro))
		for k in range(9):
			a = a1 - (a1 - a0) * k / 8
			poly.append((cx + math.cos(a) * ri, cy + math.sin(a) * ri))
		d.polygon(poly, fill=0)
	d.ellipse([cx - r * 0.12, cy - r * 0.12, cx + r * 0.12, cy + r * 0.12], fill=0)


def wall() -> Canvas:
	c = Canvas(W, H)
	xx = np.mgrid[0:H, 0:W][1].astype(np.float32)
	# Vertical walnut planks, a little lighter in the middle of each.
	plank = 160.0
	u = (xx % plank) / plank
	base = mix(hex_rgb("#4a2c1c"), hex_rgb("#7a4a2c"), (np.sin(u * np.pi) ** 0.7)[..., None])
	c.px[..., :3] = painterly(base, 41, 0.06, 90, wrap_x=W, wrap_y=H)
	c.px[..., 3] = 1
	c.over(hex_rgb("#2a160e"), mask2(lambda d, dx, dy: [d.rectangle([x - 3 + dx, 0 + dy, x + 3 + dx, H + dy], fill=255)
		for x in range(0, W, int(plank))], blur=1.5) * 0.7)
	# A huge faint clock face behind everything.
	cx, cy, r = 960, 540, 430
	# Warm candle glow behind the face, so the tower is not one brown tone.
	c.over(hex_rgb("#ffc861"), mask2(lambda d, dx, dy: d.ellipse([cx - 620 + dx, cy - 560 + dy, cx + 620 + dx, cy + 560 + dy], fill=255), blur=170) * 0.42)
	c.over(hex_rgb("#f7e2b0"), mask2(lambda d, dx, dy: d.ellipse([cx - r + dx, cy - r + dy, cx + r + dx, cy + r + dy], fill=255), blur=6) * 0.3)
	c.over(hex_rgb("#d9a441"), mask2(lambda d, dx, dy: d.ellipse([cx - r + dx, cy - r + dy, cx + r + dx, cy + r + dy], outline=255, width=16), blur=2) * 0.7)
	c.over(hex_rgb("#3a2010"), mask2(lambda d, dx, dy: d.ellipse([cx - r - 10 + dx, cy - r - 10 + dy, cx + r + 10 + dx, cy + r + 10 + dy], outline=255, width=6), blur=1.5) * 0.5)
	for i in range(12):
		a = i * math.pi / 6
		x0, y0 = cx + math.cos(a) * r * 0.8, cy + math.sin(a) * r * 0.8
		c.over(hex_rgb("#3a2010"), mask2(lambda d, dx, dy, x0=x0, y0=y0: d.ellipse([x0 - 22 + dx, y0 - 22 + dy, x0 + 22 + dx, y0 + 22 + dy], fill=255), blur=2) * 0.45)
	# Soft light shafts from little round windows.
	for x in (300, 1450):
		c.over(hex_rgb("#ffe8b0"), mask2(lambda d, dx, dy, x=x: d.polygon([(x - 40 + dx, 0 + dy), (x + 40 + dx, 0 + dy), (x + 220 + dx, H + dy), (x + 60 + dx, H + dy)], fill=255), blur=40) * 0.12)
	return c


def gears_far() -> Canvas:
	c = Canvas(W, H)
	rng = np.random.default_rng(12)
	brass = [hex_rgb("#b98a3e"), hex_rgb("#c79a52"), hex_rgb("#a07438")]
	for i, (x, y, r, t) in enumerate([(220, 260, 210, 16), (560, 120, 120, 10), (1160, 700, 260, 20), (1700, 300, 170, 14),
			(880, 980, 140, 12), (1500, 900, 110, 9), (380, 760, 90, 8)]):
		rot = rng.uniform(0, 1)
		m = mask2(lambda d, dx, dy, x=x, y=y, r=r, t=t, rot=rot: draw_gear(d, x + dx, y + dy, r, t, rot), blur=1.6)
		tint = mix(brass[i % 3], hex_rgb("#8a5a3a"), 0.12)
		c.over(painterly(np.broadcast_to(tint, (H, W, 3)).copy(), 50 + i, 0.1, 30, wrap_x=W, wrap_y=H), m * 0.95)
		# Painted relief: bright upper-left rim, dark lower-right edge.
		lit = np.clip(m - np.roll(np.roll(m, 5, 0), 5, 1), 0, 1)
		shade = np.clip(m - np.roll(np.roll(m, -5, 0), -5, 1), 0, 1)
		c.over(hex_rgb("#ffe9a8"), lit * 0.75)
		c.over(hex_rgb("#3a2010"), shade * 0.55)
	# Hanging chains with weights (pine-cone weights of a cuckoo clock).
	for x, top, ln in [(700, 0, 620), (1330, 0, 420), (1880, 0, 760)]:
		m = mask2(lambda d, dx, dy, x=x, ln=ln: [d.ellipse([x - 7 + dx, k + dy, x + 7 + dx, k + 18 + dy], outline=255, width=4)
			for k in range(0, ln, 16)], blur=0.8)
		c.over(hex_rgb("#4a3626"), m * 0.8)
		m = mask2(lambda d, dx, dy, x=x, ln=ln: d.polygon([(x - 34 + dx, ln + dy), (x + 34 + dx, ln + dy), (x + 26 + dx, ln + 150 + dy),
			(x + dx, ln + 190 + dy), (x - 26 + dx, ln + 150 + dy)], fill=255), blur=1.2)
		c.over(mix(hex_rgb("#6a3e22"), hex_rgb("#4a3626"), 0.3), m * 0.85)
	return c


def beams_near() -> Canvas:
	c = Canvas(W, H)
	# Two big diagonal beams and a horizontal one, with brass rivets.
	beams = [((0, 160), (W, 160), 46), ((-200, 1080), (700, 300), 40), ((1300, 1080), (2100, 520), 40)]
	for (x0, y0), (x1, y1), w in beams:
		m = mask2(lambda d, dx, dy, x0=x0, y0=y0, x1=x1, y1=y1, w=w: d.line([(x0 + dx, y0 + dy), (x1 + dx, y1 + dy)], fill=255, width=w), blur=1.2)
		wood = painterly(np.broadcast_to(hex_rgb("#5a341e"), (H, W, 3)).copy(), 71, 0.1, 25, wrap_x=W, wrap_y=H)
		c.over(wood, m)
		n = int(math.hypot(x1 - x0, y1 - y0) // 90)
		for k in range(1, n):
			px, py = x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n
			c.over(hex_rgb("#e2b85a"), mask2(lambda d, dx, dy, px=px, py=py: d.ellipse([px - 7 + dx, py - 7 + dy, px + 7 + dx, py + 7 + dy], fill=255), blur=0.8))
	return c


def main() -> None:
	os.makedirs(OUT, exist_ok=True)
	jardin.recolour(f"{OUT}/horloge_atlas.png", [0.62, 0.38, 0.18], [0.95, 0.74, 0.42], [0.25, 0.14, 0.08], [0.5, 0.31, 0.18])
	wall().save(f"{OUT}/bg_1_wall.png")
	gears_far().save(f"{OUT}/bg_2_gears.png")
	beams_near().save(f"{OUT}/bg_3_beams.png")


if __name__ == "__main__":
	main()
