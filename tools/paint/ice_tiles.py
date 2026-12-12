"""Banquise art (world 3): ice tile atlas + 3 parallax backgrounds, all recoloured
from the painted jungle atlas / volcano backgrounds. CC0, made for Tiny Fury.
Atlas = jungle layout (rows 0-2) + row 3: slippery ice (same shapes as the
grass row 0). Run from repo root:  python3 tools/paint/ice_tiles.py
"""
from __future__ import annotations

import colorsys
import os

import numpy as np
from PIL import Image

JUNGLE = "assets/sprites/tiles/jungle/painted/jungle_atlas.png"
VOLCANO_DIR = "assets/sprites/tiles/volcano/painted"
OUT_DIR = "assets/sprites/tiles/ice/painted"
TILE = 64


def hsv(rgb: np.ndarray) -> np.ndarray:
    flat = rgb.reshape(-1, 3)
    return np.array([colorsys.rgb_to_hsv(*p) for p in flat], np.float32).reshape(rgb.shape)


def ramp(v: np.ndarray, dark: list[float], light: list[float]) -> np.ndarray:
    d, l = np.array(dark), np.array(light)
    return d + (l - d) * np.clip(v, 0, 1)[..., None]


def tiles() -> None:
    img = np.asarray(Image.open(JUNGLE).convert("RGBA"), np.float32) / 255.0
    rgb, a = img[..., :3], img[..., 3]
    h, s, v = (hsv(rgb)[..., i] for i in range(3))
    green = np.clip((s - 0.15) * 4, 0, 1) * ((h > 0.15) & (h < 0.5))
    soil = np.clip((s - 0.15) * 4, 0, 1) * ((h <= 0.15) | (h > 0.9))
    snow = ramp(v * 1.3 - 0.1, [0.62, 0.74, 0.9], [1.0, 1.0, 1.0])
    frozen = ramp(v * 1.2 - 0.1, [0.25, 0.38, 0.6], [0.62, 0.78, 0.92])
    out = rgb * (1 - green[..., None]) + snow * green[..., None]
    out = out * (1 - soil[..., None]) + frozen * soil[..., None]
    rng = np.random.default_rng(3)
    sparkle = (rng.random(a.shape) > 0.992) * green
    out = out * (1 - sparkle[..., None]) + sparkle[..., None]
    base = np.dstack([np.clip(out, 0, 1), a])
    # Row 3: slippery ice, the shape of row 0 (grass tops) but glassy cyan with streaks.
    row0 = base[:TILE].copy()
    gloss = ramp(v[:TILE] * 1.4 - 0.2, [0.45, 0.78, 0.95], [0.85, 0.97, 1.0])
    yy = np.arange(TILE)[:, None] * np.ones((1, row0.shape[1]))
    streak = (np.sin((np.arange(row0.shape[1])[None, :] * 0.35) + yy * 0.2) > 0.93) * green[:TILE]
    gloss = gloss * (1 - 0.0) + streak[..., None] * 0.25
    mask = green[:TILE, :, None]
    row0[..., :3] = np.clip(row0[..., :3] * (1 - mask) + gloss * mask, 0, 1)
    atlas = np.concatenate([base, row0], axis=0)
    os.makedirs(OUT_DIR, exist_ok=True)
    Image.fromarray((atlas * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT_DIR}/ice_atlas.png", optimize=True)


def backgrounds() -> None:
    palettes = {
        "bg_1_sky": ([0.45, 0.62, 0.86], [0.96, 0.98, 1.0]),
        "bg_2_hills": ([0.38, 0.52, 0.78], [0.9, 0.96, 1.0]),
        "bg_3_spires": ([0.22, 0.38, 0.65], [0.8, 0.93, 1.0]),
    }
    for name, (dark, light) in palettes.items():
        img = np.asarray(Image.open(f"{VOLCANO_DIR}/{name}.png").convert("RGBA"), np.float32) / 255.0
        lum = img[..., :3] @ np.array([0.3, 0.5, 0.2], np.float32)
        lum = (lum - lum.min()) / max(float(np.ptp(lum)), 1e-3)
        if name == "bg_1_sky":  # flip: bright horizon, deeper blue up high
            lum = 0.35 + 0.65 * lum
        out = np.dstack([ramp(lum, dark, light), img[..., 3]])
        Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT_DIR}/{name}.png", optimize=True)


if __name__ == "__main__":
    tiles()
    backgrounds()
