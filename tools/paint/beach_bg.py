"""Painted beach backgrounds (sky + sea horizon, far islands). The 3rd layer reuses the jungle
palms. 1920x1080, tile horizontally. CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/beach_bg.py
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import jungle_bg as jb  # noqa: E402
from paintlib import Canvas, blur, fbm, hex_rgb, mix, painterly, radial, ridge_1d, vgrad  # noqa: E402

W, H = jb.W, jb.H
OUT = "assets/sprites/tiles/beach/painted"
HORIZON = 640


def paint_sky() -> Canvas:
    c = Canvas(W, H)
    t = vgrad(H, W, 0, HORIZON)[..., None]
    sky = mix(hex_rgb("#4aa8ee"), hex_rgb("#cdeeff"), np.clip(t, 0, 1))
    c.px[..., :3] = painterly(sky, 7, 0.03, 160, wrap_x=W)
    c.px[..., 3] = 1
    c.over(hex_rgb("#fff3b0"), radial(H, W, 1500, 170, 180) ** 2 * 0.9)
    c.over(hex_rgb("#ffe066"), radial(H, W, 1500, 170, 70) > 0.5)
    for i, (x, y, s) in enumerate([(250, 160, 170), (820, 90, 130), (1180, 260, 150), (1780, 330, 120)]):
        jb.cloud(c, x, y, s, 30 + i)
    # sea: turquoise band to the bottom with a bright horizon line and sun glitter
    y = np.arange(H, dtype=np.float32)[:, None, None]
    sea_t = np.clip((y - HORIZON) / (H - HORIZON), 0, 1)
    sea = mix(hex_rgb("#7fe0e6"), hex_rgb("#1f8fc4"), sea_t)
    sea = sea * (1 + (fbm(H, W, 24, 5, 3, wrap_x=W)[..., None] - 0.5) * 0.18)
    m = (np.arange(H)[:, None] >= HORIZON).astype(np.float32) * np.ones((1, W), np.float32)
    c.over(sea, m)
    c.over(hex_rgb("#ffffff"), np.clip(1 - np.abs(np.arange(H)[:, None] - HORIZON) / 3, 0, 1) * np.ones((1, W), np.float32) * 0.8)
    return c


def paint_islands() -> Canvas:
    c = Canvas(W, H)
    for k, (cx, w, hgt, col) in enumerate([(380, 300, 90, "#4d9a8a"), (1250, 420, 120, "#3f8a7a"), (1780, 220, 70, "#5aa898")]):
        xs = np.arange(W, dtype=np.float32)
        prof = HORIZON + 6 - hgt * np.clip(1 - ((xs - cx) / w) ** 2, 0, 1) ** 0.7
        m = jb.ridge_mask(W, H, prof)
        m = m * (np.arange(H)[:, None] <= HORIZON + 6)
        c.over(hex_rgb(col), m)
    # foam line + gentle waves near the bottom of the screen
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    for k, base in enumerate((760, 860, 960)):
        wave = base + 7 * np.sin(x / (70 + 25 * k) + k * 2)
        c.over(hex_rgb("#ffffff"), np.clip(1 - np.abs(y - wave) / 3, 0, 1) * 0.55)
    return c


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    paint_sky().save(f"{OUT}/bg_1_sky.png")
    paint_islands().save(f"{OUT}/bg_2_islands.png")


if __name__ == "__main__":
    main()
