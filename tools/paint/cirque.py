"""Circus world (world 11, the travelling circus at sunset, ridden on the
pony): tile atlas (the painted jungle atlas recoloured: a red ring carpet on
warm sawdust) and 3 parallax backgrounds (1920x1080, tile horizontally): a
sunset sky turning violet with the first stars, far striped big tops and a
big wheel in the haze, and near striped ring barriers under swags of light
bulbs. CC0, made for Tiny Fury. Run from repo root: python3 tools/paint/cirque.py
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import jardin  # noqa: E402
from paintlib import Canvas, hex_rgb, mask, mix, painterly, ridge_1d, vgrad  # noqa: E402

OUT = "assets/sprites/tiles/cirque/painted"
W, H = jardin.W, jardin.H


def sky() -> Canvas:
	c = Canvas(W, H)
	t = vgrad(H, W, 0, 1000)[..., None]
	col = mix(hex_rgb("#3b2a78"), hex_rgb("#c25a9a"), np.clip(t * 1.4, 0, 1))
	col = mix(col, hex_rgb("#ffb36b"), np.clip(t * 2.0 - 1.0, 0, 1))
	c.px[..., :3] = painterly(col, 31, 0.03, 160, wrap_x=W)
	c.px[..., 3] = 1
	rng = np.random.default_rng(5)
	for _ in range(90):
		x, y, r = rng.uniform(0, W), rng.uniform(20, 480), rng.uniform(1.5, 3.5)
		c.over(hex_rgb("#fff6d8"), mask(W, H, lambda d, dx, x=x, y=y, r=r: d.ellipse([x - r + dx, y - r, x + r + dx, y + r], fill=255),
			blur=0.8, wrap=True) * rng.uniform(0.5, 1.0))
	# Long thin sunset clouds.
	for cx, cy, s in [(300, 560, 1.0), (1100, 500, 1.3), (1650, 600, 0.8)]:
		c.over(hex_rgb("#ff9ab8"), mask(W, H, lambda d, dx, cx=cx, cy=cy, s=s: d.ellipse(
			[cx - 260 * s + dx, cy - 18 * s, cx + 260 * s + dx, cy + 18 * s], fill=255), blur=10.0, wrap=True) * 0.7)
	return c


def _big_top(d, x, y, w, h, dx):
	d.polygon([(x - w + dx, y), (x - w + dx, y - h * 0.45), (x + dx, y - h), (x + w + dx, y - h * 0.45), (x + w + dx, y)], fill=255)


def tents_far() -> Canvas:
	c = Canvas(W, H)
	yy = np.mgrid[0:H, 0:W][0].astype(np.float32)
	prof = ridge_1d(W, 860, 30, 17)
	ground = (yy > prof[None, :]).astype(np.float32)
	# A big wheel, hazy.
	wx, wy, wr = 1450, 560, 210
	def wheel(d, dx):
		d.ellipse([wx - wr + dx, wy - wr, wx + wr + dx, wy + wr], outline=255, width=12)
		for k in range(12):
			a = k * np.pi / 6
			d.line([(wx + dx, wy), (wx + np.cos(a) * wr + dx, wy + np.sin(a) * wr)], fill=255, width=5)
			d.ellipse([wx + np.cos(a) * wr - 22 + dx, wy + np.sin(a) * wr - 16, wx + np.cos(a) * wr + 22 + dx, wy + np.sin(a) * wr + 22], fill=255)
		d.polygon([(wx - 120 + dx, 880), (wx + dx, wy), (wx + 120 + dx, 880)], outline=255, width=12)
	c.over(hex_rgb("#a77cc8"), mask(W, H, wheel, blur=1.5, wrap=True))
	# Striped big tops.
	for x, w, h, a, b in [(300, 230, 330, "#e86a8a", "#ffe3d0"), (760, 170, 260, "#6f8fe0", "#fff0e0"), (1080, 140, 220, "#f2a34a", "#fff3e0")]:
		m = mask(W, H, lambda d, dx, x=x, w=w, h=h: _big_top(d, x, 900, w, h, dx), blur=1.2, wrap=True)
		xx = np.mgrid[0:H, 0:W][1].astype(np.float32)
		stripe = ((np.floor((xx - x) / (w / 3.0)) % 2) == 0)[..., None]
		tint = np.where(stripe, hex_rgb(a), hex_rgb(b))
		c.over(mix(tint, hex_rgb("#c9a0d8"), 0.35), m)
		c.over(hex_rgb("#ffd24a"), mask(W, H, lambda d, dx, x=x, h=h: (d.line([(x + dx, 900 - h), (x + dx, 900 - h - 60)], fill=255, width=4),
			d.polygon([(x + dx, 900 - h - 60), (x + 40 + dx, 900 - h - 48), (x + dx, 900 - h - 36)], fill=255)), blur=1.0, wrap=True) * 0.8)
	tint = mix(hex_rgb("#7a4a6a"), hex_rgb("#b07a7a"), 1 - vgrad(H, W, 840, 1060)[..., None])
	c.over(painterly(tint, 43, 0.05, 40, wrap_x=W), ground)
	return c


def barrier_near() -> Canvas:
	c = Canvas(W, H)
	yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
	top = 930.0
	panel = (yy > top).astype(np.float32)
	stripe = ((np.floor(xx / 80.0) % 2) == 0)[..., None]
	tint = np.where(stripe, hex_rgb("#d8324a"), hex_rgb("#fff0dc"))
	c.over(painterly(tint.astype(np.float32), 61, 0.05, 30, wrap_x=W), panel)
	c.over(hex_rgb("#ffd24a"), mask(W, H, lambda d, dx: d.rectangle([0 + dx, top - 8, W + dx, top + 14], fill=255), blur=1.0, wrap=True))
	# Swags of light bulbs between poles.
	poles = list(range(0, W + 1, 480))
	c.over(hex_rgb("#5a3a6a"), mask(W, H, lambda d, dx: [d.rectangle([p - 7 + dx, 520, p + 7 + dx, top], fill=255) for p in poles],
		blur=0.8, wrap=True))
	cols = ["#fff27a", "#ff8fc8", "#8fe0ff", "#b8ff8f"]
	for p0 in poles[:-1]:
		pts = [(p0 + u * 480, 540 + 120 * np.sin(np.pi * u)) for u in np.linspace(0, 1, 40)]
		c.over(hex_rgb("#3a2638"), mask(W, H, lambda d, dx, pts=pts: d.line([(x + dx, y) for x, y in pts], fill=255, width=3), blur=0.6, wrap=True))
		for k, u in enumerate(np.linspace(0.05, 0.95, 10)):
			x, y = p0 + u * 480, 540 + 120 * np.sin(np.pi * u) + 12
			c.over(hex_rgb(cols[k % 4]), mask(W, H, lambda d, dx, x=x, y=y: d.ellipse([x - 22 + dx, y - 22, x + 22 + dx, y + 22], fill=255), blur=10.0, wrap=True) * 0.55)
			c.over(hex_rgb(cols[k % 4]), mask(W, H, lambda d, dx, x=x, y=y: d.ellipse([x - 8 + dx, y - 8, x + 8 + dx, y + 10], fill=255), blur=0.8, wrap=True))
	return c


def main() -> None:
	os.makedirs(OUT, exist_ok=True)
	jardin.recolour(f"{OUT}/cirque_atlas.png", [0.62, 0.12, 0.22], [0.98, 0.38, 0.45], [0.55, 0.33, 0.22], [0.92, 0.72, 0.46])
	sky().save(f"{OUT}/bg_1_sky.png")
	tents_far().save(f"{OUT}/bg_2_tents.png")
	barrier_near().save(f"{OUT}/bg_3_barrier.png")


if __name__ == "__main__":
	main()
