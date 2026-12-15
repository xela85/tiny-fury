"""Pony world (world 10, the riding school): tile atlas (the painted jungle
atlas recoloured: a bright meadow on warm sandy earth) and 3 parallax
backgrounds (1920x1080, tile horizontally): a spring morning sky with big
soft clouds, far rolling hills with a red barn, a windmill and little horses
grazing, and near hills with a white paddock fence and round trees.
CC0, made for Tiny Fury. Run from repo root: python3 tools/paint/poney.py
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import jardin  # noqa: E402
from paintlib import Canvas, hex_rgb, mask, mix, painterly, ridge_1d, vgrad  # noqa: E402

OUT = "assets/sprites/tiles/poney/painted"
W, H = jardin.W, jardin.H


def sky() -> Canvas:
	c = Canvas(W, H)
	t = vgrad(H, W, 0, 1000)[..., None]
	col = mix(hex_rgb("#6cc0ff"), hex_rgb("#bfe6ff"), np.clip(t * 1.3, 0, 1))
	col = mix(col, hex_rgb("#fff6dc"), np.clip(t * 1.7 - 0.95, 0, 1))
	c.px[..., :3] = painterly(col, 29, 0.03, 160, wrap_x=W)
	c.px[..., 3] = 1
	rng = np.random.default_rng(11)
	# Big soft cumulus clouds: puffs on a flat base.
	for cx, cy, s in [(260, 250, 1.0), (820, 170, 0.8), (1300, 300, 1.15), (1700, 140, 0.7)]:
		def puff(d, dx, cx=cx, cy=cy, s=s):
			for k in range(7):
				x = cx + (k - 3) * 55 * s + dx
				y = cy - 30 * s * np.sin((k + 0.5) / 7 * np.pi) - rng.uniform(0, 18) * s
				r = (58 - abs(k - 3) * 8) * s
				d.ellipse([x - r, y - r, x + r, y + r], fill=255)
			d.rectangle([cx - 180 * s + dx, cy, cx + 180 * s + dx, cy + 40 * s], fill=255)
		m = mask(W, H, puff, blur=6.0, wrap=True)
		c.over(hex_rgb("#ffffff"), m * 0.92)
		c.over(hex_rgb("#d8e8f8"), mask(W, H, lambda d, dx, cx=cx, cy=cy, s=s: d.rectangle(
			[cx - 170 * s + dx, cy + 18 * s, cx + 170 * s + dx, cy + 40 * s], fill=255), blur=8.0, wrap=True) * 0.6)
	return c


def _horse(d, x, y, s, dx):
	"""A little grazing horse silhouette (far away)."""
	d.ellipse([x - 28 * s + dx, y - 16 * s, x + 28 * s + dx, y + 8 * s], fill=255)
	for lx in (-20, -10, 12, 22):
		d.rectangle([x + lx * s + dx, y, x + (lx + 5) * s + dx, y + 26 * s], fill=255)
	d.polygon([(x + 22 * s + dx, y - 10 * s), (x + 40 * s + dx, y + 14 * s), (x + 48 * s + dx, y + 18 * s),
		(x + 46 * s + dx, y + 6 * s), (x + 30 * s + dx, y - 14 * s)], fill=255)
	d.line([(x - 28 * s + dx, y - 6 * s), (x - 38 * s + dx, y + 14 * s)], fill=255, width=int(4 * s))


def hills_far() -> Canvas:
	c = Canvas(W, H)
	yy = np.mgrid[0:H, 0:W][0].astype(np.float32)
	prof = ridge_1d(W, 820, 70, 41)
	m = (yy > prof[None, :]).astype(np.float32)
	tint = mix(hex_rgb("#86c97a"), hex_rgb("#bfe3a8"), 1 - vgrad(H, W, 760, 1040)[..., None])
	c.over(painterly(tint, 41, 0.06, 40, wrap_x=W), m)
	# A red barn and a windmill on the hills, hazy.
	bx, by = 560, int(prof[560]) + 6
	c.over(hex_rgb("#d97a72"), mask(W, H, lambda d, dx: (d.rectangle([bx - 70 + dx, by - 90, bx + 70 + dx, by + 10], fill=255),
		d.polygon([(bx - 80 + dx, by - 86), (bx + dx, by - 140), (bx + 80 + dx, by - 86)], fill=255)), blur=1.5, wrap=True))
	c.over(hex_rgb("#fff0e8"), mask(W, H, lambda d, dx: (d.rectangle([bx - 26 + dx, by - 60, bx + 26 + dx, by + 10], fill=255),),
		blur=1.2, wrap=True) * 0.7)
	wx, wy = 1420, int(prof[1420]) + 4
	c.over(hex_rgb("#f2e6d8"), mask(W, H, lambda d, dx: (d.polygon([(wx - 26 + dx, wy), (wx - 14 + dx, wy - 150),
		(wx + 14 + dx, wy - 150), (wx + 26 + dx, wy)], fill=255),), blur=1.2, wrap=True))
	for a in range(4):
		ang = a * np.pi / 2 + 0.4
		ex, ey = wx + np.cos(ang) * 90, wy - 150 + np.sin(ang) * 90
		c.over(hex_rgb("#fff8f0"), mask(W, H, lambda d, dx, ex=ex, ey=ey: d.line([(wx + dx, wy - 150), (ex + dx, ey)],
			fill=255, width=14), blur=1.0, wrap=True))
	# Little horses grazing.
	for hx, col in [(300, "#8a5a3a"), (980, "#fff4e6"), (1080, "#5a3a2a"), (1700, "#c9874a")]:
		hy = int(prof[hx]) + 40
		c.over(hex_rgb(col), mask(W, H, lambda d, dx, hx=hx, hy=hy: _horse(d, hx, hy, 0.8, dx), blur=1.0, wrap=True))
	return c


def fence_near() -> Canvas:
	c = Canvas(W, H)
	yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
	prof = ridge_1d(W, 950, 40, 53, freqs=(1, 2, 3))
	hill = (yy > prof[None, :]).astype(np.float32)
	tint = mix(hex_rgb("#5fae48"), hex_rgb("#8fd46a"), 1 - vgrad(H, W, 900, 1080)[..., None])
	# Round trees behind the fence.
	for tx in (180, 760, 1240, 1650):
		ty = int(prof[tx]) - 40
		c.over(hex_rgb("#7a5236"), mask(W, H, lambda d, dx, tx=tx, ty=ty: d.rectangle([tx - 10 + dx, ty, tx + 10 + dx, ty + 60],
			fill=255), blur=1.0, wrap=True))
		c.over(hex_rgb("#4f9a3a"), mask(W, H, lambda d, dx, tx=tx, ty=ty: (d.ellipse([tx - 80 + dx, ty - 120, tx + dx, ty - 10], fill=255),
			d.ellipse([tx - 10 + dx, ty - 130, tx + 80 + dx, ty - 20], fill=255),
			d.ellipse([tx - 50 + dx, ty - 170, tx + 50 + dx, ty - 50], fill=255)), blur=2.0, wrap=True))
		c.over(hex_rgb("#7cc85a"), mask(W, H, lambda d, dx, tx=tx, ty=ty: (d.ellipse([tx - 50 + dx, ty - 150, tx + dx, ty - 90], fill=255),),
			blur=6.0, wrap=True) * 0.8)
	c.over(painterly(tint, 53, 0.05, 30, wrap_x=W), hill)
	# A white paddock fence along the top of the hill.
	def fence(d, dx):
		for x in range(0, W + 1, 96):
			y = float(prof[x % W])
			d.rectangle([x - 6 + dx, y - 70, x + 6 + dx, y + 10], fill=255)
		for off in (55, 28):
			pts = [(x + dx, float(prof[x % W]) - off) for x in range(0, W + 1, 16)]
			d.line(pts, fill=255, width=9)
	c.over(hex_rgb("#fffaf0"), mask(W, H, fence, blur=0.8, wrap=True))
	return c


def main() -> None:
	os.makedirs(OUT, exist_ok=True)
	jardin.recolour(f"{OUT}/poney_atlas.png", [0.30, 0.62, 0.24], [0.62, 0.88, 0.42], [0.62, 0.42, 0.24], [0.90, 0.72, 0.46])
	sky().save(f"{OUT}/bg_1_sky.png")
	hills_far().save(f"{OUT}/bg_2_hills.png")
	fence_near().save(f"{OUT}/bg_3_fence.png")


if __name__ == "__main__":
	main()
