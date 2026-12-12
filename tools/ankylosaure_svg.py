#!/usr/bin/env python3
"""Writes the volcano Ankylosaur boss's SVG frames into assets/sprites/enemies/ankylosaure/.

Same chibi rig and poses as the T-Rex (tools/trex_svg.py, which this reuses), but
with his own look: dark volcanic-rock skin, a shell of round armour domes with
glowing lava cracks, little horns on the head and a big round club on the tail.
Still kind: big eyes, no scary teeth, a tantrum roar, a hug at the end.

Usage: python3 tools/ankylosaure_svg.py [out_dir]
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import trex_svg as t  # noqa: E402
from dino_svg_common import INK, blob, circle, document, ellipse, f, flat, outlined, path, rotate, write_frames  # noqa: E402

# Palette: warm volcanic rock, lava-orange armour glow.
t.SKIN = "#8a5a6e"
t.SKIN_DARK = "#613b4f"
t.BELLY = "#f6d9a8"
t.BELLY_LINE = "#d9ae78"
t.PLATES = "#ff8a2b"
t.PLATES_DARK = "#d9540f"
LAVA = "#ffd23f"
ARMOR = "#4a3345"
ARMOR_LIGHT = "#74506a"

_torso = t.torso
_head = t.head


def back_plates(sway: float) -> str:
	"""A club on the tail, then a row of round armour domes with lava cracks."""
	tip = (234.0, 148.0 + sway)
	s = outlined(circle(tip[0] - 4, tip[1] + 6, 20), ARMOR, t.OUT * 0.85)
	s += flat([circle(tip[0] - 9, tip[1], 6)], ARMOR_LIGHT)
	s += flat([circle(tip[0] + 4, tip[1] + 12, 4)], LAVA)
	return s


def torso(sway: float) -> str:
	"""Tail club behind, T-Rex body, then the armour domes on top of the back."""
	s = _torso(sway)
	for x, y, r in ((154, 136, 15), (176, 144, 17), (194, 160, 16), (206 + sway * 0.2, 176 + sway * 0.4, 12)):
		s += outlined(ellipse(x, y, r, r * 0.85, 20), ARMOR, t.OUT * 0.85)
		s += flat([ellipse(x - r * 0.3, y - r * 0.3, r * 0.4, r * 0.25, -20)], ARMOR_LIGHT)
		s += flat([ellipse(x + r * 0.1, y + r * 0.2, r * 0.16, r * 0.34, 20)], LAVA)
	return s


def head(**kw) -> str:
	"""T-Rex head without the crest, plus two small rounded horns."""
	s = _head(**kw)
	horns = ""
	for x, y, a in ((80, 40, -18), (108, 40, 12)):
		d = "M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(x - 9), f(y + 8), f(x - 6), f(y - 12), f(x), f(y - 20), f(x + 6), f(y - 8), f(x + 9), f(y + 8))
		horns += rotate(outlined(path(d), t.BELLY, t.OUT * 0.8), a, x, y)
	return s + horns


t.back_plates = back_plates
t.torso = torso
t.head = head


def build() -> dict[str, str]:
	return {name: document(t.SIZE, "Ankylosaure boss", "tools/ankylosaure_svg.py", t.frame(**params)) for name, params in t.FRAMES.items()}


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/ankylosaure"
	write_frames(out, build())


if __name__ == "__main__":
	main()
