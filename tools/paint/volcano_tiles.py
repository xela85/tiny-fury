"""Volcano tile atlas: the painted jungle atlas recoloured (grass -> warm ash
crust with glowing embers, soil -> dark basalt), same layout so the same tile
coordinates work. CC0, made for Tiny Fury.
Run from repo root after tools/paint/jungle_tiles.py:
    python3 tools/paint/volcano_tiles.py
"""
from __future__ import annotations

import os

import numpy as np
from PIL import Image

SRC = "assets/sprites/tiles/jungle/painted/jungle_atlas.png"
OUT_DIR = "assets/sprites/tiles/volcano/painted"


def rgb_to_hsv(rgb: np.ndarray) -> np.ndarray:
    import colorsys
    flat = rgb.reshape(-1, 3)
    return np.array([colorsys.rgb_to_hsv(*p) for p in flat], np.float32).reshape(rgb.shape)


def main() -> None:
    img = np.asarray(Image.open(SRC).convert("RGBA"), np.float32) / 255.0
    rgb, a = img[..., :3], img[..., 3]
    hsv = rgb_to_hsv(rgb)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    green = np.clip((s - 0.15) * 4, 0, 1) * ((h > 0.15) & (h < 0.5))
    soil = np.clip((s - 0.15) * 4, 0, 1) * ((h <= 0.15) | (h > 0.9))
    # Grass -> ash crust: dusky mauve-grey, lighter where the grass was lit.
    ash_dark, ash_light = np.array([0.24, 0.17, 0.22]), np.array([0.62, 0.5, 0.52])
    ash = ash_dark + (ash_light - ash_dark) * np.clip(v * 1.3 - 0.15, 0, 1)[..., None]
    # Soil -> dark warm basalt.
    bas_dark, bas_light = np.array([0.2, 0.1, 0.1]), np.array([0.52, 0.27, 0.22])
    basalt = bas_dark + (bas_light - bas_dark) * np.clip(v * 1.2 - 0.1, 0, 1)[..., None]
    out = rgb * (1 - green[..., None]) + ash * green[..., None]
    out = out * (1 - soil[..., None]) + basalt * soil[..., None]
    # Little glowing embers in the ash crust.
    rng = np.random.default_rng(5)
    ember = (rng.random(a.shape) > 0.985) * green
    glow = np.clip(np.asarray(Image.fromarray((ember * 255).astype(np.uint8)).resize(
        (a.shape[1], a.shape[0])), np.float32) / 255, 0, 1)
    out = out * (1 - glow[..., None]) + np.array([1.0, 0.62, 0.2]) * glow[..., None]
    res = np.dstack([np.clip(out, 0, 1), a])
    os.makedirs(OUT_DIR, exist_ok=True)
    Image.fromarray((res * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT_DIR}/volcano_atlas.png", optimize=True)


if __name__ == "__main__":
    main()
