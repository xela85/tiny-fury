"""Cloud-castle world: tile atlas (the painted jungle atlas recoloured: grass -> white
cloud top, soil -> lavender cloud body) and 3 parallax backgrounds (1920x1080, tile
horizontally). CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/nuages.py
"""
from __future__ import annotations

import colorsys
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import jungle_bg as jb  # noqa: E402
from paintlib import Canvas, hex_rgb, mix, painterly, vgrad  # noqa: E402

SRC = "assets/sprites/tiles/jungle/painted/jungle_atlas.png"
OUT = "assets/sprites/tiles/nuages/painted"
W, H = jb.W, jb.H


def tiles() -> None:
    img = np.asarray(Image.open(SRC).convert("RGBA"), np.float32) / 255.0
    rgb, a = img[..., :3], img[..., 3]
    hsv = np.array([colorsys.rgb_to_hsv(*p) for p in rgb.reshape(-1, 3)], np.float32).reshape(rgb.shape)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    green = np.clip((s - 0.15) * 4, 0, 1) * ((h > 0.15) & (h < 0.5))
    soil = np.clip((s - 0.15) * 4, 0, 1) * ((h <= 0.15) | (h > 0.9))
    light = np.clip(v * 1.3 - 0.15, 0, 1)[..., None]
    top = np.array([0.80, 0.86, 0.97]) + (np.array([1.0, 0.98, 0.98]) - np.array([0.80, 0.86, 0.97])) * light
    body = np.array([0.62, 0.62, 0.84]) + (np.array([0.88, 0.84, 0.96]) - np.array([0.62, 0.62, 0.84])) * light
    out = rgb * (1 - green[..., None]) + top * green[..., None]
    out = out * (1 - soil[..., None]) + body * soil[..., None]
    res = np.dstack([np.clip(out, 0, 1), a])
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((res * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT}/nuages_atlas.png", optimize=True)


def sky() -> Canvas:
    c = Canvas(W, H)
    t = vgrad(H, W, 0, 1000)[..., None]
    col = mix(hex_rgb("#6fb4f0"), hex_rgb("#c9e6ff"), np.clip(t * 1.3, 0, 1))
    col = mix(col, hex_rgb("#ffe3ec"), np.clip(t * 1.6 - 0.9, 0, 1))
    c.px[..., :3] = painterly(col, 3, 0.03, 160, wrap_x=W)
    c.px[..., 3] = 1
    for i, (x, y, s) in enumerate([(250, 200, 150), (800, 120, 110), (1350, 260, 160), (1780, 150, 100)]):
        jb.cloud(c, x, y, s, 30 + i, lit="#ffffff", mid="#f2f6ff", dark="#c4d2ee", rim="#fff1c9", opacity=0.7)
    return c


def far_clouds() -> Canvas:
    c = Canvas(W, H)
    for i, (x, y, s) in enumerate([(150, 620, 200), (700, 700, 240), (1250, 600, 210), (1750, 720, 230)]):
        jb.cloud(c, x, y, s, 50 + i, lit="#ffffff", mid="#eef2ff", dark="#b7c3e6", rim="#ffe9c9", opacity=0.9)
    return c


def near_clouds() -> Canvas:
    c = Canvas(W, H)
    for i, (x, y, s) in enumerate([(100, 1000, 260), (620, 1040, 300), (1180, 990, 270), (1700, 1030, 290)]):
        jb.cloud(c, x, y, s, 70 + i, lit="#ffffff", mid="#f4eeff", dark="#b2aee0", rim="#ffe9c9", opacity=0.95)
    return c


def main() -> None:
    tiles()
    sky().save(f"{OUT}/bg_1_sky.png")
    far_clouds().save(f"{OUT}/bg_2_clouds.png")
    near_clouds().save(f"{OUT}/bg_3_puffs.png")


if __name__ == "__main__":
    main()
