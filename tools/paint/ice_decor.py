"""Painted ice-floe decor: snowy rock, ice crystals, snowy pine. CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/ice_decor.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from paintlib import blur, fbm, hex_rgb, mix  # noqa: E402

OUT = "assets/sprites/tiles/ice/painted"
INK = hex_rgb("#1d2b45")
SS = 4


def mask(w, h, polys, soft=1.0):
    img = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(img)
    for p in polys:
        d.polygon([(x * SS, y * SS) for x, y in p], fill=255)
    m = np.asarray(img.filter(ImageFilter.GaussianBlur(soft * SS)), np.float32) / 255
    return np.clip((m - 0.5) * 8 + 0.5, 0, 1)


def paint(w, h, body, shade, dark, light, seed, name, extra=None):
    """body: mask; colour ramps dark->base->light by lighting + noise; ink outline."""
    H, W = h * SS, w * SS
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    top = np.clip(1.2 - yy / H * 1.3 - (xx / W - 0.3) * 0.5, 0, 1)
    t = np.clip(top * 0.8 + (blur(body, 6 * SS) - 0.5) * 0.4 + (fbm(H, W, 10 * SS, seed, 3) - 0.5) * 0.3, 0, 1)
    col = mix(dark, shade, np.clip(t * 2, 0, 1)[..., None])
    col = mix(col, light, np.clip(t * 2 - 1, 0, 1)[..., None])
    alpha = body
    if extra is not None:
        col, alpha = extra(col, alpha, xx, yy)
    edge = np.clip(np.clip((1 - blur(alpha, 1.6 * SS)) * 2.2, 0, 1) * alpha * 1.6, 0, 1)
    col = mix(col, INK, edge[..., None] * 0.85)
    img = np.dstack([col, alpha])
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").resize((w, h), Image.LANCZOS).save(f"{OUT}/{name}.png", optimize=True)


def rock():
    w = h = 64
    body = mask(w, h, [[(8, 60), (12, 40), (24, 28), (42, 27), (54, 38), (58, 60)]], 3)

    def snow(col, a, xx, yy):
        cap = np.clip(1 - (yy - 26 * SS) / (11 * SS) + (fbm(h * SS, w * SS, 5 * SS, 4, 3) - 0.5) * 0.9, 0, 1) * a
        return mix(col, hex_rgb("#fafdff"), blur(cap, SS)[..., None]), a
    paint(w, h, body, hex_rgb("#7d8fb0"), hex_rgb("#46557a"), hex_rgb("#c7d4ea"), 3, "rock", snow)


def crystals():
    w, h = 96, 96
    polys = [
        [(10, 90), (18, 44), (28, 20), (38, 44), (44, 90)],
        [(36, 90), (46, 52), (60, 8), (72, 50), (80, 90)],
        [(64, 90), (74, 56), (84, 40), (92, 60), (94, 90)],
    ]
    body = mask(w, h, polys, 0.6)
    yy = np.mgrid[0:h * SS, 0:w * SS][0].astype(np.float32)
    fade = np.clip((h * SS - 2 * SS - yy) / (3 * SS), 0, 1)

    def glass(col, a, xx, yy):
        facet = (np.sin((xx + yy * 0.6) / (7 * SS)) > 0.55).astype(np.float32)
        col = mix(col, hex_rgb("#ffffff"), blur(facet, SS)[..., None] * 0.55)
        return col, a * np.clip((h * SS - 2 * SS - yy) / (3 * SS), 0, 1)
    paint(w, h, body * fade, hex_rgb("#58b4e8"), hex_rgb("#2c78c4"), hex_rgb("#d2f4ff"), 8, "crystals", glass)


def pine():
    w, h = 96, 160
    tiers = [[(48, 6), (22, 62), (74, 62)], [(48, 40), (14, 106), (82, 106)], [(48, 76), (6, 146), (90, 146)]]
    trunk = [[(41, 140), (55, 140), (55, 160), (41, 160)]]
    body = mask(w, h, tiers + trunk, 1.2)
    trunk_m = mask(w, h, trunk, 0.6)

    def snowy(col, a, xx, yy):
        wob = fbm(h * SS, w * SS, 6 * SS, 9, 3)
        snow = np.zeros_like(a)
        for apex_y, base_y in ((6, 62), (40, 106), (76, 146)):
            band = np.clip(1 - (yy - apex_y * SS) / ((base_y - apex_y) * SS * 0.42) + (wob - 0.5) * 0.7, 0, 1)
            snow = np.maximum(snow, band * ((yy >= apex_y * SS) & (yy <= base_y * SS)))
        snow = blur(snow * a * (1 - trunk_m), SS)
        col = mix(col, hex_rgb("#fafdff"), snow[..., None])
        col = mix(col, hex_rgb("#7a5a3c"), trunk_m[..., None] * (1 - snow[..., None]))
        return col, a
    paint(w, h, body, hex_rgb("#2f8a62"), hex_rgb("#17503c"), hex_rgb("#6cc690"), 5, "pine", snowy)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    rock()
    crystals()
    pine()
