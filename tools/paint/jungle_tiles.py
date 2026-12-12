"""Painted jungle tile atlas (256x192, 64px tiles, same layout as the old SVG atlas).

Row 0: grass_left, grass_mid, grass_right, stone
Row 1: dirt_left, dirt_mid, dirt_right, bridge
Row 2: platform_left, platform_mid, platform_right
Painted at 4x and downsampled. Soil is periodic so tiles join seamlessly. CC0, made for Tiny Fury.
Run from repo root: python3 tools/paint/jungle_tiles.py
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from paintlib import Canvas, blur, fbm, hex_rgb, mix, to_image  # noqa: E402

S = 4
T = 64 * S
OUT = "assets/sprites/tiles/jungle/painted/jungle_atlas.png"
INK = hex_rgb("#5b3a24")


def draw_mask(fn, size=(T, T), wrap=(0,), wrap_y=(0,), blur_r=0.0):
    img = Image.new("L", size, 0)
    d = ImageDraw.Draw(img)
    for ox in wrap:
        for oy in wrap_y:
            fn(d, ox, oy)
    if blur_r:
        img = img.filter(ImageFilter.GaussianBlur(blur_r))
    return np.asarray(img, np.float32) / 255


def soil(seed=1) -> Canvas:
    """Seamless (both axes) painted soil with pebbles and roots."""
    c = Canvas(T, T)
    n = fbm(T, T, 32, seed, 3, T, T)
    fine = fbm(T, T, 6, seed + 1, 2, T, T)
    col = mix(hex_rgb("#8f6139"), hex_rgb("#b88751"), n[..., None])
    col = col * (0.9 + 0.2 * fine[..., None])
    c.px[..., :3] = col
    c.px[..., 3] = 1
    rng = np.random.default_rng(seed)
    wraps = (-T, 0, T)
    # roots
    for k in range(0):
        y0 = rng.uniform(0, T)
        amp, ph = rng.uniform(10, 24), rng.uniform(0, 6.28)
        pts = [(x, y0 + amp * math.sin(x / T * 2 * math.pi * 2 + ph)) for x in range(0, T + 1, 8)]
        m = draw_mask(lambda d, ox, oy: d.line([(x + ox, y + oy) for x, y in pts], fill=255, width=7), wrap=(0,), wrap_y=wraps, blur_r=1.5)
        c.over(hex_rgb("#5a3620"), m * 0.75)
        m2 = draw_mask(lambda d, ox, oy: d.line([(x + ox, y + oy - 2) for x, y in pts], fill=255, width=2), wrap=(0,), wrap_y=wraps, blur_r=1)
        c.over(hex_rgb("#a7744a"), m2 * 0.6)
    # pebbles, lit from the top-left, with contact shadow
    for k in range(0):
        x, y = rng.uniform(0, T), rng.uniform(30, T - 30)
        rx, ry = rng.uniform(10, 22), rng.uniform(8, 15)
        tint = rng.uniform(-0.08, 0.08)
        sh = draw_mask(lambda d, ox, oy: d.ellipse([x - rx + ox + 3, y - ry + oy + 7, x + rx + ox + 3, y + ry + oy + 7], fill=255), wrap=wraps, wrap_y=wraps, blur_r=4)
        c.over(hex_rgb("#4a2a18"), sh * 0.55)
        m = draw_mask(lambda d, ox, oy: d.ellipse([x - rx + ox, y - ry + oy, x + rx + ox, y + ry + oy], fill=255), wrap=wraps, wrap_y=wraps, blur_r=1)
        hl = draw_mask(lambda d, ox, oy: d.ellipse([x - rx * 0.7 + ox - 5, y - ry * 0.8 + oy - 4, x + rx * 0.2 + ox, y + oy], fill=255), wrap=wraps, wrap_y=wraps, blur_r=5)
        stone = mix(hex_rgb("#8c7a68"), hex_rgb("#d8c3a4"), hl[..., None]) * (1 + tint)
        c.over(stone, m)
    return c


def grass_band(width_mask_fn=None, seed=3) -> tuple[np.ndarray, np.ndarray]:
    """Grass/moss cap: returns (rgb, alpha) for a T x T tile, periodic in x."""
    rng = np.random.default_rng(seed)
    xs = np.arange(T, dtype=np.float32)
    # hanging fringe (periodic): bottom edge between y=20..27 (tile units)
    fringe = 22 * S + 3 * S * np.sin(xs / T * 2 * np.pi * 4 + 0.7) + 2 * S * np.sin(xs / T * 2 * np.pi * 9 + 2.1)
    top = 6 * S + 0 * xs
    y = np.arange(T, dtype=np.float32)[:, None]
    m = np.clip(fringe[None, :] - y, 0, 1) * np.clip(y - top[None, :] + 1, 0, 1)
    t = np.clip((y - top) / (fringe - top)[None, :], 0, 1)
    col = mix(hex_rgb("#a8e25f"), hex_rgb("#58ad3c"), np.clip(t * 1.6, 0, 1)[..., None])
    col = mix(col, hex_rgb("#2f7330"), np.clip(t * 2 - 1, 0, 1)[..., None] ** 1.5)
    col = col * (0.9 + 0.2 * fbm(T, T, 16, seed, 3, T, T)[..., None])
    a = m.copy()
    # blades: little strokes sticking up from the top and down into the fringe
    blades = Image.new("L", (T, T), 0)
    bt = Image.new("L", (T, T), 0)
    db, dt = ImageDraw.Draw(blades), ImageDraw.Draw(bt)
    for k in range(40):
        bx = rng.uniform(0, T)
        h = rng.uniform(10, 26)
        lean = rng.uniform(-8, 8)
        base_y = 6 * S + rng.uniform(4, 14)
        lum = int(rng.uniform(150, 255))
        for ox in (-T, 0, T):
            poly = [(bx - 4 + ox, base_y), (bx + lean + ox, base_y - h), (bx + 4 + ox, base_y)]
            db.polygon(poly, fill=255)
            dt.polygon(poly, fill=lum)
    bm = np.asarray(blades, np.float32) / 255
    bl = np.asarray(bt, np.float32) / 255
    bcol = mix(hex_rgb("#4f9e36"), hex_rgb("#c6f07a"), bl[..., None])
    blade_a = bm * (np.arange(T)[:, None] < 6 * S + 2)
    col = mix(col, bcol, bm[..., None])
    # soft highlight along the top
    hl = np.exp(-((y - (8.5 * S)) / (2.2 * S)) ** 2) * m
    col = mix(col, hex_rgb("#e2fa9c"), hl[..., None] * 0.45)
    return col, a, fringe, bcol, blade_a


def stroke_outline(alpha: np.ndarray, width: float, joined: str = "") -> np.ndarray:
    """Ink ring just inside the alpha edge. joined: sides (t/b/l/r) that continue into a
    neighbour tile, so no outline is drawn there."""
    pad = int(width * 3)
    big = np.pad(alpha, pad, mode="constant")
    e = np.pad(alpha, pad, mode="edge")
    if "t" in joined:
        big[:pad] = e[:pad]
    if "b" in joined:
        big[-pad:] = e[-pad:]
    if "l" in joined:
        big[:, :pad] = e[:, :pad]
    if "r" in joined:
        big[:, -pad:] = e[:, -pad:]
    inner = blur(big, width * 0.6)
    edge = np.clip((1 - inner) * 2.2, 0, 1) * big
    return np.clip(edge * 1.6, 0, 1)[pad:-pad, pad:-pad]


def side_cut(alpha: np.ndarray, side: str, top_y: float, inset=4 * S, radius=12 * S) -> np.ndarray:
    """Round the outer side of left/right tiles."""
    img = Image.new("L", (T, T), 0)
    d = ImageDraw.Draw(img)
    if side == "left":
        d.rounded_rectangle([inset, top_y, T + radius * 2, T + radius * 2], radius=radius, fill=255)
    else:
        d.rounded_rectangle([-radius * 2, top_y, T - inset, T + radius * 2], radius=radius, fill=255)
    m = np.asarray(img.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255
    return alpha * m


def ground_tile(kind: str, side: str | None) -> np.ndarray:
    c = soil()
    alpha = np.ones((T, T), np.float32)
    if kind == "grass":
        gcol, ga, fringe, blade_rgb, blade_a = grass_band()
        body_alpha = np.clip(np.arange(T, dtype=np.float32)[:, None] - 6 * S + 1, 0, 1) * np.ones((1, T), np.float32)
        y = np.arange(T, dtype=np.float32)[:, None]
        # soil starts under the grass top; shadow cast by the fringe
        alpha = np.clip(y - 9 * S, 0, 1) * 1.0
        alpha = np.maximum(alpha, ga)
        shadow = blur(np.roll(ga, 5 * S, axis=0) * (y > 10 * S), 3 * S) * (1 - ga)
        c.px[..., :3] *= (1 - shadow * 0.45)[..., None]
        c.over(gcol, ga)
        c.px[..., 3] = 1
    # ambient occlusion: soil gets a little darker deeper down (cancels out at tile seams softly)
    if side:
        alpha = side_cut(alpha, side, 6 * S if kind == "grass" else -T)
        xs = np.arange(T, dtype=np.float32)[None, :]
        d = (xs - 4 * S) if side == "left" else ((T - 4 * S) - xs)
        edge_dark = np.exp(-np.clip(d, 0, None) / (6 * S))
        c.px[..., :3] *= (1 - 0.3 * edge_dark)[..., None]
    joined = "b" + ("" if side == "left" else "l") + ("" if side == "right" else "r") + ("t" if kind == "dirt" else "")
    body = alpha if kind == "dirt" else np.minimum(alpha, body_alpha)
    ink = stroke_outline(body, 2.0 * S, joined)
    out = c.px.copy()
    out[..., :3] = mix(out[..., :3], INK, ink[..., None])
    if kind == "grass":
        out[..., :3] = mix(out[..., :3], blade_rgb, blade_a[..., None])
        alpha = np.maximum(alpha, blade_a * (side_cut(np.ones_like(alpha), side, 0) if side else 1))
    out[..., 3] = alpha
    return out


def stone_tile() -> np.ndarray:
    c = Canvas(T, T)
    m = np.asarray(Image.new("L", (T, T), 0), np.float32)
    img = Image.new("L", (T, T), 0)
    ImageDraw.Draw(img).rounded_rectangle([3 * S, 2 * S, T - 3 * S, T - 2 * S], radius=9 * S, fill=255)
    m = np.asarray(img.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255
    inner = blur(m, 7 * S)
    yy, xx = np.mgrid[0:T, 0:T].astype(np.float32)
    light = np.clip(1 - (xx + yy) / (2 * T) * 1.2 + 0.2, 0, 1)
    bevel = np.clip((1 - inner) * 2, 0, 1)
    t = np.clip(0.5 + (light - 0.5) * 0.6 + bevel * (light - 0.55) * 1.2, 0, 1)
    col = mix(hex_rgb("#5d6478"), hex_rgb("#97a0b2"), np.clip(t * 2, 0, 1)[..., None])
    col = mix(col, hex_rgb("#dfe4ea"), np.clip(t * 2 - 1, 0, 1)[..., None])
    col *= (0.9 + 0.2 * fbm(T, T, 20, 77, 4))[..., None]
    c.px[..., :3] = col
    c.px[..., 3] = m
    cr = Image.new("L", (T, T), 0)
    ImageDraw.Draw(cr).line([(70, 60), (110, 110), (100, 150), (140, 190)], fill=255, width=6)
    c.over(hex_rgb("#3b4150"), np.asarray(cr.filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255 * 0.8)
    # moss cap
    rng = np.random.default_rng(5)
    mm = Image.new("L", (T, T), 0)
    d = ImageDraw.Draw(mm)
    for k in range(14):
        x = rng.uniform(10 * S, T - 10 * S)
        r = rng.uniform(5, 9) * S
        d.ellipse([x - r, 2 * S - r * 0.4, x + r, 2 * S + r * 0.9], fill=255)
    moss = np.asarray(mm.filter(ImageFilter.GaussianBlur(2)), np.float32) / 255 * m
    mcol = mix(hex_rgb("#4f9a36"), hex_rgb("#b6e86a"), np.clip(1 - yy / (12 * S), 0, 1)[..., None])
    c.over(mcol, moss)
    out = c.px.copy()
    out[..., :3] = mix(out[..., :3], INK, stroke_outline(m, 2.0 * S)[..., None])
    return out


def log_tile(side: str | None) -> np.ndarray:
    """Mossy floating log (one-way platform, surface at y=6, 18px thick)."""
    c = Canvas(T, T)
    y0, y1 = 5 * S, 24 * S
    x0 = 4 * S if side == "left" else -10 * S
    x1 = T - 4 * S if side == "right" else T + 10 * S
    img = Image.new("L", (T, T), 0)
    ImageDraw.Draw(img).rounded_rectangle([x0, y0, x1, y1], radius=9 * S, fill=255)
    m = np.asarray(img.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255
    yy, xx = np.mgrid[0:T, 0:T].astype(np.float32)
    v = np.clip((yy - y0) / (y1 - y0), 0, 1)
    cyl = np.clip(1 - np.abs(v - 0.3) * 1.6, 0, 1)
    grain = np.sin(yy / 5.0 + np.sin(xx / T * 2 * np.pi * 2) * 1.2) * 0.5 + 0.5
    col = mix(hex_rgb("#4a2c19"), hex_rgb("#9b6a3e"), cyl[..., None])
    col = mix(col, hex_rgb("#d9a46a"), (cyl ** 4)[..., None] * 0.7)
    col *= (0.85 + 0.15 * grain)[..., None] * (0.92 + 0.16 * fbm(T, T, 16, 9, 3, T, T))[..., None]
    c.px[..., :3] = col
    c.px[..., 3] = m
    if side:
        ex = x0 + 6 * S if side == "left" else x1 - 6 * S
        cap = Image.new("L", (T, T), 0)
        ImageDraw.Draw(cap).ellipse([ex - 6 * S, y0 + S, ex + 6 * S, y1 - S], fill=255)
        capm = np.asarray(cap.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255
        r = np.hypot((xx - ex) / (6 * S), (yy - (y0 + y1) / 2) / ((y1 - y0) / 2))
        rings = np.sin(r * 14) * 0.5 + 0.5
        c.over(mix(hex_rgb("#c08850"), hex_rgb("#f0cf98"), rings[..., None] * 0.6), capm)
    # moss on top
    rng = np.random.default_rng(11 + (side == "left") + 2 * (side == "right"))
    mm = Image.new("L", (T, T), 0)
    d = ImageDraw.Draw(mm)
    for ox in (-T, 0, T):
        for k in range(9):
            x = rng.uniform(0, T)
            r = rng.uniform(5, 9) * S
            d.ellipse([x - r + ox, y0 - r * 0.45, x + r + ox, y0 + r * 0.6], fill=255)
    grown = np.maximum(m, np.roll(m, -3 * S, axis=0))
    moss = np.asarray(mm.filter(ImageFilter.GaussianBlur(2)), np.float32) / 255 * grown
    c.over(mix(hex_rgb("#4f9a36"), hex_rgb("#b6e86a"), np.clip(1 - (yy - y0 + 4 * S) / (8 * S), 0, 1)[..., None]), moss)
    a = np.maximum(c.px[..., 3], 0)
    out = c.px.copy()
    joined = ("" if side == "left" else "l") + ("" if side == "right" else "r")
    out[..., :3] = mix(out[..., :3], INK, stroke_outline(a, 2 * S, joined)[..., None])
    return out


def log_outline_alpha(a, side):
    return a


def bridge_tile() -> np.ndarray:
    c = Canvas(T, T)
    y0, y1 = 6 * S, 21 * S
    img = Image.new("L", (T, T), 0)
    ImageDraw.Draw(img).rounded_rectangle([2 * S, y0, T - 2 * S, y1], radius=3 * S, fill=255)
    m = np.asarray(img.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255
    yy, xx = np.mgrid[0:T, 0:T].astype(np.float32)
    v = np.clip((yy - y0) / (y1 - y0), 0, 1)
    grain = np.sin(yy / 3.5 + np.sin(xx / 40.0) * 2) * 0.5 + 0.5
    col = mix(hex_rgb("#b98551"), hex_rgb("#6e4425"), v[..., None]) * (0.85 + 0.15 * grain)[..., None]
    col = mix(col, hex_rgb("#f2c88a"), np.exp(-((yy - y0 - 2 * S) / (1.5 * S)) ** 2)[..., None] * 0.5)
    c.px[..., :3] = col
    c.px[..., 3] = m
    for nx in (10 * S, T - 10 * S):
        c.over(hex_rgb("#3c3c44"), np.clip(1 - np.hypot(xx - nx, yy - (y0 + 4 * S)) / (2 * S), 0, 1) * 2)
    rope = Image.new("L", (T, T), 0)
    ImageDraw.Draw(rope).line([(0, y1 + 3 * S), (T, y1 + 3 * S)], fill=255, width=3 * S)
    rm = np.asarray(rope.filter(ImageFilter.GaussianBlur(2)), np.float32) / 255
    c.over(hex_rgb("#c9a66b"), rm)
    out = c.px.copy()
    out[..., :3] = mix(out[..., :3], INK, stroke_outline(m, 2 * S)[..., None])
    return out


def ground_outline_mask(tile_alpha, kind, side):
    return tile_alpha


def main():
    atlas = Image.new("RGBA", (256, 192), (0, 0, 0, 0))
    tiles = {
        (0, 0): ground_tile("grass", "left"), (1, 0): ground_tile("grass", None), (2, 0): ground_tile("grass", "right"),
        (3, 0): stone_tile(),
        (0, 1): ground_tile("dirt", "left"), (1, 1): ground_tile("dirt", None), (2, 1): ground_tile("dirt", "right"),
        (3, 1): bridge_tile(),
        (0, 2): log_tile("left"), (1, 2): log_tile(None), (2, 2): log_tile("right"),
    }
    for (cx, cy), px in tiles.items():
        # downsample each tile on its own (with wrap padding) so neighbours never bleed in
        pad = np.pad(px, ((T // 8, T // 8), (T // 8, T // 8), (0, 0)), mode="wrap")
        small = to_image(pad).resize((pad.shape[1] // S, pad.shape[0] // S), Image.LANCZOS)
        atlas.paste(small.crop((16 // 2 * 2 // 2 * 2, 8, 8 + 64, 8 + 64)) if False else small.crop((8, 8, 72, 72)), (cx * 64, cy * 64))
    img = atlas
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT, optimize=True)


if __name__ == "__main__":
    main()
