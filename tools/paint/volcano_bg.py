"""Painted volcano backgrounds for world 2 (3 parallax layers, 1920x1080, tile horizontally).
Dusky orange sky with ash clouds, an erupting volcano, dark basalt hills with lava rivers and
rim light, and near rock spires with glowing cracks. CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/volcano_bg.py
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import jungle_bg as jb  # noqa: E402
from paintlib import Canvas, blur, fbm, hex_rgb, mask, mix, painterly, radial, ridge_1d, vgrad  # noqa: E402

W, H = jb.W, jb.H
OUT = "assets/sprites/tiles/volcano/painted"
HAZE = hex_rgb("#e9a07a")
GLOW = hex_rgb("#ff8a3d")


def ridge(prof):
    return jb.ridge_mask(W, H, prof)


def rim_light(m, strength, color, offset=10):
    """Light on the top edge of a silhouette (lava glow / sky)."""
    edge = np.clip(m - np.roll(blur(m, 4), offset, axis=0), 0, 1)
    return edge * strength


def paint_sky():
    c = Canvas(W, H)
    t = vgrad(H, W, 0, 900)[..., None]
    sky = mix(hex_rgb("#3a2a5e"), hex_rgb("#c0567a"), np.clip(t * 1.5, 0, 1))
    sky = mix(sky, hex_rgb("#ffb36b"), np.clip(t * 1.6 - 0.7, 0, 1))
    c.px[..., :3] = painterly(sky, 3, 0.04, 160, wrap_x=W)
    c.px[..., 3] = 1
    for i, (x, y, s) in enumerate([(300, 150, 160), (900, 90, 120), (1500, 200, 170), (1850, 120, 90)]):
        jb.cloud(c, x, y, s, 70 + i, lit="#f6b9a0", mid="#a8708e", dark="#4b3558", rim="#ffcf9a", opacity=0.85)
    # big volcano, centre
    vx = 960
    xs = np.arange(W, dtype=np.float32)
    cone = 360 + np.abs(xs - vx) ** 1.08 * 0.62
    prof = np.minimum(ridge_1d(W, 620, 50, 8), np.where(np.abs(xs - vx) < 60, 372 + 0 * xs, cone))
    m = ridge(prof)
    rock = mix(hex_rgb("#4a2f45"), hex_rgb("#6b3f4f"), vgrad(H, W, 360, 900)[..., None])
    rock = rock * (1 + (fbm(H, W, 50, 4, 4, wrap_x=W)[..., None] - 0.5) * 0.25)
    rock = rock + (np.clip((xs - vx) / 400 + 0.5, 0, 1)[None, :, None] - 0.5) * 0.06
    c.over(mix(rock, HAZE, 0.25), m)
    # lava streams down the cone
    def streams(d, dx):
        for k, (ox, wig) in enumerate([(-30, 1.0), (20, -1.3), (5, 0.7)]):
            pts = [(vx + ox + wig * 40 * math.sin(y / 60.0) + (y - 380) * 0.35 * np.sign(ox + 1e-3), y) for y in range(375, 640, 8)]
            d.line([(x + dx, y) for x, y in pts], fill=255, width=9 - k * 2)
    lava = mask(W, H, streams, blur=2) * m
    c.over(hex_rgb("#ff9a3c"), lava)
    c.over(hex_rgb("#ffe08a"), blur(lava, 1) * 0.5 * (lava > 0.6))
    c.over(GLOW, blur(lava, 18) * 0.5)
    c.over(hex_rgb("#ffd27a"), radial(H, W, vx, 375, 120) ** 2 * 0.9)
    # eruption plume (dark ash with glowing base)
    rng = np.random.default_rng(5)

    def plume(d, dx):
        for k in range(14):
            r = 30 + k * 11
            x = vx + math.sin(k * 0.7) * 25 + k * 8 + dx
            y = 340 - k * 26
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    pm = mask(W, H, plume, blur=8)
    pcol = mix(hex_rgb("#ff9b5a"), hex_rgb("#5d4660"), vgrad(H, W, 200, 360)[..., None] * -1 + 1)
    pcol = painterly(pcol, 9, 0.12, 30)
    c.over(pcol, pm * 0.9)
    return c


def paint_hills():
    c = Canvas(W, H)
    for k, (base, amp, seed, colr, haze_t) in enumerate([(640, 60, 41, "#3b2333", 0.35), (760, 50, 43, "#2c1a28", 0.15)]):
        prof = ridge_1d(W, base, amp, seed)
        m = ridge(prof)
        col = mix(hex_rgb(colr), hex_rgb(colr) * 0.7, vgrad(H, W, base - amp, H)[..., None])
        col = col * (1 + (fbm(H, W, 30, seed, 4, wrap_x=W)[..., None] - 0.5) * 0.35)
        col = mix(col, HAZE * 0.8, haze_t)
        c.over(col, m)
        c.over(hex_rgb("#ff9e5e"), rim_light(m, 0.8, None, 8) * (0.8 - k * 0.3))
    # lava river in the valley
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    river_y = np.broadcast_to(ridge_1d(W, 905, 22, 91, freqs=(2, 3, 5))[None, :], (H, W))
    river = np.clip(1 - np.abs(y - river_y) / 14, 0, 1) * (c.px[..., 3] > 0)
    c.over(hex_rgb("#ff8a2c"), river)
    c.over(hex_rgb("#ffe39a"), np.clip(1 - np.abs(y - river_y) / 5, 0, 1) * 0.7 * (c.px[..., 3] > 0))
    c.over(GLOW, blur(river, 30) * 0.45 * (c.px[..., 3] > 0))
    return c


def spire(c: Canvas, x, base, height, width, seed):
    rng = np.random.default_rng(seed)
    pts_l, pts_r = [], []
    for i in range(12):
        t = i / 11
        w = width * (1 - t) ** 0.8 * (0.8 + 0.4 * rng.random())
        pts_l.append((x - w + rng.normal(0, 4), base - height * t))
        pts_r.append((x + w + rng.normal(0, 4), base - height * t))
    poly = pts_l + pts_r[::-1]
    m = mask(W, H, lambda d, dx: d.polygon([(px + dx, py) for px, py in poly], fill=255), blur=1, wrap=True)
    xs = np.arange(W, dtype=np.float32)[None, :]
    side = np.clip((xs - x) / width * 0.5 + 0.5, 0, 1)
    col = mix(hex_rgb("#22141f"), hex_rgb("#5b3446"), side[..., None])
    col = painterly(col, seed, 0.12, 18, wrap_x=W)
    c.over(col, m)
    # glowing cracks
    cracks = mask(W, H, lambda d, dx: [d.line([(x + rng.normal(0, width * 0.3) + dx, base - height * f), (x + rng.normal(0, width * 0.3) + dx, base - height * (f + 0.15))], fill=255, width=3) for f in (0.1, 0.3, 0.5)], blur=0.8, wrap=True) * m
    c.over(hex_rgb("#ff9b3d"), cracks)
    c.over(GLOW, blur(cracks, 6) * 0.6)
    c.over(hex_rgb("#ffb27a"), rim_light(m, 0.6, None, 6))


def paint_near():
    c = Canvas(W, H)
    for i, (x, h, w) in enumerate([(180, 420, 70), (620, 300, 55), (1100, 480, 80), (1500, 340, 60), (1800, 260, 50)]):
        spire(c, x, 1040, h, w, 200 + i)
    # dark rubble at the bottom
    prof = ridge_1d(W, 990, 25, 77, freqs=(3, 5, 9, 14))
    m = ridge(prof)
    col = painterly(mix(hex_rgb("#2a1823"), hex_rgb("#160c14"), vgrad(H, W, 960, H)[..., None]), 78, 0.15, 14, wrap_x=W)
    c.over(col, m)
    c.over(hex_rgb("#ff9e5e"), rim_light(m, 0.7, None, 5))
    return c


def main():
    os.makedirs(OUT, exist_ok=True)
    paint_sky().save(f"{OUT}/bg_1_sky.png")
    paint_hills().save(f"{OUT}/bg_2_hills.png")
    paint_near().save(f"{OUT}/bg_3_spires.png")


if __name__ == "__main__":
    main()
