"""Giant Garden (world 7): tile atlas (the painted jungle atlas recoloured:
fresh lawn on dark garden soil) and 3 parallax backgrounds (1920x1080, tile
horizontally): a soft morning sky, far hedges with giant grass blades, and a
row of giant flowers (daisies, tulips, sunflowers). CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/jardin.py
"""
from __future__ import annotations

import colorsys
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import jungle_bg as jb  # noqa: E402
from paintlib import Canvas, hex_rgb, mask, mix, painterly, vgrad  # noqa: E402

SRC = "assets/sprites/tiles/jungle/painted/jungle_atlas.png"
W, H = jb.W, jb.H


def recolour(out_path: str, top_dark, top_lit, body_dark, body_lit) -> None:
	img = np.asarray(Image.open(SRC).convert("RGBA"), np.float32) / 255.0
	rgb, a = img[..., :3], img[..., 3]
	hsv = np.array([colorsys.rgb_to_hsv(*p) for p in rgb.reshape(-1, 3)], np.float32).reshape(rgb.shape)
	h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
	green = np.clip((s - 0.15) * 4, 0, 1) * ((h > 0.15) & (h < 0.5))
	soil = np.clip((s - 0.15) * 4, 0, 1) * ((h <= 0.15) | (h > 0.9))
	light = np.clip(v * 1.3 - 0.15, 0, 1)[..., None]
	top = np.array(top_dark) + (np.array(top_lit) - np.array(top_dark)) * light
	body = np.array(body_dark) + (np.array(body_lit) - np.array(body_dark)) * light
	out = rgb * (1 - green[..., None]) + top * green[..., None]
	out = out * (1 - soil[..., None]) + body * soil[..., None]
	res = np.dstack([np.clip(out, 0, 1), a])
	os.makedirs(os.path.dirname(out_path), exist_ok=True)
	Image.fromarray((res * 255 + 0.5).astype(np.uint8), "RGBA").save(out_path, optimize=True)


OUT = "assets/sprites/tiles/jardin/painted"


def sky() -> Canvas:
	c = Canvas(W, H)
	t = vgrad(H, W, 0, 1000)[..., None]
	col = mix(hex_rgb("#8fd3ff"), hex_rgb("#d8f1ff"), np.clip(t * 1.3, 0, 1))
	col = mix(col, hex_rgb("#fff4d0"), np.clip(t * 1.6 - 0.9, 0, 1))
	c.px[..., :3] = painterly(col, 17, 0.03, 160, wrap_x=W)
	c.px[..., 3] = 1
	for i, (x, y, s) in enumerate([(300, 190, 140), (900, 120, 100), (1450, 230, 150), (1800, 140, 90)]):
		jb.cloud(c, x, y, s, 170 + i, opacity=0.85)
	return c


def hedges() -> Canvas:
	"""Far hedges (rounded, hazy) with giant grass blades in front."""
	c = Canvas(W, H)
	rng = np.random.default_rng(5)
	for i, x in enumerate(np.linspace(0, W, 7, endpoint=False) + rng.uniform(-60, 60, 7)):
		r = rng.uniform(170, 240)
		base = 880 + rng.uniform(-30, 20)
		m = mask(W, H, lambda d, dx, x=x, r=r, base=base: d.ellipse([x - r * 1.3 + dx, base - r, x + r * 1.3 + dx, base + r], fill=255),
				blur=2.0, wrap=True)
		tint = mix(hex_rgb("#3f8f4a"), hex_rgb("#8fd08a"), 1 - vgrad(H, W, base - r, base + r * 0.5)[..., None])
		c.over(painterly(mix(tint, hex_rgb("#d8f1ff"), 0.35), 60 + i, 0.06, 30), m * 0.95)
	for i in range(26):
		x = rng.uniform(0, W)
		h0 = rng.uniform(560, 760)
		lean = rng.uniform(-70, 70)
		wdt = rng.uniform(16, 28)
		m = mask(W, H, lambda d, dx, x=x, h0=h0, lean=lean, wdt=wdt: d.polygon(
			[(x - wdt + dx, H), (x + wdt + dx, H), (x + lean + dx, h0)], fill=255), blur=1.0, wrap=True)
		col = hex_rgb(["#5fb04f", "#78c25a", "#4c9a44"][i % 3])
		c.over(mix(col, hex_rgb("#d8f1ff"), 0.2), m)
	return c


def flowers() -> Canvas:
	"""Giant flowers on tall stems (near layer)."""
	c = Canvas(W, H)
	rng = np.random.default_rng(23)
	kinds = [("#fff7ee", "#ffd93b"), ("#ff7aa8", "#ffd93b"), ("#ffd93b", "#7a4a24"), ("#b48cff", "#fff4b0"), ("#ff5f5f", "#ffd93b")]
	for i, x in enumerate([150, 520, 880, 1230, 1620]):
		top = rng.uniform(430, 560)
		petal, heart = (hex_rgb(s) for s in kinds[i])
		stem = mask(W, H, lambda d, dx, x=x, top=top: d.line([(x + dx, top), (x + 20 + dx, H)], fill=255, width=22), wrap=True)
		c.over(hex_rgb("#3f8f3a"), stem)
		leaf = mask(W, H, lambda d, dx, x=x, top=top: d.ellipse([x + 10 + dx, top + 200, x + 130 + dx, top + 250], fill=255), blur=1.0, wrap=True)
		c.over(hex_rgb("#4caf3a"), leaf)
		r = rng.uniform(85, 120)
		n = 8 if i % 2 == 0 else 6
		for k in range(n):
			a = 2 * np.pi * k / n
			px, py = x + np.cos(a) * r * 0.75, top + np.sin(a) * r * 0.75
			pm = mask(W, H, lambda d, dx, px=px, py=py, r=r: d.ellipse([px - r * 0.45 + dx, py - r * 0.45, px + r * 0.45 + dx, py + r * 0.45], fill=255),
					blur=1.0, wrap=True)
			c.over(mix(petal * 0.85, petal, 0.5 + 0.5 * np.cos(a + 2)), pm)
		hm = mask(W, H, lambda d, dx, x=x, top=top, r=r: d.ellipse([x - r * 0.4 + dx, top - r * 0.4, x + r * 0.4 + dx, top + r * 0.4], fill=255),
				blur=1.0, wrap=True)
		c.over(heart, hm)
	return c


def main() -> None:
	recolour(f"{OUT}/jardin_atlas.png", [0.30, 0.62, 0.22], [0.62, 0.88, 0.40], [0.30, 0.19, 0.11], [0.55, 0.38, 0.22])
	sky().save(f"{OUT}/bg_1_sky.png")
	hedges().save(f"{OUT}/bg_2_hedges.png")
	flowers().save(f"{OUT}/bg_3_flowers.png")


if __name__ == "__main__":
	main()
