"""Finer, coloured line art for the character SVGs (CC0, made for Tiny Fury).

The generators draw thick near-black outlines. This pass, run before svg_volume.py:
- outlines of a coloured shape take a dark tint of that shape's colour and get ~half as thick;
- merged silhouettes (dino blob backings) and limb under-strokes get a thin rim of the colour
  they surround;
- free ink lines (brows, mouths, motion lines) become a soft dark plum, a bit thinner.
Idempotent (marker comment). Usage: python3 tools/paint/svg_lines.py file.svg ...
"""
from __future__ import annotations

import colorsys
import re
import sys

INKS = {"#2b1a12"}
MARK = "<!-- svg_lines -->"
FREE_LINE = "#3b2233"
EL = re.compile(r"<(path|circle|ellipse|rect|polygon|polyline)\b[^>]*?/>")
PAINT = re.compile(r'\s(fill|stroke|stroke-width|stroke-linejoin|stroke-linecap|opacity)="[^"]*"')


def attr(tag: str, name: str) -> str | None:
    m = re.search(r'\s%s="([^"]*)"' % name, tag)
    return m.group(1) if m else None


def set_attr(tag: str, name: str, value: str) -> str:
    if attr(tag, name) is None:
        return tag[:-2] + ' %s="%s"/>' % (name, value)
    return re.sub(r'(\s%s=")[^"]*(")' % name, lambda m: m.group(1) + value + m.group(2), tag, count=1)


def geom(tag: str) -> str:
    return PAINT.sub("", tag)


def is_colour(v: str | None) -> bool:
    return bool(v) and v.startswith("#") and v.lower() not in INKS


def dark_of(hexc: str) -> str:
    h = hexc.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    hh, l, s = colorsys.rgb_to_hls(r, g, b)
    l = max(0.12, min(l * 0.42, 0.32))
    s = min(1.0, s * 0.9 + 0.1)
    r, g, b = colorsys.hls_to_rgb(hh, l, s)
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))


def fnum(v: float) -> str:
    return ("%.2f" % v).rstrip("0").rstrip(".")


def process(text: str) -> str:
    if MARK in text:
        return text
    tags = [m.group(0) for m in EL.finditer(text)]
    # colour drawn on the same geometry (blob fill shapes, limb colour strokes)
    colour_for: dict[str, tuple[str, float]] = {}
    for t in tags:
        fill, stroke = attr(t, "fill"), attr(t, "stroke")
        g = geom(t)
        if is_colour(fill) and g not in colour_for:
            colour_for[g] = (fill, 0.0)
        elif fill == "none" and is_colour(stroke) and g not in colour_for:
            colour_for[g] = (stroke, float(attr(t, "stroke-width") or 0))

    def fix(m: re.Match) -> str:
        t = m.group(0)
        fill, stroke = attr(t, "fill"), attr(t, "stroke")
        w = float(attr(t, "stroke-width") or 1)
        g = geom(t)
        if stroke and stroke.lower() in INKS:
            if fill and fill.lower() in INKS and g in colour_for:  # blob backing
                col = dark_of(colour_for[g][0])
                t = set_attr(set_attr(t, "fill", "none"), "stroke", col)
                return set_attr(t, "stroke-width", fnum(w * 0.42))
            if fill == "none" or fill is None:
                if g in colour_for and colour_for[g][1] > 0:  # limb under-stroke
                    cw = colour_for[g][1]
                    t = set_attr(t, "stroke", dark_of(colour_for[g][0]))
                    return set_attr(t, "stroke-width", fnum(cw + (w - cw) * 0.4))
                t = set_attr(t, "stroke", FREE_LINE)
                return set_attr(t, "stroke-width", fnum(w * 0.72))
            if is_colour(fill):
                t = set_attr(t, "stroke", dark_of(fill))
                return set_attr(t, "stroke-width", fnum(w * 0.5))
            return set_attr(set_attr(t, "stroke", FREE_LINE), "stroke-width", fnum(w * 0.6))
        if fill and fill.lower() in INKS:  # pupils, nostrils
            return set_attr(t, "fill", "#26162a")
        return t

    body = EL.sub(fix, text)
    return re.sub(r"(<svg[^>]*>)", lambda m: m.group(1) + "\n" + MARK, body, count=1)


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
