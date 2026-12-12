"""Tiny painting toolkit (numpy + Pillow) for Tiny Fury's painted art direction.

Everything is procedural and seeded, so the art is reproducible and CC0 (made for Tiny Fury).
Images are float32 RGBA arrays in [0, 1], shape (h, w, 4), premultiplied=False.
"""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter


# ---------------------------------------------------------------- colour helpers
def hex_rgb(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def mix(a, b, t):
    return a + (b - a) * t


# ---------------------------------------------------------------- noise
def value_noise(h: int, w: int, cell: float, seed: int, wrap_x: int = 0, wrap_y: int = 0) -> np.ndarray:
    """Smooth value noise in [0,1]. wrap_x/wrap_y: period in pixels (0 = none); must be a multiple of cell."""
    rng = np.random.default_rng(seed)
    gw = int(math.ceil(w / cell)) + 2
    gh = int(math.ceil(h / cell)) + 2
    px = int(round(wrap_x / cell)) if wrap_x else 0
    py = int(round(wrap_y / cell)) if wrap_y else 0
    grid = rng.random((max(gh, py + 2), max(gw, px + 2)), dtype=np.float32)
    ys = np.arange(h, dtype=np.float32) / cell
    xs = np.arange(w, dtype=np.float32) / cell
    y0 = np.floor(ys).astype(int)
    x0 = np.floor(xs).astype(int)
    fy = ys - y0
    fx = xs - x0
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    y1 = y0 + 1
    x1 = x0 + 1
    if px:
        x0, x1 = x0 % px, x1 % px
    if py:
        y0, y1 = y0 % py, y1 % py
    a = grid[np.ix_(y0, x0)]
    b = grid[np.ix_(y0, x1)]
    c = grid[np.ix_(y1, x0)]
    d = grid[np.ix_(y1, x1)]
    fx = fx[None, :]
    fy = fy[:, None]
    return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy


def fbm(h: int, w: int, cell: float, seed: int, octaves: int = 4, wrap_x: int = 0, wrap_y: int = 0) -> np.ndarray:
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        c = cell / (2 ** o)
        if c < 1:
            break
        out += amp * value_noise(h, w, c, seed + 101 * o, wrap_x, wrap_y)
        total += amp
        amp *= 0.5
    return out / total


def ridge_1d(w: int, base: float, amp: float, seed: int, freqs=(1, 2, 3, 5, 8)) -> np.ndarray:
    """Periodic (over w) 1D height profile, for horizontally tiling backgrounds."""
    rng = np.random.default_rng(seed)
    x = np.arange(w, dtype=np.float32) / w * 2 * math.pi
    y = np.zeros(w, np.float32)
    for f in freqs:
        y += math.sin(0) + rng.uniform(0.4, 1.0) / f ** 0.8 * np.sin(f * x + rng.uniform(0, 2 * math.pi))
    y /= np.abs(y).max()
    return base + amp * y


# ---------------------------------------------------------------- layers
class Canvas:
    def __init__(self, w: int, h: int, color=None):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.float32)
        if color is not None:
            self.px[..., :3] = color
            self.px[..., 3] = 1

    def over(self, rgb: np.ndarray, alpha: np.ndarray) -> None:
        """Alpha-composite colour (h,w,3 or 3) with coverage alpha (h,w) over the canvas."""
        a = np.clip(alpha, 0, 1)[..., None]
        dst_a = self.px[..., 3:4]
        out_a = a + dst_a * (1 - a)
        rgb = np.broadcast_to(rgb, self.px[..., :3].shape)
        out_rgb = (rgb * a + self.px[..., :3] * dst_a * (1 - a)) / np.maximum(out_a, 1e-6)
        self.px[..., :3] = out_rgb
        self.px[..., 3:4] = out_a

    def save(self, path: str, size=None) -> None:
        img = to_image(self.px)
        if size is not None:
            img = img.resize(size, Image.LANCZOS)
        img.save(path, optimize=True)


