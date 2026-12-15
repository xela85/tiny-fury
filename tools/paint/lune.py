"""Moon (world 8): tile atlas (the painted jungle atlas recoloured: pale
moon dust on lilac-grey rock) and 3 parallax backgrounds (1920x1080, tile
horizontally): a deep starry night with a ringed planet and the Earth, far
craters hills, and near rocks with small craters. CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/lune.py
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import jardin  # noqa: E402
from paintlib import Canvas, hex_rgb, mask, mix, painterly, ridge_1d, vgrad  # noqa: E402

OUT = "assets/sprites/tiles/lune/painted"
W, H = jardin.W, jardin.H


def sky() -> Canvas:
	c = Canvas(W, H)
	t = vgrad(H, W, 0, 1000)[..., None]
	col = mix(hex_rgb("#1b1440"), hex_rgb("#3b2a78"), np.clip(t * 1.2, 0, 1))
	col = mix(col, hex_rgb("#7a5cc0"), np.clip(t * 1.6 - 0.9, 0, 1))
	c.px[..., :3] = painterly(col, 31, 0.03, 160, wrap_x=W)
	c.px[..., 3] = 1
	rng = np.random.default_rng(3)
	yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
	for _ in range(260):
		x, y, r = rng.uniform(0, W), rng.uniform(0, 800), rng.uniform(1.0, 3.2)
		d = np.hypot((xx - x + W / 2) % W - W / 2, yy - y)
		c.over(np.array([1.0, 0.97, 0.85]), np.clip(1.2 - d / r, 0, 1) * rng.uniform(0.5, 1.0))
	# Ringed planet and the blue Earth.
	for (x, y, r, a, b) in [(1450, 260, 120, "#ffb36b", "#ff7aa8"), (380, 200, 80, "#4fa8ff", "#5cd17a")]:
		d = np.hypot((xx - x + W / 2) % W - W / 2, yy - y)
		disk = np.clip(r - d, 0, 1)
		band = (np.sin((yy - y) / 14.0 + (xx - x) / 40.0) > 0.2).astype(np.float32)[..., None]
		colp = mix(hex_rgb(a), hex_rgb(b), band)
		light = np.clip(1 - np.hypot(xx - x + r * 0.4, yy - y + r * 0.4) / (r * 1.8), 0, 1)[..., None]
		c.over(mix(colp * 0.7, np.array([1, 1, 1]), light * 0.4), disk)
		if r > 100:
			ring = mask(W, H, lambda d2, dx, x=x, y=y, r=r: d2.ellipse([x - r * 1.8 + dx, y - r * 0.35, x + r * 1.8 + dx, y + r * 0.35],
					outline=255, width=12), blur=1.0, wrap=True)
			front = (yy > y).astype(np.float32) + (d > r)
			c.over(hex_rgb("#ffe7b0"), ring * np.clip(front, 0, 1))
	return c


def craters_far() -> Canvas:
	c = Canvas(W, H)
	prof = ridge_1d(W, 820, 70, 9)
	yy = np.mgrid[0:H, 0:W][0].astype(np.float32)
	m = (yy > prof[None, :]).astype(np.float32)
	tint = mix(hex_rgb("#6d5fa8"), hex_rgb("#a99be0"), 1 - vgrad(H, W, 760, 1000)[..., None])
	c.over(painterly(tint, 41, 0.07, 40, wrap_x=W), m)
	rng = np.random.default_rng(12)
	for _ in range(12):
		x, y, r = rng.uniform(0, W), rng.uniform(880, 1040), rng.uniform(30, 80)
		cm = mask(W, H, lambda d, dx, x=x, y=y, r=r: d.ellipse([x - r + dx, y - r * 0.3, x + r + dx, y + r * 0.3], fill=255), blur=1.5, wrap=True)
		c.over(hex_rgb("#56498f"), cm * m)
	return c


def rocks_near() -> Canvas:
	c = Canvas(W, H)
	rng = np.random.default_rng(29)
	for i, x in enumerate([200, 640, 1010, 1420, 1790]):
		r = rng.uniform(70, 120)
		base = 1000 + rng.uniform(-20, 20)
		m = mask(W, H, lambda d, dx, x=x, r=r, base=base: d.polygon(
			[(x - r * 1.4 + dx, base + 80), (x - r + dx, base - r * 0.8), (x - r * 0.2 + dx, base - r * 1.3),
			(x + r * 0.7 + dx, base - r), (x + r * 1.3 + dx, base + 80)], fill=255), blur=1.5, wrap=True)
		tint = mix(hex_rgb("#4a3d80"), hex_rgb("#9c8fd8"), 1 - vgrad(H, W, base - r * 1.3, base + 40)[..., None])
		c.over(painterly(tint, 90 + i, 0.08, 20), m)
	return c


def main() -> None:
	jardin.recolour(f"{OUT}/lune_atlas.png", [0.78, 0.76, 0.90], [0.96, 0.95, 1.0], [0.36, 0.31, 0.52], [0.60, 0.55, 0.76])
	sky().save(f"{OUT}/bg_1_sky.png")
	craters_far().save(f"{OUT}/bg_2_craters.png")
	rocks_near().save(f"{OUT}/bg_3_rocks.png")


if __name__ == "__main__":
	main()
