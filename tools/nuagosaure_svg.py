#!/usr/bin/env python3
"""Writes the cloud-castle boss's SVG frames into assets/sprites/enemies/nuagosaure/.

Same chibi rig and poses as the T-Rex (tools/trex_svg.py, which this reuses), but
the "Nuagosaure" is a fluffy lavender-white dino king: cotton-cloud puffs along
the back and a puffy cloud on the tail, a little golden crown on the head.
Still kind: big eyes, no scary teeth, a tantrum roar, a hug at the end.

Usage: python3 tools/nuagosaure_svg.py [out_dir]
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import trex_svg as t  # noqa: E402
from dino_svg_common import blob, circle, document, ellipse, flat, outlined, path, rotate, f, write_frames  # noqa: E402

# Palette: lavender-white cloud skin, rosy cotton puffs, gold crown.
t.SKIN = "#cdbcff"
t.SKIN_DARK = "#9d87e6"
t.BELLY = "#fff4fb"
t.BELLY_LINE = "#e6c9f2"
t.PLATES = "#ffb6e1"
t.PLATES_DARK = "#e88ec2"
GOLD = "#ffd23f"
GOLD_DARK = "#e0a312"
PUFF_LIGHT = "#fffafd"

_torso = t.torso
_head = t.head


def back_plates(sway: float) -> str:
	"""Cotton-cloud puffs along the back, and a big cloud on the tail tip."""
	s = ""
	for x, y, r in ((150, 120, 15), (172, 128, 17), (192, 144, 16), (208, 150 + sway * 0.6, 14)):
		s += outlined(ellipse(x, y, r * 1.1, r * 0.9), t.PLATES, t.OUT * 0.85)
		s += flat([ellipse(x - r * 0.3, y - r * 0.3, r * 0.45, r * 0.3, -20)], PUFF_LIGHT)
	tip = (232.0, 140.0 + sway)
	for dx, dy, r in ((-8, 4, 15), (6, -4, 14), (10, 10, 13)):
		s += outlined(circle(tip[0] + dx, tip[1] + dy, r), t.PLATES, t.OUT * 0.8)
	s += flat([circle(tip[0] - 4, tip[1] - 2, 5)], PUFF_LIGHT)
	return s


def torso(sway: float) -> str:
	return _torso(sway)


def head(**kw) -> str:
	"""T-Rex head plus a small golden crown (he is the king of the castle)."""
	s = _head(**kw)
	x, y = 94.0, 30.0
	d = "M%s %s L%s %s L%s %s L%s %s L%s %s L%s %s L%s %s Z" % (
		f(x - 16), f(y + 10), f(x - 18), f(y - 10), f(x - 8), f(y), f(x), f(y - 14),
		f(x + 8), f(y), f(x + 18), f(y - 10), f(x + 16), f(y + 10))
	crown = outlined(path(d), GOLD, t.OUT * 0.8)
	crown += flat([circle(x, y + 2, 3.2)], "#ff6fd8") + flat([circle(x - 9, y + 4, 2.2), circle(x + 9, y + 4, 2.2)], GOLD_DARK)
	return s + rotate(crown, -6, x, y)


t.back_plates = back_plates
t.torso = torso
t.head = head


def build() -> dict[str, str]:
	return {name: document(t.SIZE, "Nuagosaure boss", "tools/nuagosaure_svg.py", t.frame(**params)) for name, params in t.FRAMES.items()}


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/nuagosaure"
	write_frames(out, build())


if __name__ == "__main__":
	main()
