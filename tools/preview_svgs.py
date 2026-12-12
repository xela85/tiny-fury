#!/usr/bin/env python3
"""Renders SVG files to a single PNG contact sheet for a quick visual check.

Needs `pip install cairosvg pillow`.
Usage: python3 tools/preview_svgs.py out.png scale a.svg b.svg ...
"""
from __future__ import annotations

import io
import sys

import cairosvg
from PIL import Image, ImageDraw


def main() -> None:
	out, scale, files = sys.argv[1], float(sys.argv[2]), sys.argv[3:]
	tiles = []
	for path in files:
		png = cairosvg.svg2png(url=path, scale=scale)
		tiles.append((path.rsplit("/", 1)[-1], Image.open(io.BytesIO(png)).convert("RGBA")))
	cols = min(5, len(tiles))
	rows = (len(tiles) + cols - 1) // cols
	tw = max(t.width for _, t in tiles) + 16
	th = max(t.height for _, t in tiles) + 28
	sheet = Image.new("RGBA", (cols * tw, rows * th), (135, 206, 250, 255))
	draw = ImageDraw.Draw(sheet)
	for i, (name, tile) in enumerate(tiles):
		x, y = (i % cols) * tw + 8, (i // cols) * th + 8
		draw.rectangle([x, y, x + tile.width - 1, y + tile.height - 1], outline=(90, 160, 210, 255))
		sheet.alpha_composite(tile, (x, y))
		draw.text((x, y + tile.height + 4), name, fill=(20, 20, 40, 255))
	sheet.save(out)
	print("saved", out)


if __name__ == "__main__":
	main()
