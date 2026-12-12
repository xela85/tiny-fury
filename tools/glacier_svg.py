#!/usr/bin/env python3
"""Writes the ice-floe boss's SVG frames into assets/sprites/enemies/glacier/.

Same chibi rig and poses as the T-Rex (tools/trex_svg.py, reused), but icy:
pale blue skin, a snowy belly, ice-crystal spikes on the back, a bobble
woolly hat and a red scarf. Still kind: big eyes, no scary teeth.

Usage: python3 tools/glacier_svg.py [out_dir]
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import trex_svg as t  # noqa: E402
from dino_svg_common import circle, document, ellipse, f, outlined, path, poly, rotate, write_frames  # noqa: E402

t.SKIN = "#8fc8f0"
t.SKIN_DARK = "#5f9fd6"
t.BELLY = "#f4fbff"
t.BELLY_LINE = "#c4e2f6"
t.PLATES = "#d8f4ff"
t.PLATES_DARK = "#7fd0f0"
HAT = "#e8523f"
HAT_LIGHT = "#ff8a73"
SCARF = "#e8523f"

_torso = t.torso
_head = t.head


def crystals(sway: float) -> str:
	"""Pointy ice crystals along the back (behind the body)."""
	s = ""
	for x, y, a, r in ((150, 118, 20, 18), (174, 128, 34, 18), (194, 144, 52, 16), (210, 148 + sway * 0.6, 64, 13)):
		pts = [(x - r * 0.7, y + r * 0.5), (x - r * 0.1, y - r * 1.8), (x + r * 0.7, y + r * 0.5)]
		s += rotate(outlined(poly(pts), t.PLATES, t.OUT * 0.85), a, x, y)
	return s


def torso(sway: float) -> str:
	s = _torso(sway)
	# Red scarf around the neck.
	s += outlined(ellipse(124, 110, 30, 11, 18), SCARF, t.OUT * 0.8)
	s += outlined(ellipse(112, 124, 8, 16, 10), SCARF, t.OUT * 0.7)
	return s


def head(**kw) -> str:
	"""Head plus a woolly hat with a bobble."""
	s = _head(**kw)
	hat = outlined(path("M62 44 Q92 6 122 40 Q92 28 62 44 Z"), HAT, t.OUT * 0.8)
	hat += outlined(circle(94, 12, 8), "#ffffff", t.OUT * 0.7)
	return s + hat


t.back_plates = crystals
t.torso = torso
t.head = head


def build() -> dict[str, str]:
	return {name: document(t.SIZE, "Glacier boss", "tools/glacier_svg.py", t.frame(**params)) for name, params in t.FRAMES.items()}


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/glacier"
	write_frames(out, build())


if __name__ == "__main__":
	main()
