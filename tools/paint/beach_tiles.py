"""Beach tile atlas: the painted jungle atlas recoloured (grass -> pale sand with tiny shells,
soil -> warm wet sand). Same layout as the jungle atlas. CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/beach_tiles.py
"""
from __future__ import annotations

import colorsys
import os

import numpy as np
from PIL import Image

SRC = "assets/sprites/tiles/jungle/painted/jungle_atlas.png"
OUT_DIR = "assets/sprites/tiles/beach/painted"


def main() -> None:
    img = np.asarray(Image.open(SRC).convert("RGBA"), np.float32) / 255.0
    rgb, a = img[..., :3], img[..., 3]
    hsv = np.array([colorsys.rgb_to_hsv(*p) for p in rgb.reshape(-1, 3)], np.float32).reshape(rgb.shape)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    green = np.clip((s - 0.15) * 4, 0, 1) * ((h > 0.15) & (h < 0.5))
    soil = np.clip((s - 0.15) * 4, 0, 1) * ((h <= 0.15) | (h > 0.9))
    lit = np.clip(v * 1.3 - 0.15, 0, 1)[..., None]
    sand = np.array([0.82, 0.68, 0.42]) + (np.array([1.0, 0.92, 0.66]) - np.array([0.82, 0.68, 0.42])) * lit
    wet = np.array([0.74, 0.58, 0.36]) + (np.array([0.95, 0.82, 0.56]) - np.array([0.74, 0.58, 0.36])) * lit
    out = rgb * (1 - green[..., None]) + sand * green[..., None]
    out = out * (1 - soil[..., None]) + wet * soil[..., None]
    # Tiny pink shells in the sand.
    rng = np.random.default_rng(11)
    shell = (rng.random(a.shape) > 0.992) * green
    out = out * (1 - shell[..., None]) + np.array([1.0, 0.72, 0.76]) * shell[..., None]
    res = np.dstack([np.clip(out, 0, 1), a])
    os.makedirs(OUT_DIR, exist_ok=True)
    Image.fromarray((res * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT_DIR}/beach_atlas.png", optimize=True)


if __name__ == "__main__":
    main()
