"""Candy world (Pays des Bonbons): tile atlas (the painted jungle atlas recoloured:
grass -> pink strawberry icing, soil -> biscuit) and 3 parallax backgrounds
(1920x1080, tile horizontally): a pink sky with cotton-candy clouds, gumdrop
hills, and a row of giant lollipops and candy canes. CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/bonbons.py
"""
from __future__ import annotations

import colorsys
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import jungle_bg as jb  # noqa: E402
from paintlib import Canvas, hex_rgb, mask, mix, painterly, ridge_1d, vgrad  # noqa: E402

SRC = "assets/sprites/tiles/jungle/painted/jungle_atlas.png"
OUT = "assets/sprites/tiles/bonbons/painted"
W, H = jb.W, jb.H


def tiles() -> None:
    img = np.asarray(Image.open(SRC).convert("RGBA"), np.float32) / 255.0
    rgb, a = img[..., :3], img[..., 3]
    hsv = np.array([colorsys.rgb_to_hsv(*p) for p in rgb.reshape(-1, 3)], np.float32).reshape(rgb.shape)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    green = np.clip((s - 0.15) * 4, 0, 1) * ((h > 0.15) & (h < 0.5))
    soil = np.clip((s - 0.15) * 4, 0, 1) * ((h <= 0.15) | (h > 0.9))
    light = np.clip(v * 1.3 - 0.15, 0, 1)[..., None]
    icing_dark, icing_lit = np.array([0.93, 0.45, 0.66]), np.array([1.0, 0.80, 0.90])
    bisc_dark, bisc_lit = np.array([0.70, 0.45, 0.28]), np.array([0.96, 0.78, 0.52])
    top = icing_dark + (icing_lit - icing_dark) * light
    body = bisc_dark + (bisc_lit - bisc_dark) * light
    out = rgb * (1 - green[..., None]) + top * green[..., None]
    out = out * (1 - soil[..., None]) + body * soil[..., None]
    res = np.dstack([np.clip(out, 0, 1), a])
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((res * 255 + 0.5).astype(np.uint8), "RGBA").save(f"{OUT}/bonbons_atlas.png", optimize=True)


def sky() -> Canvas:
    c = Canvas(W, H)
    t = vgrad(H, W, 0, 1000)[..., None]
    col = mix(hex_rgb("#ff9fcf"), hex_rgb("#ffd6ea"), np.clip(t * 1.3, 0, 1))
    col = mix(col, hex_rgb("#fff2d6"), np.clip(t * 1.6 - 0.9, 0, 1))
    c.px[..., :3] = painterly(col, 11, 0.03, 160, wrap_x=W)
    c.px[..., 3] = 1
    for i, (x, y, s) in enumerate([(260, 210, 150), (820, 130, 110), (1380, 250, 160), (1790, 160, 100)]):
        jb.cloud(c, x, y, s, 130 + i, lit="#fff4fb", mid="#ffd9ee", dark="#e9a6cf", rim="#fff1c9", opacity=0.8)
    return c


def hills() -> Canvas:
    """Gumdrop hills: rounded humps in candy colours, far and hazy."""
    c = Canvas(W, H)
    colours = ["#b48cff", "#7fd6c8", "#ffb36b", "#ff7aa8", "#8ec5ff"]
    rng = np.random.default_rng(7)
    xs = np.linspace(0, W, 9, endpoint=False) + rng.uniform(-40, 40, 9)
    for i, x in enumerate(xs):
        r = rng.uniform(150, 230)
        base = 900 + rng.uniform(-30, 30)
        col = hex_rgb(colours[i % len(colours)])

        def draw(d, dx, x=x, r=r, base=base):
            d.ellipse([x - r + dx, base - r * 1.1, x + r + dx, base + r * 1.1], fill=255)
        m = mask(W, H, draw, blur=2.0, wrap=True)
        shade_t = 1 - vgrad(H, W, base - r * 1.1, base + r * 0.6)[..., None]
        tint = mix(col * 0.75, mix(col, np.array([1, 1, 1]), 0.45), shade_t)
        tint = mix(tint, hex_rgb("#ffd6ea"), 0.35)  # haze
        c.over(painterly(tint, 40 + i, 0.05, 30), m * 0.95)
    # sugar sparkles on the hills
    sp = rng.uniform(0, 1, (H, W)) > 0.9993
    c.over(np.array([1, 1, 1]), sp.astype(np.float32) * (vgrad(H, W, 650, 800)))
    return c


def lollipops() -> Canvas:
    """Giant lollipops and candy canes standing on the horizon (near layer)."""
    c = Canvas(W, H)
    rng = np.random.default_rng(21)
    swirl_cols = [("#ff5fa2", "#fff4fb"), ("#ffd93b", "#ff9f3b"), ("#7fd6c8", "#fff4fb"), ("#b48cff", "#ffd6ea")]
    for i, x in enumerate([180, 640, 1090, 1560]):
        r = rng.uniform(95, 125)
        cy = rng.uniform(560, 640)
        a, b = (hex_rgb(s) for s in swirl_cols[i % 4])
        stick = mask(W, H, lambda d, dx, x=x, cy=cy: d.rectangle([x - 9 + dx, cy, x + 9 + dx, H], fill=255), wrap=True)
        c.over(hex_rgb("#fff7ee"), stick)
        disk = mask(W, H, lambda d, dx, x=x, cy=cy, r=r: d.ellipse([x - r + dx, cy - r, x + r + dx, cy + r], fill=255),
                    blur=1.2, wrap=True)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        dxp = (xx - x + W / 2) % W - W / 2
        ang = np.arctan2(yy - cy, dxp)
        rad = np.hypot(dxp, yy - cy)
        swirl = (np.sin(ang * 1 + rad / 14.0) > 0).astype(np.float32)[..., None]
        col = mix(a, b, swirl)
        light = np.clip(1 - np.hypot(dxp + r * 0.35, yy - cy + r * 0.35) / (r * 1.6), 0, 1)[..., None]
        col = mix(col * 0.85, np.array([1, 1, 1]), light * 0.35)
        c.over(col, disk)
    for x in [410, 870, 1330, 1800]:
        h0 = rng.uniform(620, 700)
        cane = mask(W, H, lambda d, dx, x=x, h0=h0: (
            d.rectangle([x - 14 + dx, h0, x + 14 + dx, H], fill=255),
            # hook centred on the stick's top so the two meet without a gap
            d.arc([x - 14 + dx, h0 - 50, x + 86 + dx, h0 + 50], 180, 360, fill=255, width=28)), wrap=True)
        yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
        stripes = (np.sin((yy + xx) / 11.0) > 0).astype(np.float32)[..., None]
        c.over(mix(hex_rgb("#fff7ee"), hex_rgb("#ff3b5c"), stripes), cane)
    return c


def main() -> None:
    tiles()
    sky().save(f"{OUT}/bg_1_sky.png")
    hills().save(f"{OUT}/bg_2_hills.png")
    lollipops().save(f"{OUT}/bg_3_lollipops.png")


if __name__ == "__main__":
    main()
