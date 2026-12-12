"""Painted star, lightning bolt and spiky bush sprites (watercolor look, thin tinted ink).
CC0, made for Tiny Fury. Run from repo root: python3 tools/paint/pickups_hazards.py
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from paintlib import Canvas, blob_crown, blur, fbm, hex_rgb, mix, over_patch, painterly, to_image  # noqa: E402

OUT_PICKUPS = "assets/sprites/pickups/painted"
OUT_HAZARDS = "assets/sprites/tiles/jungle/painted"


def ink_edge(alpha, width):
    inner = blur(alpha, width * 0.6)
    return np.clip(np.clip((1 - inner) * 2.2, 0, 1) * alpha * 1.6, 0, 1)


def poly_mask(W, H, pts, soft):
    img = Image.new("L", (W, H), 0)
    ImageDraw.Draw(img).polygon(pts, fill=255)
    m = np.asarray(img.filter(ImageFilter.GaussianBlur(soft)), np.float32) / 255
    return np.clip((m - 0.5) * 10 + 0.5, 0, 1)


def lit(m, W, H, ss, seed, lx=0.35, ly=0.3):
    """0..1 lighting: light from the top-left, darker towards the edges, pigment noise."""
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    inner = blur(m, 6 * ss)
    d = np.hypot(xx / W - lx, yy / H - ly)
    return np.clip(1.05 - d * 1.2 + (inner - 0.6) * 0.5 + (fbm(H, W, 8 * ss, seed, 3) - 0.5) * 0.25, 0, 1)


def finish(c, m, ss, ink, w, h, path, edge=2.0):
    c.px[..., 3] = m
    c.px[..., :3] = mix(c.px[..., :3], ink, ink_edge(m, edge * ss)[..., None] * 0.8)
    to_image(c.px).resize((w, h), Image.LANCZOS).save(path, optimize=True)


def star(w=64, h=64, ss=4, seed=11):
    W, H = w * ss, h * ss
    cx, cy, ro, ri = W / 2, H / 2 + 1.5 * ss, 29 * ss, 14 * ss
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = ro if i % 2 == 0 else ri
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    m = poly_mask(W, H, pts, 2.5 * ss)
    c = Canvas(W, H)
    t = lit(m, W, H, ss, seed)
    col = mix(hex_rgb("#e48a12"), hex_rgb("#ffd23a"), np.clip(t * 2, 0, 1)[..., None])
    col = mix(col, hex_rgb("#fff6c2"), np.clip(t * 2 - 1, 0, 1)[..., None])
    c.px[..., :3] = painterly(col, seed, 0.05, 10 * ss)
    finish(c, m, ss, hex_rgb("#9a4a08"), w, h, f"{OUT_PICKUPS}/star.png")


def bolt(w=48, h=80, ss=4, seed=12):
    W, H = w * ss, h * ss
    shape = [(6, -34), (-16, 4), (-2, 4), (-8, 34), (16, -6), (2, -6), (10, -34)]
    pts = [((x + 24) * ss, (y + 40) * ss) for x, y in shape]
    m = poly_mask(W, H, pts, 1.5 * ss)
    c = Canvas(W, H)
    t = lit(m, W, H, ss, seed, 0.4, 0.2)
    col = mix(hex_rgb("#ff8a2a"), hex_rgb("#ffe14d"), np.clip(t * 2, 0, 1)[..., None])
    col = mix(col, hex_rgb("#fffbe0"), np.clip(t * 2 - 1, 0, 1)[..., None])
    c.px[..., :3] = painterly(col, seed, 0.05, 10 * ss)
    finish(c, m, ss, hex_rgb("#a8320e"), w, h, f"{OUT_PICKUPS}/bolt.png", 1.6)


def spiky_bush(w=96, h=72, ss=4, seed=21):
    """Grumpy bush with big pink-red thorns sticking out: clearly "ouch!"."""
    W, H = w * ss, h * ss
    c = Canvas(W, H)
    # Thorns first (behind the leaves): bright, pointy, all around the top.
    thorn_m = np.zeros((H, W), np.float32)
    rng = np.random.default_rng(seed)
    for i in range(11):
        a = math.pi + (i + 0.5) * math.pi / 11 + rng.uniform(-0.08, 0.08)
        bx, by = W / 2 + math.cos(a) * W * 0.26, H * 0.72 + math.sin(a) * H * 0.42
        tx, ty = W / 2 + math.cos(a) * W * 0.5, H * 0.74 + math.sin(a) * H * 0.72
        nx, ny = -math.sin(a) * 7 * ss, math.cos(a) * 7 * ss
        thorn_m = np.maximum(thorn_m, poly_mask(W, H, [(bx + nx, by + ny), (tx, ty), (bx - nx, by - ny)], 0.8 * ss))
    yy = np.arange(H, dtype=np.float32)[:, None]
    tt = np.clip(1 - (yy / H), 0, 1) * np.ones((H, W), np.float32)
    thorn_col = mix(hex_rgb("#b0204a"), hex_rgb("#ff7aa0"), tt[..., None])
    c.over(thorn_col, thorn_m)
    c.px[..., :3] = mix(c.px[..., :3], hex_rgb("#5a0f24"), ink_edge(thorn_m, 1.6 * ss)[..., None] * 0.8)
    # Leafy body, darker green than the decor bush.
    base, light, dark = hex_rgb("#2f8a3a"), hex_rgb("#9ed86a"), hex_rgb("#123d22")
    body = np.zeros((H, W), np.float32)
    leaves = Canvas(W, H)
    for i, (x, y, r) in enumerate([(0.3, 0.72, 0.3), (0.7, 0.72, 0.3), (0.5, 0.6, 0.38)]):
        mm, t = blob_crown(r * H * 1.1, seed * 10 + i, ss=1, leaf_scale=0.8)
        col = mix(dark, base, np.clip(t * 2, 0, 1)[..., None])
        col = mix(col, light, np.clip(t * 2 - 1, 0, 1)[..., None])
        ph, pw = mm.shape
        over_patch(leaves, int(x * W - pw / 2), int(y * H - ph / 2), col, mm, wrap=False)
    body = leaves.px[..., 3]
    body *= np.clip((H - 2 * ss - yy) / (2 * ss), 0, 1)
    leaves.px[..., :3] = mix(leaves.px[..., :3], hex_rgb("#1b2a12"), ink_edge(body, 2.0 * ss)[..., None] * 0.8)
    c.over(leaves.px[..., :3], body)
    to_image(c.px).resize((w, h), Image.LANCZOS).save(f"{OUT_HAZARDS}/spiky_bush.png", optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT_PICKUPS, exist_ok=True)
    star()
    bolt()
    spiky_bush()
