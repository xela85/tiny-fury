#!/usr/bin/env python3
"""Writes the pterodactyl's SVG frames into assets/sprites/enemies/pterodactyl/.

One rig (head + crest + beak, round body, two wings, dangling feet) shared by
every frame. Canvas 72x72, facing LEFT. Pink, chubby and grumpy, with a short
rounded beak and two tiny rounded teeth.

Usage: python3 tools/pterodactyl_svg.py [out_dir]
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dino_svg_common import (  # noqa: E402
	INK, WHITE, MOUTH, Point, blob, blush, brow, circle, document, ellipse, eye, f, flat, limb, line,
	outlined, path, puff, rotate, squash, star, translate, write_frames,
)

SIZE = 72
OUT = 3.0

SKIN = "#ff79b0"
SKIN_DARK = "#e0508f"
WING = "#ffc0dc"
WING_DARK = "#f59cc4"
BONE = "#d9478a"
BELLY = "#fff1a8"
BEAK = "#ffcf3f"
CREST = "#9b6bff"


def wing(shoulder: Point, tip: Point, root: Point, bulge: Point, back: bool) -> str:
	"""Membrane wing: curved leading edge to the tip, scalloped trailing edge back to the body."""
	sx, sy = shoulder
	tx, ty = tip
	rx, ry = root
	# Two scallops between tip and root.
	m1 = (tx + (rx - tx) * 0.4, ty + (ry - ty) * 0.4)
	m2 = (tx + (rx - tx) * 0.75, ty + (ry - ty) * 0.75)
	# Scallop control points bulge away from the shoulder: a soft, round membrane.
	def inward(a: Point, b: Point) -> Point:
		mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
		return (mx - (sx - mx) * 0.3, my - (sy - my) * 0.3)
	c1, c2, c3 = inward((tx, ty), m1), inward(m1, m2), inward(m2, (rx, ry))
	d = "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(sx), f(sy), f(bulge[0]), f(bulge[1]), f(tx), f(ty),
		f(c1[0]), f(c1[1]), f(m1[0]), f(m1[1]),
		f(c2[0]), f(c2[1]), f(m2[0]), f(m2[1]),
		f(c3[0]), f(c3[1]), f(rx), f(ry))
	s = outlined(path(d), WING_DARK if back else WING, OUT)
	# Leading-edge "arm" bone and one finger line, for a bit of structure.
	s += line("M%s %s Q%s %s %s %s" % (f(sx), f(sy), f(bulge[0]), f(bulge[1]), f(tx), f(ty)), SKIN_DARK if back else SKIN, 2.4)
	s += line("M%s %s L%s %s" % (f((sx + tx) / 2 * 0.6 + bulge[0] * 0.4), f((sy + ty) / 2 * 0.6 + bulge[1] * 0.4), f(m1[0] * 0.8 + sx * 0.2), f(m1[1] * 0.8 + sy * 0.2)), BONE, 1.3, 0.6)
	# Little thumb claw at the wrist.
	return s


def feet(dangle: float) -> str:
	s = ""
	for i, x in enumerate((42.0, 47.0)):
		a = (x, 45.0)
		c = (x - 2 + dangle, 52.0 + i)
		s += limb(a, (x + 0.5, 49.0), c, SKIN_DARK if i else SKIN, 2.4, OUT * 0.6)
		s += outlined(ellipse(c[0] - 1.2, c[1] + 0.6, 2.6, 1.7, -10), SKIN_DARK if i else SKIN, 1.6)
	return s


def body(eyes: str, mouth: str, tilt: float) -> str:
	hx, hy = 21.0, 29.0
	s = ""
	# Tail stub with a round tip.
	s += line("M48 40 Q57 41 61 37", INK, 2.4 + OUT * 2) + line("M48 40 Q57 41 61 37", SKIN, 2.4)
	s += outlined(ellipse(62, 36.5, 3.2, 2.4, -30), CREST, 1.8)
	s += blob([ellipse(39, 39, 12.5, 8.5, -8), ellipse(28, 35, 6, 6.5, -30)], SKIN, OUT)
	s += flat([ellipse(36, 43, 8.5, 3.8, -8)], BELLY)
	head = ""
	# Crest: a rounded sweep backwards.
	head += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(hx + 2), f(hy - 9), f(hx + 10), f(hy - 19), f(hx + 20), f(hy - 15),
		f(hx + 21), f(hy - 12), f(hx + 16), f(hy - 11), f(hx + 11), f(hy - 6), f(hx + 2), f(hy - 9))), CREST, OUT * 0.9)
	# Beak: short and rounded, drawn under the head so the head overlaps it.
	beak = "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(hx - 6), f(hy + 0), f(hx - 18), f(hy + 0), f(hx - 22), f(hy + 6),
		f(hx - 23), f(hy + 11), f(hx - 16), f(hy + 11), f(hx - 7), f(hy + 11.5), f(hx - 4), f(hy + 8))
	head += outlined(path(beak), BEAK, OUT)
	head += blob([circle(hx, hy, 10.5)], SKIN, OUT)
	# Mouth line along the beak + two tiny rounded teeth.
	if mouth == "grumpy":
		head += line("M%s %s Q%s %s %s %s" % (f(hx - 21), f(hy + 8.4), f(hx - 14), f(hy + 6.2), f(hx - 6), f(hy + 7.5)), INK, 1.6)
		for tx in (hx - 16, hx - 11.5):
			head += outlined(path("M%s %s L%s %s Q%s %s %s %s Z" % (f(tx - 1.3), f(hy + 7.0), f(tx + 1.3), f(hy + 6.8), f(tx + 0.2), f(hy + 9.6), f(tx - 1.3), f(hy + 7.0))), WHITE, 0.9)
	else:  # "ouch": open beak
		head += outlined(ellipse(hx - 14, hy + 7.5, 4.5, 2.4), MOUTH, 1.4)
	head += circle(hx - 18, hy + 3.5, 0.8).replace("/>", ' fill="%s"/>' % INK)  # nostril
	head += blush(hx + 2, hy + 5, 2.8, 1.8)
	ex1, ex2, ey = hx - 5.5, hx + 3.0, hy - 1.5
	if eyes == "squeeze":
		head += eye(ex1, ey, 3.6, 4.6, "squeeze_r", lw=1.7) + eye(ex2, ey, 3.6, 4.6, "squeeze_l", lw=1.7)
	else:
		head += eye(ex2, ey, 3.9, 5.0, "normal", look=(-1, 0.4), lw=1.7)
		head += eye(ex1, ey + 0.3, 3.6, 4.8, "normal", look=(-1, 0.4), lw=1.7)
		head += brow(ex1 - 3.8, ey - 7.2, ex1 + 3.2, ey - 4.6, 2.4) + brow(ex2 - 3.2, ey - 4.6, ex2 + 3.8, ey - 7.2, 2.4)
	s += rotate(head, tilt, hx + 5, hy + 8)
	return s


def frame(*, bob: float, far: tuple, near: tuple, dangle: float = 0.0, tilt: float = 0.0,
		eyes: str = "normal", mouth: str = "grumpy", extras: str = "") -> list[str]:
	inner = wing(*far, back=True) + feet(dangle) + body(eyes, mouth, tilt) + wing(*near, back=False)
	# Slightly shrunk and nudged right so the beak and wing tips stay on the canvas.
	return [translate(squash(inner, 38, 36, 0.92, 0.92), 3, bob), extras]


# Wings up: tips raised and swept back.
FLY_1 = dict(
	bob=2.0, tilt=-3, dangle=1.5,
	far=((42, 33), (67, 5), (54, 40), (48, 10)),
	near=((36, 34), (42, 2), (50, 42), (29, 14)),
	extras=line("M66 46 L70 46", INK, 1.6, 0.4) + line("M64 52 L69 53", INK, 1.6, 0.4),
)
# Wings down: big push, body lifted.
FLY_2 = dict(
	bob=-3.0, tilt=2, dangle=-1.0,
	far=((42, 36), (60, 66), (54, 40), (46, 54)),
	near=((36, 37), (30, 70), (50, 42), (27, 52)),
	extras=line("M27 6 L30 10", INK, 1.6, 0.4) + line("M37 4 L37 9", INK, 1.6, 0.4),
)
# Gliding pose used as the base of the squashed frame.
GLIDE = dict(
	bob=0.0, dangle=0.0,
	far=((42, 34), (68, 26), (50, 39), (56, 24)),
	near=((36, 36), (8, 52), (47, 41), (20, 38)),
)


def build() -> dict[str, str]:
	gen = "tools/pterodactyl_svg.py"
	frames = {
		"fly_1": document(SIZE, "pterodactyl", gen, frame(**FLY_1)),
		"fly_2": document(SIZE, "pterodactyl", gen, frame(**FLY_2)),
	}
	# Squashed: flattened like a pancake on the floor, wings flopped out, seeing stars.
	flat_ptero = squash("".join(frame(**dict(GLIDE, eyes="squeeze", mouth="ouch"))), 36, 56, 1.0, 0.55)
	extras = star(18, 34, 4.4) + star(36, 26, 3.4) + star(54, 34, 4.4) + puff(6, 64, 0.5) + puff(66, 64, 0.5)
	frames["squashed"] = document(SIZE, "pterodactyl", gen, [translate(flat_ptero, 0, 14), extras])
	return frames


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/pterodactyl"
	write_frames(out, build())


if __name__ == "__main__":
	main()
