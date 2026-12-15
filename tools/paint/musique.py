"""Music world (world 9, Pays de la Musique): tile atlas (the painted jungle
atlas recoloured: a mint meadow on varnished violin wood) and 3 parallax
backgrounds (1920x1080, tile horizontally): a sunset sky with a golden
musical staff and its notes floating across, far violet hills with giant
organ pipes and a harp, and near hills dressed as piano keyboards.
CC0, made for Tiny Fury. Run from repo root: python3 tools/paint/musique.py
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import jardin  # noqa: E402
from paintlib import Canvas, hex_rgb, mask, mix, painterly, ridge_1d, vgrad  # noqa: E402

OUT = "assets/sprites/tiles/musique/painted"
W, H = jardin.W, jardin.H
NOTE_COLORS = ["#ff5b6e", "#ffa13b", "#ffd93b", "#5fd36a", "#4fb3ff", "#9b7bff", "#ff7ad9"]


def _note(c: Canvas, x: float, y: float, s: float, col: str, alpha: float = 1.0) -> None:
	m = mask(W, H, lambda d, dx: (
		d.ellipse([x - s * 0.7 + dx, y - s * 0.5, x + s * 0.7 + dx, y + s * 0.5], fill=255),
		d.rectangle([x + s * 0.5 + dx, y - s * 2.2, x + s * 0.7 + dx, y], fill=255),
		d.polygon([(x + s * 0.5 + dx, y - s * 2.2), (x + s * 1.4 + dx, y - s * 1.4), (x + s * 1.3 + dx, y - s * 1.1),
			(x + s * 0.6 + dx, y - s * 1.6)], fill=255)), blur=1.0, wrap=True)
	c.over(hex_rgb(col), m * alpha)


def sky() -> Canvas:
	c = Canvas(W, H)
	t = vgrad(H, W, 0, 1000)[..., None]
	col = mix(hex_rgb("#3b2a7a"), hex_rgb("#c870c8"), np.clip(t * 1.4, 0, 1))
	col = mix(col, hex_rgb("#ffb38a"), np.clip(t * 1.8 - 0.9, 0, 1))
	c.px[..., :3] = painterly(col, 51, 0.03, 160, wrap_x=W)
	c.px[..., 3] = 1
	# A big soft sun low on the horizon.
	yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
	d = np.hypot(xx - 1300, yy - 760)
	c.over(hex_rgb("#fff0b0"), np.clip(1.2 - d / 150, 0, 1) * 0.9)
	c.over(hex_rgb("#ffd0a0"), np.clip(1 - d / 420, 0, 1) * 0.35)
	rng = np.random.default_rng(5)
	for _ in range(120):
		x, y, r = rng.uniform(0, W), rng.uniform(0, 420), rng.uniform(1.0, 2.6)
		dd = np.hypot((xx - x + W / 2) % W - W / 2, yy - y)
		c.over(np.array([1.0, 0.95, 0.85]), np.clip(1.2 - dd / r, 0, 1) * rng.uniform(0.4, 0.9))
	# The golden staff: five wavy lines across the whole sky, notes on it.
	base = 300.0
	for k in range(5):
		def line(d, dx, k=k):
			pts = [(x + dx, base + k * 18 + 50 * np.sin(x / W * 2 * np.pi)) for x in range(0, W + 1, 16)]
			d.line(pts, fill=255, width=3)
		c.over(hex_rgb("#ffe39a"), mask(W, H, line, blur=0.8, wrap=True) * 0.55)
	for i, x in enumerate(range(80, W, 170)):
		y = base + 36 + 50 * np.sin(x / W * 2 * np.pi) + ((i * 7) % 5 - 2) * 9
		_note(c, x, y, 13, NOTE_COLORS[i % len(NOTE_COLORS)], 0.85)
	return c


def hills_far() -> Canvas:
	c = Canvas(W, H)
	rng = np.random.default_rng(17)
	yy = np.mgrid[0:H, 0:W][0].astype(np.float32)
	# Giant organ pipes and a harp, hazy violet, behind the hills.
	pipes = hex_rgb("#8a6cc8")
	for cx in (420, 1500):
		for j in range(9):
			x = cx - 160 + j * 40
			h = 260 + 150 * (1 - abs(j - 4) / 4) + rng.uniform(-10, 10)
			m = mask(W, H, lambda d, dx, x=x, h=h: (d.rectangle([x + dx, 860 - h, x + 30 + dx, 900], fill=255),
				d.ellipse([x + dx, 850 - h, x + 30 + dx, 870 - h], fill=255)), blur=1.5, wrap=True)
			c.over(mix(pipes, hex_rgb("#c9b2f0"), 0.3 if j % 2 else 0.0), m)
	harp = mask(W, H, lambda d, dx: (d.line([(960 + dx, 900), (960 + dx, 480), (1100 + dx, 520), (1180 + dx, 650),
		(1120 + dx, 900)], fill=255, width=18),), blur=1.5, wrap=True)
	c.over(hex_rgb("#9a7ad8"), harp)
	for k in range(7):
		x = 980 + k * 22
		top = 490 + k * 9 + (k * k) * 1.8
		c.over(hex_rgb("#e8dcff"), mask(W, H, lambda d, dx, x=x, top=top: d.line([(x + dx, top), (x + dx, 900)], fill=255, width=2),
			wrap=True) * 0.7)
	prof = ridge_1d(W, 840, 60, 23)
	m = (yy > prof[None, :]).astype(np.float32)
	tint = mix(hex_rgb("#7a5cb8"), hex_rgb("#b89ae6"), 1 - vgrad(H, W, 780, 1040)[..., None])
	c.over(painterly(tint, 61, 0.07, 40, wrap_x=W), m)
	return c


def keys_near() -> Canvas:
	c = Canvas(W, H)
	yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
	prof = ridge_1d(W, 960, 50, 37, freqs=(1, 2, 3))
	hill = (yy > prof[None, :]).astype(np.float32)
	depth = yy - prof[None, :]
	# Piano keyboard band along the top of the hills: ivory keys, ebony keys.
	key_w = 48.0
	k = np.floor(xx / key_w)
	ivory = mix(hex_rgb("#fff8e8"), hex_rgb("#e8d8c0"), np.clip(depth / 90, 0, 1)[..., None])
	body = mix(hex_rgb("#5a3a7a"), hex_rgb("#3a2456"), np.clip((depth - 90) / 120, 0, 1)[..., None])
	col = np.where((depth < 90)[..., None], ivory, body)
	gap = (np.abs(xx - k * key_w) < 1.5) & (depth < 90)
	col = np.where(gap[..., None], hex_rgb("#6a5a6a"), col)
	black = ((k % 7) != 2) & ((k % 7) != 6) & (np.abs(xx - (k + 1) * key_w) < 13) & (depth < 52)
	col = np.where(black[..., None], hex_rgb("#2b1a3a"), col)
	c.over(painterly(col, 71, 0.04, 30, wrap_x=W), hill)
	return c


def main() -> None:
	os.makedirs(OUT, exist_ok=True)
	jardin.recolour(f"{OUT}/musique_atlas.png", [0.34, 0.66, 0.50], [0.66, 0.92, 0.66], [0.40, 0.21, 0.12], [0.74, 0.44, 0.22])
	sky().save(f"{OUT}/bg_1_sky.png")
	hills_far().save(f"{OUT}/bg_2_pipes.png")
	keys_near().save(f"{OUT}/bg_3_keys.png")


if __name__ == "__main__":
	main()
