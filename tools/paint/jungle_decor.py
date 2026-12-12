"""Painted jungle decor sprites (same sizes as the old SVGs). CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/jungle_decor.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from paintlib import Canvas, blob_crown, blur, fbm, hex_rgb, mix, over_patch, to_image  # noqa: E402

OUT = "assets/sprites/tiles/jungle/painted"
INK = hex_rgb("#2a1a10")


def ink_edge(alpha, width):
    inner = blur(alpha, width * 0.6)
    return np.clip(np.clip((1 - inner) * 2.2, 0, 1) * alpha * 1.6, 0, 1)


def bush(w=128, h=64, ss=4, seed=7):
    W, H = w * ss, h * ss
    c = Canvas(W, H)
    rng = np.random.default_rng(seed)
    base, light, dark = hex_rgb("#43a540"), hex_rgb("#c3f07c"), hex_rgb("#174a26")
    for i, (x, y, r) in enumerate([(0.25, 0.66, 0.32), (0.75, 0.66, 0.3), (0.5, 0.52, 0.42), (0.36, 0.75, 0.25), (0.66, 0.76, 0.25)]):
        m, t = blob_crown(r * H * 1.1, seed * 10 + i, ss=1, leaf_scale=0.9)
        col = mix(dark, base, np.clip(t * 2, 0, 1)[..., None])
        col = mix(col, light, np.clip(t * 2 - 1, 0, 1)[..., None])
        ph, pw = m.shape
        over_patch(c, int(x * W - pw / 2), int(y * H - ph / 2), col, m, wrap=False)
    # flat bottom where it sits on the grass, plus a contact shadow
    yy = np.arange(H, dtype=np.float32)[:, None]
    c.px[..., 3] *= np.clip((H - 3 * ss - yy) / (2 * ss), 0, 1)
    a = c.px[..., 3]
    c.px[..., :3] *= (1 - 0.35 * np.clip((yy - H * 0.7) / (H * 0.3), 0, 1))[..., None]
    c.px[..., :3] = mix(c.px[..., :3], INK, ink_edge(a, 2.5 * ss)[..., None] * 0.85)
    to_image(c.px).resize((w, h), Image.LANCZOS).save(f"{OUT}/bush.png", optimize=True)


def rock(w=64, h=64, ss=4, seed=3):
    W, H = w * ss, h * ss
    c = Canvas(W, H)
    img = Image.new("L", (W, H), 0)
    ImageDraw.Draw(img).polygon([(10 * ss, 60 * ss), (14 * ss, 40 * ss), (26 * ss, 28 * ss), (42 * ss, 27 * ss), (54 * ss, 38 * ss), (58 * ss, 60 * ss)], fill=255)
    m = np.asarray(img.filter(ImageFilter.GaussianBlur(4 * ss)), np.float32) / 255
    m = np.clip((m - 0.5) * 12 + 0.5, 0, 1)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    inner = blur(m, 8 * ss)
    light = np.clip(1.1 - (yy - 26 * ss) / (36 * ss) - (W * 0.6 - xx) / W * 0.6, 0, 1)
    t = np.clip(light * 0.7 + (inner - 0.6) * 0.5 + (fbm(H, W, 12 * ss, seed, 4) - 0.5) * 0.4, 0, 1)
    col = mix(hex_rgb("#4d5466"), hex_rgb("#9aa2b4"), np.clip(t * 2, 0, 1)[..., None])
    col = mix(col, hex_rgb("#e6eaf0"), np.clip(t * 2 - 1, 0, 1)[..., None])
    c.px[..., :3] = col
    c.px[..., 3] = m
    # moss on top
    moss = np.clip(1 - (yy - 26 * ss) / (8 * ss), 0, 1) * (fbm(H, W, 5 * ss, seed + 1, 3) > 0.4) * m
    c.over(mix(hex_rgb("#4a9634"), hex_rgb("#b3e46a"), np.clip(1 - (yy - 26 * ss) / (6 * ss), 0, 1)[..., None]), blur(moss, ss))
    c.px[..., :3] = mix(c.px[..., :3], INK, ink_edge(m, 2.5 * ss)[..., None] * 0.85)
    to_image(c.px).resize((w, h), Image.LANCZOS).save(f"{OUT}/rock.png", optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    bush()
    rock()
