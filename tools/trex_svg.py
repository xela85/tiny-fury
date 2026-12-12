#!/usr/bin/env python3
"""Writes the T-Rex boss's SVG frames into assets/sprites/enemies/trex/.

The grumpy T-Rex who lost his plush toy (doudou). One chibi rig: huge head,
round body, tiny arms, chunky legs, curled tail. Each pose only changes a few
numbers. Canvas 256x256, feet on the bottom edge, facing LEFT.
Never scary: big eyes, small rounded teeth, a roar that is more tantrum than
threat (eyes shut), and a final hug with his doudou.

Usage: python3 tools/trex_svg.py [out_dir]
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dino_svg_common import (  # noqa: E402
	INK, WHITE, MOUTH, TONGUE, Point, blob, blush, brow, circle, document, ellipse, eye, f, flat, heart,
	line, outlined, path, puff, rotate, squash, star, translate, write_frames,
)

SIZE = 256
GROUND = 252.0
OUT = 5.5

SKIN = "#ff9233"
SKIN_DARK = "#e06d12"
BELLY = "#ffe7a8"
BELLY_LINE = "#f2c46b"
PLATES = "#2fc4c9"
PLATES_DARK = "#1d969b"
NAIL = "#fff6e0"
PLUSH = "#8fd3ff"
PLUSH_DARK = "#5fb2e6"
PLUSH_PATCH = "#ffd23f"

NECK = (124.0, 128.0)  # head pivot


# --- body parts ------------------------------------------------------------------

def foot(x: float, back: bool, lift: float = 0.0, ang: float = 0.0) -> str:
	"""Big round foot pointing left with three cream toenails. x = heel-ish centre."""
	col = SKIN_DARK if back else SKIN
	y = GROUND - 3 - lift
	s = '<g transform="translate(%s %s) rotate(%s)">' % (f(x), f(y), f(ang))
	for tx in (-30, -20, -10):
		s += outlined(ellipse(tx, -3, 5.5, 4.5), NAIL, 3)
	s += outlined(path("M18 0 Q22 -20 2 -24 Q-22 -26 -30 -10 Q-34 0 -26 0 Z"), col, OUT)
	s += line("M-17 -9 L-17 -1", INK, 2.5) + line("M-6 -12 L-6 -1", INK, 2.5)
	s += "</g>"
	return s


def leg(hip: Point, foot_x: float, back: bool, lift: float = 0.0, ang: float = 0.0) -> str:
	col = SKIN_DARK if back else SKIN
	fy = GROUND - 20 - lift
	s = ""
	# Chunky shin from thigh to foot.
	shin = "M%s %s Q%s %s %s %s" % (f(hip[0]), f(hip[1] + 10), f((hip[0] + foot_x) / 2 + 4), f((hip[1] + fy) / 2 + 6), f(foot_x + 4), f(fy))
	s += line(shin, INK, 26 + OUT * 2) + line(shin, col, 26)
	s += foot(foot_x, back, lift, ang)
	# Big drumstick thigh.
	s += outlined(ellipse(hip[0], hip[1], 30, 34, -12), col, OUT)
	if not back:
		s += flat([ellipse(hip[0] + 8, hip[1] - 14, 7, 5, -20)], PLATES)
	return s


def tail(sway: float) -> str:
	tip = (234.0, 134.0 + sway)
	d = "M176 150 Q208 158 %s %s Q%s %s %s %s Q214 204 170 214 Z" % (
		f(tip[0] - 6), f(tip[1] - 4), f(tip[0] + 6), f(tip[1] - 4), f(tip[0] + 2), f(tip[1] + 12))
	return path(d)


def back_plates(sway: float) -> str:
	"""Rounded teal plates along the back and tail (behind the body)."""
	spots = [(150, 118, 20, 18), (174, 128, 34, 17), (194, 144, 52, 15), (210, 148 + sway * 0.6, 64, 12), (224, 142 + sway * 0.9, 74, 9)]
	s = ""
	for x, y, a, r in spots:
		d = "M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(x - r), f(y + r * 0.5), f(x - r * 0.4), f(y - r * 1.3), f(x + r * 0.2), f(y - r * 1.1), f(x + r), f(y - r * 0.6), f(x + r), f(y + r * 0.5))
		s += rotate(outlined(path(d), PLATES, OUT * 0.85), a, x, y)
	return s


def torso(sway: float) -> str:
	s = back_plates(sway)
	s += blob([tail(sway), ellipse(146, 180, 56, 52), ellipse(126, 128, 30, 34, 20)], SKIN, OUT)
	# Belly with soft stripes.
	s += flat([ellipse(122, 186, 34, 40, 8)], BELLY)
	for i, y in enumerate((166, 184, 202)):
		w = 22 - abs(i - 1) * 3
		s += line("M%s %s Q%s %s %s %s" % (f(122 - w + i * 2), f(y), f(122 + i * 2), f(y + 5), f(122 + w + i * 2), f(y)), BELLY_LINE, 3)
	# Spots.
	s += flat([ellipse(176, 162, 9, 6, 10), ellipse(192, 182, 6, 4.5, 20), ellipse(168, 140, 5, 4), ellipse(206, 170 + sway * 0.3, 6, 4, 25)], PLATES)
	return s


def arm(at: Point, ang: float, back: bool = False) -> str:
	"""Comically tiny arm with two rounded claws."""
	col = SKIN_DARK if back else SKIN
	s = '<g transform="translate(%s %s) rotate(%s)">' % (f(at[0]), f(at[1]), f(ang))
	s += outlined(ellipse(-17, 3, 4.5, 3.5, 30), NAIL, 2.6) + outlined(ellipse(-16, 9, 4.5, 3.5, 0), NAIL, 2.6)
	s += outlined(ellipse(-4, 2, 15, 8.5), col, OUT * 0.85)
	s += "</g>"
	return s


# --- head --------------------------------------------------------------------------

def head(*, eyes: str, mouth: str, brows: float) -> str:
	"""Big round head facing left. eyes: normal/squeeze/swirl/happy. mouth: pout/roar/dizzy/smile."""
	s = ""
	# Little crest plates on top of the head.
	for x, y, a, r in ((104, 40, -10, 13), (126, 50, 10, 12)):
		d = "M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(x - r), f(y + r * 0.6), f(x - r * 0.5), f(y - r * 1.3), f(x), f(y - r * 1.2), f(x + r), f(y - r * 0.8), f(x + r), f(y + r * 0.6))
		s += rotate(outlined(path(d), PLATES, OUT * 0.85), a, x, y)
	jaw_drop = 22.0 if mouth == "roar" else 0.0
	shapes = [ellipse(92, 80, 56, 46), ellipse(58, 98, 50, 30, -4)]
	if jaw_drop:
		shapes.append(ellipse(66, 118 + jaw_drop * 0.4, 40, 16 + jaw_drop * 0.3, -2))
	s += blob(shapes, SKIN, OUT)
	# Chin / lower jaw lighter tone.
	s += flat([ellipse(62, 118 + jaw_drop * 0.5, 32, 7 + jaw_drop * 0.25, -3)], BELLY)
	# Head spots.
	s += flat([ellipse(122, 64, 7, 5, 20), ellipse(134, 82, 5, 4), ellipse(112, 48, 4, 3)], PLATES)
	# Nostrils.
	s += flat([ellipse(17, 88, 2.6, 3.6, -20), ellipse(28, 86, 2.4, 3.4, -20)], INK)
	ex1, ex2, ey = 52.0, 92.0, 66.0
	cheek = (108.0, 100.0)
	# Mouth.
	if mouth == "pout":
		s += line("M14 112 Q40 104 70 110 Q84 113 96 108", INK, 4)
		for tx in (30, 52):
			s += outlined(path("M%s 107 L%s 107 Q%s 118 %s 118 Q%s 118 %s 107 Z" % (f(tx - 5), f(tx + 5), f(tx + 4), f(tx), f(tx - 4), f(tx - 5))), WHITE, 2.6)
	elif mouth == "smile":
		s += line("M18 104 Q50 124 92 106", INK, 4)
		s += outlined(path("M44 113 L54 114 Q52 123 47 122 Q43 121 44 113 Z"), WHITE, 2.6)
	elif mouth == "dizzy":
		s += line("M18 108 Q36 100 52 110 Q70 120 92 108", INK, 4)
		s += outlined(path("M56 112 Q62 130 72 126 Q78 122 74 113 Z"), TONGUE, 3)
		s += line("M65 116 L67 124", "#e0566a", 2)
	elif mouth == "roar":
		# Big tantrum mouth: rounded top teeth, tongue. Eyes are shut, so it reads as a shout, not a bite.
		top, bot = 104.0, 104.0 + jaw_drop + 14
		d = "M10 %s Q50 %s 96 %s Q92 %s 60 %s Q24 %s 10 %s Z" % (f(top), f(top - 6), f(top + 2), f(bot - 4), f(bot), f(bot - 6), f(top))
		s += outlined(path(d), MOUTH, 4)
		s += flat([path("M30 %s Q56 %s 84 %s Q78 %s 56 %s Q36 %s 30 %s Z" % (f(bot - 6), f(bot - 22), f(bot - 8), f(bot - 2), f(bot - 1), f(bot - 2), f(bot - 6)))], TONGUE)
		for tx in (26, 44, 62, 80):
			ty = top - 3 + (tx - 10) * 0.02
			s += outlined(path("M%s %s L%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(tx - 5), f(ty), f(tx + 5), f(ty), f(tx + 4), f(ty + 9), f(tx), f(ty + 9), f(tx - 4), f(ty + 9), f(tx - 5), f(ty))), WHITE, 2.4)
		for tx in (36, 60):
			by = bot - 3
			s += outlined(path("M%s %s L%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(tx - 4), f(by + 1), f(tx + 4), f(by), f(tx + 3), f(by - 7), f(tx), f(by - 7), f(tx - 3), f(by - 7), f(tx - 4), f(by + 1))), WHITE, 2.4)
	s += blush(cheek[0], cheek[1], 11 if mouth == "smile" else 9, 6, 0.75 if mouth == "smile" else 0.6)
	# Eyes.
	if eyes == "squeeze":
		s += eye(ex1, ey, 12, 13, "squeeze_r", lw=4.5) + eye(ex2, ey, 12, 13, "squeeze_l", lw=4.5)
		s += brow(ex1 - 14, ey - 20, ex1 + 8, ey - 12, 6.5) + brow(ex2 - 8, ey - 12, ex2 + 14, ey - 20, 6.5)
	elif eyes == "happy":
		s += eye(ex1, ey + 2, 12, 12, "happy", lw=4) + eye(ex2, ey + 2, 12, 12, "happy", lw=4)
	elif eyes == "swirl":
		s += eye(ex2, ey, 16, 19, "swirl", lw=4) + eye(ex1, ey, 15, 18, "swirl", lw=4)
	else:
		s += eye(ex2, ey, 16, 20, "normal", look=(-1, 0.45), lw=4)
		s += eye(ex1, ey + 1, 15, 19, "normal", look=(-1, 0.45), lw=4)
		s += brow(ex1 - 16, ey - 26 - brows * 0.3, ex1 + 10, ey - 19 + brows, 7) + brow(ex2 - 10, ey - 19 + brows, ex2 + 16, ey - 26 - brows * 0.3, 7)
	return s


# --- props ---------------------------------------------------------------------------

def plush(cx: float, cy: float) -> str:
	"""His doudou: a soft blue teddy bear with a yellow heart patch."""
	s = ""
	s += outlined(circle(cx - 16, cy - 40, 8), PLUSH, 4) + outlined(circle(cx + 14, cy - 42, 8), PLUSH, 4)
	s += flat([circle(cx - 16, cy - 40, 3.5), circle(cx + 14, cy - 42, 3.5)], PLUSH_DARK)
	s += blob([ellipse(cx, cy + 8, 20, 22), circle(cx - 1, cy - 24, 20)], PLUSH, 4)
	s += flat([ellipse(cx - 6, cy - 18, 8, 6)], "#d6efff")  # muzzle
	s += flat([circle(cx - 10, cy - 28, 2.8), circle(cx + 4, cy - 29, 2.8), ellipse(cx - 7, cy - 20, 2.6, 2)], INK)
	s += line("M%s %s Q%s %s %s %s" % (f(cx - 11), f(cy - 15), f(cx - 7), f(cy - 12), f(cx - 3), f(cy - 15)), INK, 1.8)
	s += heart(cx + 2, cy + 10, 6, 2.4).replace('fill="#ff5c8a"', 'fill="%s"' % PLUSH_PATCH)
	# Stitches.
	s += line("M%s %s l4 0 M%s %s l4 0" % (f(cx + 10), f(cy - 6), f(cx + 10), f(cy - 2)), PLUSH_DARK, 1.6)
	return s


def sound_arcs(x: float, y: float) -> str:
	s = ""
	for i, r in enumerate((10, 19, 28)):
		a0, a1 = math.radians(150), math.radians(210)
		p0 = (x + math.cos(a0) * r, y + math.sin(a0) * r)
		p1 = (x + math.cos(a1) * r, y + math.sin(a1) * r)
		s += line("M%s %s A%s %s 0 0 0 %s %s" % (f(p0[0]), f(p0[1]), f(r), f(r), f(p1[0]), f(p1[1])), INK, 4.5 - i, 0.7 - i * 0.15)
	return s


def orbit_stars(cx: float, cy: float) -> str:
	s = '<ellipse cx="%s" cy="%s" rx="46" ry="11" fill="none" stroke="%s" stroke-width="2.5" stroke-dasharray="6 7" opacity="0.5"/>' % (f(cx), f(cy), INK)
	for i, (a, r) in enumerate(((200, 11), (300, 9), (60, 12))):
		ar = math.radians(a)
		s += star(cx + math.cos(ar) * 46, cy + math.sin(ar) * 11, r, 2.6)
	return s


# --- frames ----------------------------------------------------------------------------

def frame(
	*,
	bob: float = 0.0,
	sway: float = 0.0,
	head_tilt: float = 0.0,
	body_tilt: float = 0.0,
	back_leg: tuple = ((176, 200), 182, 0.0, 0.0),
	front_leg: tuple = ((142, 206), 112, 0.0, 0.0),
	arm_ang: tuple = (-10.0, 10.0),
	eyes: str = "normal",
	mouth: str = "pout",
	brows: float = 4.0,
	hug: bool = False,
	extras_back: str = "",
	extras_front: str = "",
) -> list[str]:
	upper = torso(sway)
	upper += arm((112, 158), arm_ang[1], back=True)
	upper += rotate(head(eyes=eyes, mouth=mouth, brows=brows), head_tilt, NECK[0], NECK[1])
	if hug:
		# The doudou is snuggled under his chin, in front of the head.
		upper += rotate(squash(plush(78, 192), 78, 216, 1.15, 1.15), -10, 78, 196)
		# Both tiny arms squeeze the doudou.
		upper += arm((106, 184), 20)
	else:
		upper += arm((104, 166), arm_ang[0])
	upper = rotate(translate(upper, 0, bob), body_tilt, 150, GROUND)
	dino = (
		leg(*back_leg[:2], back=True, lift=back_leg[2], ang=back_leg[3])
		+ upper
		+ leg(*front_leg[:2], back=False, lift=front_leg[2], ang=front_leg[3])
	)
	# Shrink a touch around the feet so tilted poses stay inside the canvas.
	return [extras_back, squash(dino, 134, GROUND, 0.93, 0.93), extras_front]


FRAMES: dict[str, dict] = {}
FRAMES["idle"] = dict(brows=5.0)
FRAMES["walk_1"] = dict(
	bob=0.0, sway=-6.0, head_tilt=-2.0,
	back_leg=((178, 200), 210, 0.0, 0.0),
	front_leg=((140, 206), 86, 0.0, 0.0),
	arm_ang=(-25.0, 15.0),
)
FRAMES["walk_2"] = dict(
	bob=-6.0, sway=6.0, head_tilt=2.0,
	back_leg=((178, 200), 128, 14.0, -8.0),
	front_leg=((140, 206), 158, 0.0, 0.0),
	arm_ang=(5.0, -10.0),
	extras_front=puff(28, 240, 0.9) + puff(214, 242, 0.7),
)
FRAMES["roar"] = dict(
	bob=-4.0, head_tilt=12.0, body_tilt=3.0, eyes="squeeze", mouth="roar", sway=-10.0,
	arm_ang=(-40.0, -30.0),
	extras_front=sound_arcs(28, 96) + puff(30, 26, 1.0) + puff(190, 24, 0.8),
)
FRAMES["dizzy"] = dict(
	head_tilt=6.0, body_tilt=3.0, eyes="swirl", mouth="dizzy", sway=8.0,
	back_leg=((178, 200), 196, 0.0, 0.0),
	front_leg=((140, 206), 124, 0.0, 0.0),
	arm_ang=(30.0, 25.0),
	extras_front=orbit_stars(104, 24),
)
FRAMES["hug"] = dict(
	head_tilt=-4.0, eyes="happy", mouth="smile", hug=True, sway=-4.0,
	extras_front=heart(26, 46, 9, 3) + heart(166, 28, 12, 3) + heart(204, 70, 7, 2.6),
)


def build() -> dict[str, str]:
	return {name: document(SIZE, "T-Rex boss", "tools/trex_svg.py", frame(**params)) for name, params in FRAMES.items()}


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/trex"
	write_frames(out, build())


if __name__ == "__main__":
	main()
