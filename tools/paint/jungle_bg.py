"""Painted jungle backgrounds (3 parallax layers, 1920x1080, tile horizontally).

Run from repo root:  python3 tools/paint/jungle_bg.py
Writes assets/sprites/tiles/jungle/painted/bg_*.png. CC0, made for Tiny Fury.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402
from paintlib import (Canvas, blob_crown, blur, fbm, hex_rgb, mask, mix, over_patch, painterly, radial, ridge_1d, vgrad)  # noqa: E402

W, H = 1920, 1080
OUT = "assets/sprites/tiles/jungle/painted"
SUN = (1480.0, 210.0)
HAZE = hex_rgb("#cfe6ee")


def ridge_mask(w, h, prof):
    y = np.arange(h, dtype=np.float32)[:, None]
    return np.clip(y - prof[None, :] + 0.5, 0, 1)


def cloud(c: Canvas, cx, cy, size, seed, lit="#fffaf0", mid="#f3efe9", dark="#b9c3dc", rim="#fff1c9", opacity=0.95):
    rng = np.random.default_rng(seed)
    blobs = []
    for _ in range(14):
        bx = cx + rng.normal(0, size * 0.55)
        by = cy - abs(rng.normal(0, size * 0.18))
        r = size * rng.uniform(0.22, 0.42) * (1.2 - abs(bx - cx) / (size * 2))
        blobs.append((bx, by, max(r, size * 0.12)))
    base_y = cy + size * 0.18

    def draw(d, dx):
        for bx, by, r in blobs:
            d.ellipse([bx - r + dx, by - r, bx + r + dx, min(by + r, base_y + r * 0.2)], fill=255)
    m = mask(W, H, draw, blur=2.5, wrap=True)
    m *= 0.75 + 0.25 * fbm(H, W, 30, seed, 3, wrap_x=W * 0 or 0)
    m = np.clip((m - 0.15) * 1.4, 0, 1)
    top = cy - size * 0.6
    t = 1 - vgrad(H, W, top, base_y + size * 0.15)
    lit, mid, dark = hex_rgb(lit), hex_rgb(mid), hex_rgb(dark)
    col = mix(dark, mix(mid, lit, np.clip(t * 2 - 1, 0, 1)[..., None]), np.clip(t * 2, 0, 1)[..., None])
    # warm sunlit rim on the sun side
    sun = np.maximum(radial(H, W, SUN[0], SUN[1], 900), radial(H, W, SUN[0] - W, SUN[1], 900))[..., None]
    col = mix(col, hex_rgb(rim), sun * 0.35)
    c.over(painterly(col, seed, 0.04, 24), m * opacity)


def paint_sky():
    c = Canvas(W, H)
    t = vgrad(H, W, 0, 900)[..., None]
    top, mid, low = hex_rgb("#3d86d6"), hex_rgb("#8cc6ef"), hex_rgb("#fbe7c2")
    sky = mix(top, mid, np.clip(t * 1.6, 0, 1))
    sky = mix(sky, low, np.clip(t * 1.6 - 0.6, 0, 1) ** 1.3)
    glow = np.maximum(radial(H, W, SUN[0], SUN[1], 700), radial(H, W, SUN[0] - W, SUN[1], 700))[..., None] ** 1.6
    sky = mix(sky, hex_rgb("#fff4d2"), glow * 0.85)
    c.px[..., :3] = painterly(sky, 1, 0.03, 160, wrap_x=W)
    c.px[..., 3] = 1
    # sun disc, soft
    disc = np.clip((90 - np.hypot(*np.meshgrid(np.arange(W) - SUN[0], np.arange(H) - SUN[1]))) / 6, 0, 1)
    c.over(hex_rgb("#fffbe8"), disc)
    for i, (x, y, s) in enumerate([(260, 170, 150), (820, 110, 110), (1150, 260, 90), (1750, 330, 120), (520, 360, 70)]):
        cloud(c, x, y, s, 40 + i)
    # far mountains with a smoking volcano, heavy atmospheric haze
    far = ridge_1d(W, 560, 70, 5)
    vx = 1180
    xs = np.arange(W, dtype=np.float32)
    cone = 380 + np.abs(xs - vx) * 0.75
    far = np.minimum(far, np.where(np.abs(xs - vx) < 46, 398 + 0 * xs, cone))
    m = ridge_mask(W, H, far)
    rock = mix(hex_rgb("#8a86b8"), hex_rgb("#b5b7d6"), vgrad(H, W, 430, 760)[..., None])
    lightside = (np.clip((xs - vx) / 260 + 0.5, 0, 1)[None, :, None] - 0.5) * 0.16  # sun from the right
    rock = rock * (1 + fbm(H, W, 60, 9, 4, wrap_x=W)[..., None] * 0.12 - 0.06) + lightside
    rock = mix(rock, HAZE, 0.35)
    c.over(rock, m)
    # lava glow and smoke
    c.over(hex_rgb("#ffb27a"), radial(H, W, vx, 400, 70) ** 2 * 0.7)
    rng = np.random.default_rng(77)

    def smoke(d, dx):
        for k in range(9):
            r = 24 + k * 9
            d.ellipse([vx - r + k * 12 + dx, 370 - k * 34 - r, vx + r + k * 12 + dx, 370 - k * 34 + r], fill=210 - k * 18)
    c.over(hex_rgb("#e9e4ee"), mask(W, H, smoke, blur=10) * 0.85)
    # second range, closer, bluish green
    near = ridge_1d(W, 640, 50, 11)
    m = ridge_mask(W, H, near)
    col = mix(hex_rgb("#6fa7a0"), hex_rgb("#9fc8bd"), vgrad(H, W, 700, 1000)[..., None])
    col = painterly(col, 12, 0.07, 50, wrap_x=W)
    c.over(mix(col, HAZE, 0.3), m)
    return c


def canopy(c: Canvas, prof, seed, base, light, dark, haze_t, blob=46, wrap=True):
    """A jungle tree line: individual leafy crowns along prof (back to front), each lit from the
    sun, with a dark understory below and atmospheric haze."""
    rng = np.random.default_rng(seed)
    under = ridge_mask(W, H, prof + blob * 0.5)
    ucol = mix(dark * 0.8, dark, vgrad(H, W, prof.min(), H)[..., None])
    ucol = painterly(ucol, seed + 9, 0.08, 40, wrap_x=W)
    c.over(mix(ucol, HAZE, haze_t), under)
    crowns = []
    x = 0.0
    while x < W:
        r = blob * rng.uniform(0.7, 1.25)
        if rng.random() < 0.12:
            r *= 1.6
        crowns.append((x, prof[int(x) % W] + rng.normal(0, blob * 0.18) - r * 0.2, r))
        x += r * rng.uniform(0.75, 1.15)
    # second row slightly lower, to fill
    for k in range(len(crowns)):
        xx = crowns[k][0] + blob * 0.5
        crowns.append((xx, prof[int(xx) % W] + blob * 0.7, blob * rng.uniform(0.8, 1.2)))
    for i, (x, y, r) in enumerate(crowns):
        m, t = blob_crown(r, seed * 1000 + i)
        tone = rng.uniform(-0.06, 0.06)
        col = mix(dark, base, np.clip(t * 2, 0, 1)[..., None])
        col = mix(col, light, np.clip(t * 2 - 1, 0, 1)[..., None]) * (1 + tone)
        col = mix(col, HAZE, haze_t)
        ph, pw = m.shape
        over_patch(c, int(x - pw / 2), int(y - ph / 2), col, m)


def paint_hills():
    c = Canvas(W, H)
    canopy(c, ridge_1d(W, 700, 50, 21), 22, hex_rgb("#5c9f6a"), hex_rgb("#a6d48a"), hex_rgb("#2f6a58"), 0.42, 40)
    canopy(c, ridge_1d(W, 830, 40, 31), 32, hex_rgb("#4e9a52"), hex_rgb("#a9dc7a"), hex_rgb("#245a40"), 0.25, 52)
    # soft sun shafts across the mid distance
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    shafts = np.zeros((H, W), np.float32)
    for k, x0 in enumerate((300, 760, 1300, 1660)):
        d = (x - x0) + (y - 0) * 0.55
        shafts += np.exp(-(d / (38 + 14 * k)) ** 2)
    shafts *= vgrad(H, W, 300, 900) * (1 - vgrad(H, W, 700, 1080))
    c.over(hex_rgb("#fff3c4"), shafts * 0.13 * (c.px[..., 3] > 0))
    return c


def trunk(c: Canvas, x0, y0, x1, y1, bend, width, seed):
    """Palm trunk: segmented, cylinder-shaded (light from the right)."""
    n = 60
    pts = []
    for i in range(n + 1):
        t = i / n
        x = mix(x0, x1, t) + bend * math.sin(t * math.pi)
        y = mix(y0, y1, t)
        pts.append((x, y, width * (1 - 0.35 * t)))
    rng = np.random.default_rng(seed)
    acc = np.zeros((H, W), np.float32)
    shade_ = np.zeros((H, W), np.float32)

    def draw_body(d, dx):
        for x, y, w in pts:
            d.ellipse([x - w + dx, y - w * 0.6, x + w + dx, y + w * 0.6], fill=255)
    acc = mask(W, H, draw_body, blur=0.8, wrap=True)
    # cylinder shading from horizontal offset to the centre line
    centre = np.full(H, -1e4, np.float32)
    halfw = np.ones(H, np.float32)
    for x, y, w in pts:
        yi = int(y)
        if 0 <= yi < H:
            centre[max(0, yi - 4):yi + 4] = x
            halfw[max(0, yi - 4):yi + 4] = w
    xs = np.arange(W, dtype=np.float32)[None, :]
    u = np.clip((xs - centre[:, None]) / halfw[:, None], -1, 1)
    shade_ = 0.5 + 0.45 * u
    yy_ = np.arange(H, dtype=np.float32)
    rings = (np.sin(yy_ / 12.0 + np.sin(yy_ / 37.0) * 1.5) * 0.5 + 0.5)[:, None] ** 1.5
    base = hex_rgb("#9a7046")
    col = mix(hex_rgb("#4d3424"), base, np.clip(shade_ * 2, 0, 1)[..., None])
    col = mix(col, hex_rgb("#e2b77c"), np.clip(shade_ * 2 - 1, 0, 1)[..., None])
    col = col * (0.9 + 0.1 * rings[..., None]) * (1 + (fbm(H, W, 6, seed + 4, 2, wrap_x=W)[..., None] - 0.5) * 0.25)
    col = painterly(col, seed, 0.08, 20, wrap_x=W)
    c.over(col, acc)
    return pts[-1]


def frond(c: Canvas, cx, cy, ang, length, droop, seed, base, light, dark, ss=2):
    """Palm/fern frond: a curved spine with tapered leaflets swept toward the tip, painted on a
    supersampled local patch (lit from above, darker underside)."""
    rng = np.random.default_rng(seed)
    pts = []
    for i in range(41):
        t = i / 40
        a = ang + droop * t * t
        pts.append((math.cos(a) * length * t, math.sin(a) * length * t + abs(droop) * 50 * t * t))
    pad = 60
    xs_ = [p[0] for p in pts]
    ys_ = [p[1] for p in pts]
    ox, oy = min(xs_) - pad, min(ys_) - pad
    pw, ph = int(max(xs_) - ox + pad), int(max(ys_) - oy + pad)
    img_m = Image.new("L", (pw * ss, ph * ss), 0)
    img_t = Image.new("L", (pw * ss, ph * ss), 0)
    dm, dt = ImageDraw.Draw(img_m), ImageDraw.Draw(img_t)
    for i in range(2, 40):
        t = i / 40
        x, y = pts[i]
        nx, ny = pts[i + 1][0] - x, pts[i + 1][1] - y
        nl = math.hypot(nx, ny) or 1
        tx, ty = nx / nl, ny / nl
        ln = 70 * math.sin(math.pi * min(t * 1.1, 1)) * (1 - 0.35 * t) * rng.uniform(0.85, 1.1) + 6
        for side in (-1, 1):
            sw = 0.95 + rng.normal(0, 0.08)
            ex = x + (tx * 0.55 - ty * side * sw) * ln
            ey = y + (ty * 0.55 + tx * side * sw) * ln + ln * 0.25
            mx, my = (x + ex) / 2 + tx * ln * 0.12, (y + ey) / 2 + ty * ln * 0.12 + 4
            w0 = max(2.0, 7 * (1 - t * 0.5))
            poly = [(x - tx * w0, y - ty * w0), (mx - ty * w0 * 0.6, my + tx * w0 * 0.6), (ex, ey), (mx + ty * w0 * 0.6, my - tx * w0 * 0.6), (x + tx * w0, y + ty * w0)]
            poly = [((px - ox) * ss, (py - oy) * ss) for px, py in poly]
            dm.polygon(poly, fill=255)
            # upper leaflets catch light, lower ones are in shade; tip lighter
            lum = int(np.clip(150 + (60 if side * (tx if abs(tx) > 0.3 else 1) < 0 else -40) + t * 40 + rng.normal(0, 18), 0, 255))
            dt.polygon(poly, fill=lum)
    dm.line([((px - ox) * ss, (py - oy) * ss) for px, py in pts], fill=255, width=int(5 * ss))
    dt.line([((px - ox) * ss, (py - oy) * ss) for px, py in pts], fill=90, width=int(3 * ss))
    m = np.asarray(img_m.resize((pw, ph), Image.LANCZOS), np.float32) / 255
    t = np.asarray(img_t.filter(ImageFilter.GaussianBlur(ss * 0.8)).resize((pw, ph), Image.LANCZOS), np.float32) / 255
    t = np.clip(t / np.maximum(m, 0.05), 0, 1)
    col = mix(dark, base, np.clip(t * 2, 0, 1)[..., None])
    col = mix(col, light, np.clip(t * 2 - 1, 0, 1)[..., None])
    col = painterly(col, seed, 0.05, 20)
    over_patch(c, int(cx + ox), int(cy + oy), col, m)


def fern_bush(c: Canvas, x, y, size, seed, base, light, dark):
    rng = np.random.default_rng(seed)
    for k in range(7):
        a = -math.pi / 2 + rng.uniform(-1.3, 1.3)
        frond(c, x + rng.normal(0, size * 0.1), y, a, size * rng.uniform(0.7, 1.0), 0.9 if math.cos(a) > 0 else -0.9, seed + k, base, light, dark)


def paint_palms():
    c = Canvas(W, H)
    rng = np.random.default_rng(3)
    base, light, dark = hex_rgb("#3f9a3c"), hex_rgb("#a7e070"), hex_rgb("#1d5631")
    for i, (x, h, lean) in enumerate([(230, 560, -60), (700, 600, -70), (1560, 520, -40)]):
        top = trunk(c, x, 1030, x + lean, 1030 - h, lean * 0.6, 26, 50 + i)
        for k in range(9):
            a = -math.pi / 2 + (k - 4) * 0.42 + rng.normal(0, 0.08)
            droop = 1.0 if math.cos(a) >= 0 else -1.0
            frond(c, top[0], top[1], a, rng.uniform(210, 270), droop * 0.9, 100 * i + k, base, light, dark)
        # coconuts
        for j in range(3):
            cx, cy = top[0] - 14 + j * 14, top[1] + 16
            c.over(hex_rgb("#6b4128"), radial(H, W, cx, cy, 13) > 0)
            c.over(hex_rgb("#b07a4c"), radial(H, W, cx + 4, cy - 4, 6) * 0.9)
    canopy(c, np.full(W, 1000.0, np.float32), 61, hex_rgb("#3a8f3e"), hex_rgb("#a6dc6c"), hex_rgb("#123d24"), 0.0, 60)
    for i, x in enumerate((90, 600, 1260, 1800)):
        fern_bush(c, x, 960, 170, 300 + i * 10, hex_rgb("#4aa24a"), hex_rgb("#b4e67e"), hex_rgb("#1f5a34"))
    # slight haze so the play layer pops
    a = c.px[..., 3]
    c.px[..., :3] = mix(c.px[..., :3] * 0.92, HAZE, 0.2)
    return c


def main():
    os.makedirs(OUT, exist_ok=True)
    which = sys.argv[1:] or ["sky", "hills", "palms"]
    if "sky" in which:
        paint_sky().save(f"{OUT}/bg_1_sky.png")
    if "hills" in which:
        paint_hills().save(f"{OUT}/bg_2_hills.png")
    if "palms" in which:
        paint_palms().save(f"{OUT}/bg_3_palms.png")


if __name__ == "__main__":
    main()