def to_image(px: np.ndarray) -> Image.Image:
    return Image.fromarray((np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def mask(w: int, h: int, draw_fn, blur: float = 0.0, wrap: bool = False) -> np.ndarray:
    """Draw a coverage mask with PIL (draw_fn(ImageDraw, dx)); wrap=True also draws at dx=±w."""
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    for dx in ((-w, 0, w) if wrap else (0,)):
        draw_fn(d, dx)
    if blur > 0:
        img = img.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(img, np.float32) / 255.0


def blur(a: np.ndarray, r: float) -> np.ndarray:
    img = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "L")
    return np.asarray(img.filter(ImageFilter.GaussianBlur(r)), np.float32) / 255.0


def vgrad(h: int, w: int, y0: float, y1: float) -> np.ndarray:
    y = np.arange(h, dtype=np.float32)[:, None]
    return np.broadcast_to(np.clip((y - y0) / max(y1 - y0, 1e-6), 0, 1), (h, w)).copy()


def radial(h: int, w: int, cx: float, cy: float, r: float) -> np.ndarray:
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    return np.clip(1 - np.hypot(x - cx, y - cy) / r, 0, 1)


def shade(base: np.ndarray, light: np.ndarray, dark: np.ndarray, t: np.ndarray) -> np.ndarray:
    """Per-pixel colour from shadow (t=0) through base (0.5) to light (t=1)."""
    t = t[..., None]
    lo = mix(dark, base, np.clip(t * 2, 0, 1))
    return mix(lo, light, np.clip(t * 2 - 1, 0, 1))


def painterly(rgb: np.ndarray, seed: int, strength: float = 0.08, cell: float = 40, wrap_x: int = 0, wrap_y: int = 0) -> np.ndarray:
    """Uneven pigment: modulate colour by low+high frequency noise (brush texture)."""
    h, w = rgb.shape[:2]
    n = fbm(h, w, cell, seed, 5, wrap_x, wrap_y) - 0.5
    streak = fbm(h, w, cell / 6, seed + 7, 2, wrap_x, wrap_y) - 0.5
    return rgb * (1 + (n * 2 * strength + streak * strength * 0.8))[..., None]


def over_patch(c: Canvas, x0: int, y0: int, rgb: np.ndarray, alpha: np.ndarray, wrap: bool = True) -> None:
    """Composite a small patch (rgb h,w,3 / alpha h,w) at (x0, y0), wrapping horizontally."""
    ph, pw = alpha.shape
    for ox in ((x0 - c.w, x0, x0 + c.w) if wrap else (x0,)):
        xa, xb = max(ox, 0), min(ox + pw, c.w)
        ya, yb = max(y0, 0), min(y0 + ph, c.h)
        if xa >= xb or ya >= yb:
            continue
        sub = Canvas.__new__(Canvas)
        sub.w, sub.h = xb - xa, yb - ya
        sub.px = c.px[ya:yb, xa:xb]
        sub.over(rgb[ya - y0:yb - y0, xa - ox:xb - ox], alpha[ya - y0:yb - y0, xa - ox:xb - ox])


def leaf_poly(x, y, length, width, ang):
    """Pointed leaf (almond) polygon."""
    pts = []
    for i in range(9):
        t = i / 8
        w = math.sin(math.pi * t) * width * (1 - 0.3 * t)
        pts.append((t * length, w))
    pts += [(t, -w) for t, w in reversed(pts[1:-1])]
    ca, sa = math.cos(ang), math.sin(ang)
    return [(x + px * ca - py * sa, y + px * sa + py * ca) for px, py in pts]


def blob_crown(r: float, seed: int, lumps: int = 7, ss: int = 2, leaf_scale: float = 1.0):
    """A leafy crown patch made of many individual leaves, lit from the top-right.
    Returns (alpha, light t) of size ~ (2.8r x 2.4r)."""
    rng = np.random.default_rng(seed)
    pw, ph = int(r * 2.8), int(r * 2.4)
    cx, cy = pw / 2, ph / 2 + r * 0.1
    W2, H2 = pw * ss, ph * ss
    m_img = Image.new("L", (W2, H2), 0)
    t_img = Image.new("L", (W2, H2), 0)
    dm, dt = ImageDraw.Draw(m_img), ImageDraw.Draw(t_img)
    # dark core so gaps between leaves read as depth
    lumps_xy = []
    for _ in range(lumps):
        a = rng.uniform(math.pi, 2 * math.pi) if rng.random() < 0.7 else rng.uniform(0, math.pi)
        dist = r * rng.uniform(0.2, 0.55)
        lumps_xy.append((cx + math.cos(a) * dist, cy + math.sin(a) * dist * 0.8, r * rng.uniform(0.35, 0.5)))
    lumps_xy.append((cx, cy + r * 0.05, r * 0.7))
    for x, y, lr in lumps_xy:
        box = [(x - lr * 0.9) * ss, (y - lr * 0.9) * ss, (x + lr * 0.9) * ss, (y + lr * 0.9) * ss]
        dm.ellipse(box, fill=255)
        dt.ellipse(box, fill=25)
    leaf_len = max(r * 0.26 * leaf_scale, 5)
    n = int(len(lumps_xy) * 26 * (1 / leaf_scale) ** 1.2)
    leaves = []
    for _ in range(n):
        x, y, lr = lumps_xy[rng.integers(len(lumps_xy))]
        a = rng.uniform(0, 2 * math.pi)
        d = lr * math.sqrt(rng.uniform(0, 1)) * 1.05
        lx, ly = x + math.cos(a) * d, y + math.sin(a) * d
        # light: facing top-right of its lump and of the whole crown
        f = ((lx - x) * 0.6 - (ly - y)) / lr * 0.5 + ((lx - cx) * 0.5 - (ly - cy)) / r * 0.5
        leaves.append((f + rng.normal(0, 0.15), lx, ly, a))
    leaves.sort(key=lambda v: v[0])  # lit leaves on top
    for f, lx, ly, a in leaves:
        ang = a + rng.normal(0, 0.6) + math.pi * 0.0
        ln = leaf_len * rng.uniform(0.7, 1.2)
        poly = [(px * ss, py * ss) for px, py in leaf_poly(lx - math.cos(ang) * ln * 0.3, ly - math.sin(ang) * ln * 0.3, ln, ln * 0.3, ang)]
        dm.polygon(poly, fill=255)
        lum = int(np.clip(128 + f * 150, 20, 255))
        dt.polygon(poly, fill=lum)
        # midrib/edge darker line gives each leaf a crisp shape
        dt.line([poly[0], poly[8]], fill=max(lum - 45, 0), width=max(1, ss))
    m = np.asarray(m_img.resize((pw, ph), Image.LANCZOS), np.float32) / 255
    t = np.asarray(t_img.resize((pw, ph), Image.LANCZOS), np.float32) / 255
    t = np.clip(t / np.maximum(m, 0.05), 0, 1)
    return m, t
