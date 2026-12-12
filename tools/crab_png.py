"""Draws the friendly crab (walk_1, walk_2, squashed), 64x64 PNG, facing LEFT. CC0, made for Tiny Fury.
Run from repo root: python3 tools/crab_png.py
"""
from PIL import Image, ImageDraw

S = 8  # supersampling
INK, RED, LIGHT = (70, 28, 30, 255), (240, 90, 70, 255), (255, 150, 120, 255)


def crab(path: str, step: int, squashed: bool = False) -> None:
    im = Image.new("RGBA", (64 * S, 64 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def e(box, fill):
        d.ellipse([v * S for v in box], fill=fill, outline=INK, width=2 * S // 2)

    dy = 14 if squashed else 0
    # legs
    for i in range(3):
        for side in (-1, 1):
            x = 32 + side * (10 + i * 5)
            lift = 3 if (i + step) % 2 else 0
            d.line([(32 * S, (50 + dy / 2) * S), (x * S, (60 - lift) * S)], fill=INK, width=4 * S // 2)
    if squashed:
        e((10, 42, 54, 62), RED)
        e((14, 44, 50, 52), LIGHT)
        d.arc([22 * S, 50 * S, 30 * S, 56 * S], 200, 340, fill=INK, width=S)  # happy squint
        for cx in (22, 42):
            d.line([((cx - 3) * S, 47 * S), ((cx + 3) * S, 47 * S)], fill=INK, width=S)
    else:
        # claws up
        for side in (-1, 1):
            cx = 32 + side * 21
            d.line([(32 * S, 46 * S), (cx * S, (30 + step * 2) * S)], fill=INK, width=5 * S)
            d.line([(32 * S, 46 * S), (cx * S, (30 + step * 2) * S)], fill=RED, width=3 * S)
            e((cx - 9, 16 + step * 2, cx + 9, 34 + step * 2), RED)
            d.polygon([(cx * S, (16 + step * 2) * S), ((cx + side * 2) * S, (26 + step * 2) * S), ((cx - 4) * S, (24 + step * 2) * S)], fill=(0, 0, 0, 0))
        e((14, 34, 50, 60), RED)
        e((20, 38, 44, 50), LIGHT)
        for cx in (25, 39):  # eyes on stalks
            d.line([(cx * S, 36 * S), (cx * S, 29 * S)], fill=INK, width=2 * S)
            e((cx - 5, 21, cx + 5, 31), (255, 255, 255, 255))
            d.ellipse([(cx - 2.5 - 1) * S, 24 * S, (cx + 0.5 - 1) * S, 28 * S], fill=INK)
        d.arc([26 * S, 44 * S, 38 * S, 54 * S], 20, 160, fill=INK, width=S)  # smile
    im.resize((64, 64), Image.LANCZOS).save(path)


if __name__ == "__main__":
    crab("assets/sprites/enemies/crab/walk_1.png", 0)
    crab("assets/sprites/enemies/crab/walk_2.png", 1)
    crab("assets/sprites/enemies/crab/squashed.png", 0, True)
