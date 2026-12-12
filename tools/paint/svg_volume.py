"""Adds painted volume to flat SVG sprites (CC0, made for Tiny Fury).

Every flat colour fill becomes a radial gradient in the shape's own bounding box, lit from the
top-right like the painted backgrounds: a warm highlight, the base colour, then a cool, darker
core shadow on the far side. Ink (very dark) and white fills are kept flat so outlines and eyes stay
crisp. Idempotent: already-processed files are left alone. Run it after the *_svg.py generators:
  python3 tools/paint/svg_volume.py assets/sprites/heroine/*.svg ...
"""
from __future__ import annotations

import colorsys
import re
import sys

MARK = "<!-- svg_volume -->"


def rgb(h: str) -> tuple[float, float, float]:
    h = h.lstrip("#")
    if len(h) == 3:
        h = "".join(ch * 2 for ch in h)
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def hexc(c) -> str:
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(v * 255))) for v in c)


def lum(c) -> float:
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def light_of(c):
    h, l, s = colorsys.rgb_to_hls(*c)
    lit = colorsys.hls_to_rgb(h, min(1.0, l + (1 - l) * 0.45), s * 0.95)
    warm = (1.0, 0.96, 0.84)
    return tuple(a * 0.85 + b * 0.15 for a, b in zip(lit, warm))


def shade_of(c):
    h, l, s = colorsys.rgb_to_hls(*c)
    # shift hue slightly toward violet/blue for cool shadows, darker, a bit more saturated
    target = 0.72
    dh = ((target - h + 0.5) % 1.0) - 0.5
    return colorsys.hls_to_rgb((h + dh * 0.1) % 1.0, l * (0.6 + 0.22 * l), min(1.0, s * 1.05))


def process(text: str) -> str:
    if MARK in text:
        return text
    colours: dict[str, str] = {}

    def repl(m):
        col = m.group(1).lower()
        c = rgb(col)
        if lum(c) < 0.22 or min(c) > 0.93:
            return m.group(0)
        gid = colours.setdefault(col, "vol%d" % len(colours))
        return 'fill="url(#%s)"' % gid

    body = re.sub(r'fill="(#[0-9a-fA-F]{3,6})"', repl, text)
    grads = []
    for col, gid in colours.items():
        c = rgb(col)
        grads.append(
            '<radialGradient id="%s" cx="0.68" cy="0.28" r="0.95" fx="0.72" fy="0.22">'
            '<stop offset="0" stop-color="%s"/><stop offset="0.45" stop-color="%s"/>'
            '<stop offset="1" stop-color="%s"/></radialGradient>' % (gid, hexc(light_of(c)), col, hexc(shade_of(c))))
    defs = "<defs>%s</defs>" % "".join(grads)
    # insert right after the opening <svg ...> tag
    return re.sub(r"(<svg[^>]*>)", lambda m: m.group(1) + "\n" + MARK + defs, body, count=1)


def main():
    for path in sys.argv[1:]:
        with open(path) as fh:
            text = fh.read()
        new = process(text)
        if new != text:
            with open(path, "w") as fh:
                fh.write(new)


if __name__ == "__main__":
    main()
