#!/usr/bin/env python3
"""Writes the beach bodybuilder's SVG frames into assets/sprites/enemies/bodybuilder/.

A big, friendly show-off: huge arms, tiny legs, a little head with a quiff and a
bushy moustache, striped swim shorts. He walks proudly and stops to flex.
Canvas 64x64, feet on the bottom edge, facing LEFT. Silly, never scary.

Usage: python3 tools/bodybuilder_svg.py [out_dir]
then: python3 tools/paint/svg_lines.py ... && python3 tools/paint/svg_volume.py ...
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dino_svg_common import (  # noqa: E402
	INK, WHITE, Point, blob, blush, circle, document, ellipse, eye, f, flat, limb, line,
	heart, outlined, path, puff, squash, star, translate, write_frames,
)

SIZE = 64
GROUND = 62.0
OUT = 2.6

SKIN = "#f5a66c"
SKIN_DARK = "#df8752"
SKIN_LIGHT = "#ffd0a4"
HAIR = "#8a4f2a"
SHORTS = "#2ec4d6"
STRIPE = "#fff6d6"
BAND = "#ff4f7b"
# Champion (beach boss) palette.
CHAMP_SHORTS = "#8a5cff"
CHAMP_BAND = "#ff9a2e"
GOLD = "#ffc93a"
GOLD_LIGHT = "#fff0a0"
SANDAL = "#ffcf3a"


def legs(step: int) -> str:
	"""Two short legs with yellow flip-flops. step 0/1 alternates the stride."""
	s = ""
	pairs = [((36, 48), (38, 55), (39 + (2 if step else -1), 60), SKIN_DARK),
		((27, 48), (26, 55), (26 - (2 if step else -1), 60), SKIN)]
	for hip, knee, ankle, col in pairs:
		s += limb(hip, knee, ankle, col, 5.5, OUT * 0.7)
		s += outlined(ellipse(ankle[0] - 1.5, 61.2, 4.6, 1.6), SANDAL, OUT * 0.7)
	return s


def torso(bob: float, eyes: str, champion: bool = False) -> str:
	"""V-shaped torso, pecs and abs, striped shorts, little head."""
	s = ""
	# Shorts.
	s += outlined(path("M20 41 Q31 39 43 41 L44 49 Q39 51 33 49 L31 47 L29 49 Q23 51 19 49 Z"), CHAMP_SHORTS if champion else SHORTS, OUT * 0.8)
	s += flat([path("M21 44 Q31 42.5 42.5 44 L42.7 45.6 Q31 44 21 45.6 Z")], STRIPE)
	# Torso: wide shoulders, narrow waist.
	chest = path("M11 24 Q12 17 22 16.5 L40 16.5 Q51 17 51 24 Q50 32 42 37 Q40 42 31 42 Q22 42 20 37 Q12 32 11 24 Z")
	s += blob([chest], SKIN, OUT)
	# Pecs, belly button and a 2x3 tablet of abs (thin free lines).
	s += line("M16 27 Q23 31 30 27", INK, 1.2, 0.7) + line("M32 27 Q39 31 46 27", INK, 1.2, 0.7)
	for row in range(3):
		y = 31 + row * 3.4
		s += line("M%s %s Q31 %s %s %s" % (f(26.5 + row * 0.4), f(y), f(y + 1.6), f(35.5 - row * 0.4), f(y)), INK, 1.0, 0.55)
	s += line("M31 30 L31 40", INK, 1.0, 0.5)
	s += flat([ellipse(19, 21.5, 4.5, 2.2, -15), ellipse(43, 21.5, 4.5, 2.2, 15)], SKIN_LIGHT, 0.8)
	# Thick neck and a small head (that's the joke).
	if champion:
		# Golden champion belt with a big star buckle.
		s += outlined(path("M19.5 37.5 Q31 40 42.5 37.5 L43 41.5 Q31 44 19 41.5 Z"), GOLD, OUT * 0.6)
		s += outlined(ellipse(31, 40.2, 4.2, 3.0), GOLD_LIGHT, OUT * 0.5)
		s += star(31, 40.2, 2.2, 0.8)
	s += outlined(path("M25 18 Q25 12 31 12 Q37 12 37 18 Z"), SKIN, OUT * 0.8)
	hx, hy = 30.0, 10.6
	s += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(hx - 4), f(hy - 3.5), f(hx - 9), f(hy - 9), f(hx - 2), f(hy - 8.6), f(hx + 4), f(hy - 9.6),
		f(hx + 6.5), f(hy - 3.5), f(hx + 1), f(hy - 6), f(hx - 4), f(hy - 3.5))), HAIR, OUT * 0.7)  # quiff behind
	s += outlined(ellipse(hx, hy, 6.4, 6.2), SKIN, OUT * 0.8)
	s += outlined(path("M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" % (
		f(hx - 6.6), f(hy - 2.4), f(hx), f(hy - 4.6), f(hx + 6.6), f(hy - 2.4), f(hx + 6.4), f(hy - 0.6),
		f(hx), f(hy - 2.8), f(hx - 6.4), f(hy - 0.6))), CHAMP_BAND if champion else BAND, OUT * 0.6)  # headband
	s += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(hx - 7.5), f(hy - 5), f(hx - 2), f(hy - 11.5), f(hx + 4), f(hy - 6.5), f(hx - 1), f(hy - 7),
		f(hx - 7.5), f(hy - 5))), HAIR, OUT * 0.6)  # quiff front curl
	if eyes in ("happy", "swirl"):
		s += eye(hx - 3.6, hy + 0.8, 1.6, 1.4 if eyes == "happy" else 1.6, eyes, lw=1.3 if eyes == "happy" else 0.9)
		s += eye(hx + 1.6, hy + 0.8, 1.6, 1.4 if eyes == "happy" else 1.6, eyes, lw=1.3 if eyes == "happy" else 0.9)
	else:
		s += eye(hx - 3.6, hy + 0.6, 1.5, 1.8, "normal", look=(-1, 0.2), lw=1.1)
		s += eye(hx + 1.4, hy + 0.6, 1.5, 1.8, "normal", look=(-1, 0.2), lw=1.1)
	s += blush(hx - 5.2, hy + 3.4, 1.6, 1.0) + blush(hx + 3.8, hy + 3.4, 1.6, 1.0)
	# Big grin and a bushy moustache.
	s += outlined(path("M%s %s Q%s %s %s %s Z" % (f(hx - 4.4), f(hy + 4.0), f(hx - 1.2), f(hy + 8.4), f(hx + 2.2), f(hy + 4.0))), WHITE, 0.9)
	s += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(hx - 6), f(hy + 4.2), f(hx - 4), f(hy + 1.6), f(hx - 1.2), f(hy + 3.0), f(hx + 1.6), f(hy + 1.6),
		f(hx + 3.6), f(hy + 4.2), f(hx + 1), f(hy + 3.6), f(hx - 1.2), f(hy + 4.4), f(hx - 3.4), f(hy + 3.6),
		f(hx - 6), f(hy + 4.2))), HAIR, 0.9)
	return translate(s, 0, bob)


def arm_down(shoulder: Point, swing: float, back: bool) -> str:
	"""Arm hanging along the body, elbows out: huge biceps, round fist."""
	col = SKIN_DARK if back else SKIN
	sx, sy = shoulder
	side = 1 if sx > 31 else -1
	elbow = (sx + side * 4, sy + 9)
	fist = (sx + side * 2 + swing, sy + 17)
	s = limb((sx, sy), elbow, fist, col, 6.0, OUT * 0.7)
	s += outlined(ellipse(sx + side * 2.2, sy + 4.5, 4.6, 6.2, side * -12), col, OUT * 0.8)  # biceps
	s += outlined(circle(fist[0], fist[1], 3.6), col, OUT * 0.8)
	return s


def arm_flex(shoulder: Point, back: bool) -> str:
	"""Double-biceps pose: forearm up, fist at head height, giant bulging muscle."""
	col = SKIN_DARK if back else SKIN
	sx, sy = shoulder
	side = 1 if sx > 31 else -1
	elbow = (sx + side * 9, sy + 1)
	fist = (sx + side * 7, sy - 12)
	s = limb((sx, sy), elbow, fist, col, 6.0, OUT * 0.7)
	s += outlined(ellipse(sx + side * 5, sy - 2.5, 5.6, 4.6, side * 20), col, OUT * 0.8)  # biceps peak
	s += flat([ellipse(sx + side * 4.4, sy - 4.4, 2.6, 1.4, side * 20)], SKIN_LIGHT, 0.8)
	s += outlined(circle(fist[0], fist[1], 3.8), col, OUT * 0.8)
	return s


def arm_hug(shoulder: Point, back: bool) -> str:
	"""Arms folded in front of the chest, hugging something."""
	col = SKIN_DARK if back else SKIN
	sx, sy = shoulder
	side = 1 if sx > 31 else -1
	elbow = (sx + side * 2, sy + 12)
	fist = (31 - side * 5, sy + 9)
	s = limb((sx, sy), elbow, fist, col, 6.0, OUT * 0.7)
	s += outlined(ellipse(sx + side * 1.5, sy + 4.5, 4.4, 5.6, side * -12), col, OUT * 0.8)
	s += outlined(circle(fist[0], fist[1], 3.4), col, OUT * 0.8)
	return s


def plush_dumbbell(x: float, y: float) -> str:
	"""His doudou: a soft pink plush dumbbell with a happy face."""
	s = outlined(path("M%s %s L%s %s L%s %s L%s %s Z" % (f(x - 6), f(y - 1.4), f(x + 6), f(y - 1.4), f(x + 6), f(y + 1.4), f(x - 6), f(y + 1.4))), "#ffd0e4", 0.9)
	for dx in (-8, 8):
		s += outlined(ellipse(x + dx, y, 3.4, 5.2), "#ff8fbf", 1.0)
	s += eye(x - 8.8, y - 1, 0.9, 0.8, "happy", lw=0.8) + eye(x - 7, y - 1, 0.9, 0.8, "happy", lw=0.8)
	return s


def frame(*, step: int = 0, bob: float = 0.0, swing: float = 0.0, flex: bool = False, extras: str = "",
		eyes: str = "", champion: bool = False, hug: bool = False) -> list[str]:
	eyes = eyes or ("happy" if flex or hug else "normal")
	if hug:
		back_arm = translate(arm_hug((47, 22), True), 0, bob)
		front_arm = translate(plush_dumbbell(31, 29 + bob) + arm_hug((15, 22), False), 0, bob)
	elif flex:
		back_arm = translate(arm_flex((47, 22), True), 0, bob)
		front_arm = translate(arm_flex((15, 22), False), 0, bob)
	else:
		back_arm = translate(arm_down((47, 22), -swing, True), 0, bob)
		front_arm = translate(arm_down((15, 22), swing, False), 0, bob)
	return [back_arm, legs(step), torso(bob, eyes, champion), front_arm, extras]


def build() -> dict[str, str]:
	gen = "tools/bodybuilder_svg.py"
	name = "beach bodybuilder"
	frames = {
		"walk_1": document(SIZE, name, gen, frame(step=0, bob=0.0, swing=-1.5)),
		"walk_2": document(SIZE, name, gen, frame(step=1, bob=-1.2, swing=1.5,
			extras=line("M55 59 L61 59", INK, 1.4, 0.5) + line("M56 55 L61 54", INK, 1.4, 0.5))),
		"flex": document(SIZE, name, gen, frame(flex=True, bob=-0.6,
			extras=star(4, 8, 2.8, 1.2) + star(59, 6, 2.4, 1.2) + star(57, 30, 2.0, 1.1))),
	}
	flat_guy = squash("".join(frame(step=0)), 31, GROUND, 1.08, 0.5)
	extras = star(14, 24, 3.6) + star(32, 18, 2.8) + star(50, 24, 3.6) + puff(6, 56, 0.45) + puff(58, 56, 0.45)
	frames["squashed"] = document(SIZE, name, gen, [flat_guy, extras])
	return frames


def build_boss() -> dict[str, str]:
	"""The beach boss: the same rig, champion outfit, rendered 4x bigger (256 px)."""
	gen = "tools/bodybuilder_svg.py (boss)"
	name = "bodybuilder champion boss"
	poses = {
		"idle": dict(step=0, swing=0.0),
		"walk_1": dict(step=0, swing=-1.5),
		"walk_2": dict(step=1, bob=-1.2, swing=1.5),
		"roar": dict(flex=True, bob=-0.6, extras=star(4, 8, 2.8, 1.2) + star(59, 6, 2.4, 1.2) + star(57, 30, 2.0, 1.1)),
		"dizzy": dict(eyes="swirl", extras=star(14, 2.5, 2.4, 1.0) + star(30, 1.5, 2.0, 1.0) + star(46, 2.5, 2.4, 1.0)),
		"hug": dict(hug=True, extras=heart(50, 6, 2.6, 1.0) + heart(10, 10, 2.0, 1.0)),
	}
	out = {}
	for pose, params in poses.items():
		svg = document(SIZE, name, gen, frame(champion=True, **params))
		out[pose] = svg.replace('width="64" height="64"', 'width="256" height="256"', 1)
	return out


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/bodybuilder"
	write_frames(out, build())
	boss_out = out.parent / "bodybuilder_boss"
	write_frames(boss_out, build_boss())


if __name__ == "__main__":
	main()
