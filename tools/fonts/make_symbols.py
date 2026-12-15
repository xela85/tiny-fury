"""Builds assets/fonts/symbols.ttf: a tiny self-made (CC0) font with the
symbols the game prints (star, heart, check mark, space-bar sign). Godot's default font lacks
them; desktop falls back to system fonts, the web build cannot.
Run: python3 tools/fonts/make_symbols.py (needs `pip install fonttools`)."""
import math
import pathlib

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

EM = 1000
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "fonts" / "symbols.ttf"


def clockwise(points):
	area = sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]))
	return points if area < 0 else list(reversed(points))


def glyph(points):
	pen = TTGlyphPen(None)
	pts = clockwise([(round(x), round(y)) for x, y in points])
	pen.moveTo(pts[0])
	for p in pts[1:]:
		pen.lineTo(p)
	pen.closePath()
	return pen.glyph()


def star():
	cx, cy, r_out, r_in = 450, 330, 430, 180
	return [(cx + (r_out if i % 2 == 0 else r_in) * math.cos(math.pi / 2 + i * math.pi / 5),
			cy + (r_out if i % 2 == 0 else r_in) * math.sin(math.pi / 2 + i * math.pi / 5)) for i in range(10)]


def heart():
	pts = []
	for i in range(64):
		t = 2 * math.pi * i / 64
		x = 16 * math.sin(t) ** 3
		y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
		pts.append((450 + x * 26, 380 + y * 26))
	return pts


def check():
	# Thick tick: short stroke down-right, long stroke up-right.
	return [(60, 380), (200, 520), (340, 360), (760, 800), (880, 660), (340, 80)]


def space_bar():
	# Open box U+2423, the usual sign for the space bar.
	return [(80, 420), (80, 40), (820, 40), (820, 420), (700, 420), (700, 160), (200, 160), (200, 420)]


GLYPHS = {"space": (0x2423, space_bar()), "star": (0x2605, star()), "heart": (0x2665, heart()), "check": (0x2713, check())}

fb = FontBuilder(EM, isTTF=True)
order = [".notdef"] + list(GLYPHS)
fb.setupGlyphOrder(order)
fb.setupCharacterMap({code: name for name, (code, _) in GLYPHS.items()} | {0x2714: "check"})
empty = TTGlyphPen(None).glyph()
fb.setupGlyf({".notdef": empty} | {name: glyph(pts) for name, (_, pts) in GLYPHS.items()})
fb.setupHorizontalMetrics({name: (900, 0) for name in order})
fb.setupHorizontalHeader(ascent=800, descent=-200)
fb.setupNameTable({"familyName": "TinyFurySymbols", "styleName": "Regular"})
fb.setupOS2(sTypoAscender=800, sTypoDescender=-200, usWinAscent=800, usWinDescent=200)
fb.setupPost()
OUT.parent.mkdir(parents=True, exist_ok=True)
fb.save(str(OUT))
print("wrote", OUT)
