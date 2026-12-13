#!/usr/bin/env python3
"""Writes the volcano sausage dog's SVG frames into assets/sprites/enemies/sausage_dog/.

A dachshund whose middle IS a sausage: dog head and front legs, a juicy grilled
sausage for a body (tied with little strings), then the dog's back end and a
wagging tail. Canvas 64x64, feet on the bottom edge, facing LEFT.

Usage: python3 tools/sausage_dog_svg.py [out_dir]
then: python3 tools/paint/svg_lines.py ... && python3 tools/paint/svg_volume.py ...
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dino_svg_common import (  # noqa: E402
	INK, MOUTH, TONGUE, WHITE, blob, blush, circle, document, ellipse, eye, f, flat, line,
	outlined, path, puff, squash, star, translate, write_frames,
)

SIZE = 64
GROUND = 62.0
OUT = 2.6

FUR = "#c9773a"
FUR_DARK = "#a65a26"
FUR_LIGHT = "#f2c08a"
EAR = "#7a3f1c"
SAUSAGE = "#e0644a"
SAUSAGE_SHINE = "#ffb59a"
GRILL = "#8c2f22"
STRING = "#fff1c9"
NOSE = "#3b2233"
COLLAR = "#3fb6ff"


def leg(x: float, lift: float, back: bool) -> str:
	col = FUR_DARK if back else FUR
	s = outlined(path("M%s 50 L%s %s Q%s %s %s %s L%s 50 Z" % (
		f(x - 2.6), f(x - 2.6), f(59 - lift), f(x - 1), f(61.5 - lift), f(x + 2.6), f(59 - lift), f(x + 2.6))), col, OUT * 0.7)
	s += outlined(ellipse(x - 1.4, 60.4 - lift, 3.6, 1.8), col, OUT * 0.7)  # paw
	return s


def dog(*, step: int, tail: float, bark: bool, bob: float, eyes: str = "normal") -> str:
	s = ""
	# Back legs (far side) first.
	s += leg(17, 1.5 if step else 0, True) + leg(49, 0 if step else 1.5, True)
	# Tail: a happy curl up, wagging.
	s += line("M54 42 Q59 38 %s %s" % (f(57 + tail), f(31 - abs(tail) * 0.3)), INK, 4.6)
	s += line("M54 42 Q59 38 %s %s" % (f(57 + tail), f(31 - abs(tail) * 0.3)), FUR, 3.0)
	# Back end (hips): a round furry bum.
	s += blob([ellipse(50, 44, 8, 7.5)], FUR, OUT)
	s += flat([ellipse(52, 41, 3.5, 2.2, 20)], FUR_LIGHT, 0.7)
	# THE SAUSAGE: the whole middle of the dog.
	sausage = path("M18 38 Q18 35 22 35 L46 35 Q50 35 50 43.5 Q50 52 46 52 L22 52 Q18 52 18 43.5 Z")
	s += outlined(sausage, SAUSAGE, OUT)
	s += flat([path("M23 37.6 Q34 36.2 45 37.6 L45 39.4 Q34 38.2 23 39.4 Z")], SAUSAGE_SHINE, 0.9)
	for x in (27, 34, 41):  # grill marks
		s += line("M%s 42 L%s 48" % (f(x), f(x + 3)), GRILL, 1.4, 0.75)
	for x in (19.5, 48.5):  # little butcher's strings where dog meets sausage
		s += line("M%s 36.2 Q%s 43.5 %s 50.8" % (f(x), f(x + (1.6 if x < 30 else -1.6)), f(x)), STRING, 1.5)
	# Front legs (near side).
	s += leg(21, 0 if step else 1.5, False) + leg(45, 1.5 if step else 0, False)
	# Chest and head.
	s += blob([ellipse(16, 42, 7.5, 8.5), ellipse(13, 31, 9, 7.8), ellipse(5.5, 34, 6.2, 4.4, -8)], FUR, OUT)
	s += flat([ellipse(14.5, 46, 4.5, 4.5), ellipse(5, 36.5, 5, 2.4, -8)], FUR_LIGHT)
	s += outlined(path("M10 40.5 Q16 43.5 22 40.5 L22 42.6 Q16 45.6 10 42.6 Z"), COLLAR, 1.2)  # collar
	s += outlined(circle(16, 45.2, 1.8), "#ffd23a", 0.9)  # medal
	s += outlined(ellipse(0.8, 33, 2.4, 2.0), NOSE, 0.8)  # nose
	s += blush(9, 35.5, 2.0, 1.2)
	if eyes == "squeeze":
		s += eye(9, 29.5, 2.2, 2.8, "squeeze_r", lw=1.3) + eye(15, 29, 2.2, 2.8, "squeeze_l", lw=1.3)
	else:
		s += eye(15, 29, 2.4, 3.0, "normal", look=(-1, 0.3), lw=1.2) + eye(9, 29.5, 2.3, 2.9, "normal", look=(-1, 0.3), lw=1.2)
		s += line("M6.5 25.5 Q9 24.2 11 25.2", INK, 1.1, 0.8) + line("M13 24.6 Q15.5 23.6 17.5 25", INK, 1.1, 0.8)
	if bark:
		s += outlined(path("M2 37 Q6 36 9 37.5 Q7 43 3.5 41 Z"), MOUTH, 1.1)
		s += flat([ellipse(5.5, 40.4, 1.8, 1.1)], TONGUE)
	else:
		s += line("M2.5 37 Q4.5 38.6 6.5 37.2 Q8.4 38.6 10 37", INK, 1.1)
		s += outlined(path("M5 37.8 Q5.4 41.8 7 41.6 Q8.4 41.4 8 37.8 Z"), TONGUE, 0.9)  # tongue out
	# Floppy ear (swings up when barking).
	ear = "M17 25 Q24 26 23 35 Q22 39 19 37 Q17 31 15 27 Z"
	ear_rot = -35 if bark else 0
	s += '<g transform="rotate(%s 17 26)">%s</g>' % (f(ear_rot), outlined(path(ear), EAR, OUT * 0.7))
	return translate(s, 2.0, bob)


def build() -> dict[str, str]:
	gen = "tools/sausage_dog_svg.py"
	name = "sausage dog"
	speed = line("M58 58 L63 58", INK, 1.3, 0.5) + line("M59 54 L63 53.5", INK, 1.3, 0.5)
	frames = {
		"walk_1": document(SIZE, name, gen, [dog(step=0, tail=-2.5, bark=False, bob=0.0)]),
		"walk_2": document(SIZE, name, gen, [dog(step=1, tail=2.5, bark=False, bob=-1.0), speed]),
		"bark": document(SIZE, name, gen, [dog(step=0, tail=3.0, bark=True, bob=-1.5),
			line("M3 25 L1 21", INK, 1.3, 0.7) + line("M6 23 L6 18.5", INK, 1.3, 0.7)]),
	}
	flat_dog = squash(dog(step=0, tail=0, bark=True, bob=0.0, eyes="squeeze"), 32, GROUND, 1.04, 0.55)
	extras = star(12, 30, 3.4) + star(30, 24, 2.8) + star(48, 30, 3.4) + puff(4, 57, 0.4) + puff(60, 57, 0.4)
	frames["squashed"] = document(SIZE, name, gen, [flat_dog, extras])
	return frames


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/sausage_dog"
	write_frames(out, build())


if __name__ == "__main__":
	main()
