#!/usr/bin/env python3
"""Writes the baby raptor's SVG frames into assets/sprites/enemies/raptor/.

One rig (head, body, tail, legs) shared by every frame; each pose only changes
a few numbers. Canvas 64x64, feet on the bottom edge, facing LEFT.
Cute and grumpy: big eyes, frowning brows, one rounded baby tooth.

Usage: python3 tools/raptor_svg.py [out_dir]
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dino_svg_common import (  # noqa: E402
	INK, WHITE, Point, blob, blush, brow, circle, document, ellipse, eye, f, flat, limb, line,
	outlined, path, puff, squash, star, translate, write_frames,
)

SIZE = 64
GROUND = 62.0
OUT = 3.0

SKIN = "#7ad948"
SKIN_DARK = "#4fae2c"
BELLY = "#fff1a8"
SPOTS = "#ff9a3c"
TOOTH = WHITE


def foot(p: Point, ang: float, back: bool) -> str:
	"""Chubby three-toed foot pointing left."""
	col = SKIN_DARK if back else SKIN
	d = "M5 1 Q7 -4 2 -6 Q-4 -7 -8 -3 Q-11 -2 -10 1 Z"
	s = '<g transform="translate(%s %s) rotate(%s)">' % (f(p[0]), f(p[1]), f(ang))
	s += outlined(path(d), col, OUT * 0.9)
	s += line("M-6 -3 L-6 0", INK, 1.2) + line("M-2 -4 L-2 0", INK, 1.2)
	s += "</g>"
	return s


def leg(hip: Point, knee: Point, ankle: Point, ang: float, back: bool) -> str:
	col = SKIN_DARK if back else SKIN
	# The shin stops a little above the ground so the foot sits flat on it.
	shin_end = (ankle[0] + 1.5, ankle[1] - 3.0)
	s = limb(hip, knee, shin_end, col, 5.0, OUT * 0.75) + foot(ankle, ang, back)
	# Chubby drumstick thigh.
	s += outlined(ellipse(hip[0] + 0.5, hip[1] - 1.5, 5.5, 6.5, -15), col, OUT * 0.9)
	return s


def body(*, bob: float, tail: float, head_tilt: float, eyes: str, mouth: str) -> str:
	"""Tail + body + neck + head as one blob, plus belly, spots and face."""
	tail_tip = (59.0, 21.0 + tail)
	tail_d = "M44 33 Q55 30 %s %s Q%s %s %s %s Q56 38 46 47 Z" % (
		f(tail_tip[0]), f(tail_tip[1]), f(tail_tip[0] + 1.5), f(tail_tip[1] + 3), f(tail_tip[0] - 1), f(tail_tip[1] + 4.5))
	hx, hy = 21.0, 21.0  # head centre
	shapes_body = [path(tail_d), ellipse(36, 41, 14, 11), ellipse(26, 33, 7, 9, -25)]
	shapes_head = [ellipse(hx, hy, 13.5, 11.5), ellipse(hx - 9, hy + 6, 9, 6.2)]
	s = ""
	# Rounded back spikes peeking from behind.
	spikes = [(30, 28, -20), (38, 28.5, 0), (46, 30, 15), (52, 28 + tail * 0.4, 25)]
	for x, y, a in spikes:
		s += '<g transform="rotate(%s %s %s)">%s</g>' % (f(a), f(x), f(y + 2), outlined(path(
			"M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(x - 3.5), f(y + 3), f(x - 1), f(y - 4), f(x), f(y - 4), f(x + 1), f(y - 4), f(x + 3.5), f(y + 3))), SPOTS, OUT * 0.8))
	s += blob(shapes_body, SKIN, OUT)
	# Belly patch and back spots.
	s += flat([ellipse(33, 45, 9.5, 5.5, -8), ellipse(25.5, 37, 3.5, 6, -25)], BELLY)
	s += flat([ellipse(40, 34, 3, 2.2, -10), ellipse(47, 37, 2.4, 1.8, 20), ellipse(33, 33.5, 2, 1.5)], SPOTS)
	# Head (its own blob so it overlaps the neck cleanly) and face.
	head = '<g transform="rotate(%s %s %s)">' % (f(head_tilt), f(hx + 4), f(hy + 10))
	# Head crest: two little rounded bumps.
	head += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(hx + 2), f(hy - 9), f(hx + 5), f(hy - 17), f(hx + 9), f(hy - 8), f(hx + 7), f(hy - 6), f(hx + 2), f(hy - 9))), SPOTS, OUT * 0.8)
	head += blob(shapes_head, SKIN, OUT)
	head += flat([ellipse(hx - 9, hy + 9, 7, 2.6)], BELLY)  # chin
	head += flat([ellipse(hx + 6, hy - 5, 2.4, 1.8), ellipse(hx + 9, hy + 1, 1.6, 1.3)], SPOTS)
	head += circle(hx - 16, hy + 3.5, 0.9).replace("/>", ' fill="%s"/>' % INK)  # nostril
	head += blush(hx - 2, hy + 6, 3.2, 2.0)
	ex1, ex2, ey = hx - 8.5, hx + 1.5, hy - 2.5
	if eyes == "squeeze":
		head += eye(ex1, ey, 4.0, 5.0, "squeeze_r", lw=1.8) + eye(ex2, ey, 4.0, 5.0, "squeeze_l", lw=1.8)
	else:
		head += eye(ex2, ey, 4.2, 5.4, "normal", look=(-1, 0.5), lw=1.8)
		head += eye(ex1, ey + 0.3, 3.9, 5.2, "normal", look=(-1, 0.5), lw=1.8)
		head += brow(ex1 - 4, ey - 7.5, ex1 + 3.5, ey - 5, 2.6) + brow(ex2 - 3.5, ey - 5, ex2 + 4, ey - 7.5, 2.6)
	mx, my = hx - 12, hy + 9.5
	if mouth == "pout":
		head += line("M%s %s Q%s %s %s %s" % (f(mx - 4), f(my + 1), f(mx), f(my - 1.5), f(mx + 4.5), f(my + 0.8)), INK, 1.8)
		# One rounded baby tooth.
		head += outlined(path("M%s %s L%s %s Q%s %s %s %s Z" % (f(mx - 2.6), f(my - 0.6), f(mx + 1.6), f(my - 1.0), f(mx + 0.4), f(my + 3.6), f(mx - 2.0), f(my - 0.6))), TOOTH, 1.1)
	else:  # "ouch": wobbly open mouth
		head += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (
			f(mx - 4), f(my), f(mx), f(my - 2), f(mx + 4), f(my), f(mx), f(my + 4), f(mx - 4), f(my))), "#7a2230", 1.6)
	head += "</g>"
	s += head
	return translate(s, 0, bob)


def arm(bob: float, swing: float) -> str:
	"""Tiny stubby arm with two rounded claws, waving a bit while walking."""
	x, y = 24.5 + swing, 42.0 + bob
	s = outlined(ellipse(x - 3.5, y + 1.5, 1.6, 1.2, 30), WHITE, 1.1) + outlined(ellipse(x - 3, y + 3.5, 1.6, 1.2, 10), WHITE, 1.1)
	s += outlined(ellipse(x, y, 4.2, 2.6, 25 + swing * 4), SKIN, OUT * 0.8)
	return s


def frame(*, bob: float = 0.0, tail: float = 0.0, head_tilt: float = 0.0, back_leg: tuple, front_leg: tuple,
		swing: float = 0.0, eyes: str = "normal", mouth: str = "pout", extras: str = "") -> list[str]:
	return [
		leg(*back_leg, back=True),
		body(bob=bob, tail=tail, head_tilt=head_tilt, eyes=eyes, mouth=mouth),
		leg(*front_leg, back=False),
		arm(bob, swing),
		extras,
	]


WALK_1 = dict(
	bob=0.0, tail=0.0, head_tilt=0.0, swing=-1.0,
	back_leg=((41, 46), (47, 52), (46, 61), 0),
	front_leg=((33, 47), (27, 53), (27, 61), 0),
)
WALK_2 = dict(
	bob=-1.5, tail=-2.5, head_tilt=-3.0, swing=1.5,
	back_leg=((41, 46), (35, 52), (32, 58), -14),
	front_leg=((33, 47), (39, 54), (40, 61), 0),
	extras=line("M54 60 L60 60", INK, 1.6, 0.5) + line("M55 56 L60 54", INK, 1.6, 0.5),
)


def build() -> dict[str, str]:
	gen = "tools/raptor_svg.py"
	frames = {
		"walk_1": document(SIZE, "baby raptor", gen, frame(**WALK_1)),
		"walk_2": document(SIZE, "baby raptor", gen, frame(**WALK_2)),
	}
	# Squashed: a flat pancake raptor with squeezed eyes and stars. Pops, never hurts.
	flat_raptor = squash("".join(frame(**dict(WALK_1, eyes="squeeze", mouth="ouch"))), 36, GROUND, 1.04, 0.5)
	extras = star(14, 22, 4.2) + star(32, 14, 3.2) + star(50, 22, 4.2) + puff(6, 56, 0.45) + puff(58, 56, 0.45)
	frames["squashed"] = document(SIZE, "baby raptor", gen, [flat_raptor, extras])
	return frames


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/raptor"
	write_frames(out, build())


if __name__ == "__main__":
	main()
