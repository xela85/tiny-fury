#!/usr/bin/env python3
"""Writes the Krakoukass's SVG frames into assets/sprites/enemies/krakoukass/.

The Krakoukass is a made-up cloud critter (original design for Tiny Fury): a round
lavender fluff-ball with a huge banana beak, odd googly eyes, a springy feather tuft,
tiny flapping wings, a rainbow tail and skinny legs in striped socks. It bounces
in the sky shouting "KRA-KOU-KASS!". Canvas 64x64, body centred, facing LEFT.

Usage: python3 tools/krakoukass_svg.py [out_dir]
then: python3 tools/paint/svg_lines.py ... && python3 tools/paint/svg_volume.py ...
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dino_svg_common import (  # noqa: E402
	INK, MOUTH, TONGUE, blob, blush, document, ellipse, eye, f, flat, line,
	outlined, path, puff, squash, star, translate, write_frames,
)

SIZE = 64
OUT = 2.4

FLUFF = "#b48cff"
FLUFF_LIGHT = "#e3d2ff"
BELLY = "#ffc2e2"
BEAK = "#ffc93a"
BEAK_DARK = "#ff9a2e"
WING = "#7fd8ff"
TUFT = ["#ff6fa8", "#ffd23a", "#5fe0a0"]
RAINBOW = ["#ff6b6b", "#ffb347", "#ffe14d", "#6fdc8c", "#6cb8ff"]
SOCK = "#ffffff"
SOCK_STRIPE = "#ff6fa8"
LEG = "#ffa23a"


def fluff_ball(cx: float, cy: float, r: float) -> list[str]:
	"""A cloud-like round body: a circle with puffy bumps all around."""
	import math
	shapes = [ellipse(cx, cy, r, r * 0.92)]
	for i in range(9):
		a = math.radians(i * 40 + 10)
		shapes.append(ellipse(cx + math.cos(a) * r * 0.86, cy + math.sin(a) * r * 0.8, r * 0.34, r * 0.32))
	return shapes


def critter(*, wing: float, cry: bool, bob: float, tuft: float, eyes: str = "normal", legs: float = 0.0) -> str:
	s = ""
	cx, cy = 34.0, 32.0
	# Rainbow tail fan behind (right side).
	for i, col in enumerate(RAINBOW):
		a = -30 + i * 15
		s += '<g transform="rotate(%s %s %s)">%s</g>' % (f(a + tuft * 0.5), f(cx + 10), f(cy + 2), outlined(
			path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(cx + 10), f(cy + 1), f(cx + 20), f(cy - 3), f(cx + 25), f(cy + 2),
				f(cx + 20), f(cy + 5), f(cx + 10), f(cy + 3))), col, 1.4))
	# Skinny legs with striped socks, dangling.
	for x, sw in ((29, legs), (37, -legs)):
		foot = (x + sw - 1, 56)
		s += line("M%s 44 Q%s 50 %s %s" % (f(x), f(x + sw * 0.5), f(foot[0]), f(foot[1] - 3)), INK, 3.2)
		s += line("M%s 44 Q%s 50 %s %s" % (f(x), f(x + sw * 0.5), f(foot[0]), f(foot[1] - 3)), LEG, 1.8)
		s += outlined(path("M%s %s L%s %s L%s %s Q%s %s %s %s Z" % (
			f(foot[0] - 1.8), f(foot[1] - 5), f(foot[0] + 1.8), f(foot[1] - 5), f(foot[0] + 1.8), f(foot[1]),
			f(foot[0] - 2), f(foot[1] + 2.6), f(foot[0] - 4.5), f(foot[1] + 0.6))), SOCK, 1.1)
		s += line("M%s %s L%s %s" % (f(foot[0] - 1.8), f(foot[1] - 2.6), f(foot[0] + 1.8), f(foot[1] - 2.6)), SOCK_STRIPE, 1.4)
	# Back wing (far side).
	s += '<g transform="rotate(%s %s %s)">%s</g>' % (f(-wing), f(cx + 6), f(cy - 4), outlined(
		path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(cx + 6), f(cy - 4), f(cx + 10), f(cy - 18), f(cx + 18), f(cy - 16),
			f(cx + 14), f(cy - 8), f(cx + 6), f(cy - 4))), "#5fbfea", OUT * 0.7))
	# Springy feather tuft on top.
	for i, col in enumerate(TUFT):
		x0 = cx - 4 + i * 4
		tip = (x0 - 4 + i * 4 + tuft, cy - 25 + abs(i - 1) * 3)
		s += line("M%s %s Q%s %s %s %s" % (f(x0), f(cy - 12), f(x0 - 3 + tuft * 0.5), f(cy - 19), f(tip[0]), f(tip[1])), INK, 2.8)
		s += line("M%s %s Q%s %s %s %s" % (f(x0), f(cy - 12), f(x0 - 3 + tuft * 0.5), f(cy - 19), f(tip[0]), f(tip[1])), col, 1.4)
		s += outlined(ellipse(tip[0], tip[1], 2.6, 2.2), col, 1.0)
	# Fluffy body.
	s += blob(fluff_ball(cx, cy, 13), FLUFF, OUT)
	s += flat([ellipse(cx + 1, cy + 6, 8, 6.5)], BELLY)
	s += flat([ellipse(cx + 5, cy - 7, 4.5, 2.6, 20)], FLUFF_LIGHT, 0.8)
	# Big banana beak pointing left.
	if cry:
		s += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(cx - 8), f(cy - 3), f(cx - 20), f(cy - 9), f(cx - 27), f(cy - 4),
			f(cx - 18), f(cy - 2), f(cx - 8), f(cy + 0.5))), BEAK, 1.4)
		s += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(cx - 8), f(cy + 2), f(cx - 18), f(cy + 4), f(cx - 23), f(cy + 11),
			f(cx - 15), f(cy + 7), f(cx - 8), f(cy + 5))), BEAK_DARK, 1.4)
		s += flat([path("M%s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(cx - 9), f(cy + 0.5), f(cx - 18), f(cy - 1), f(cx - 21), f(cy + 6),
			f(cx - 15), f(cy + 4), f(cx - 9), f(cy + 2)))], MOUTH)
		s += flat([ellipse(cx - 14, cy + 3.5, 2.6, 1.3, 20)], TONGUE)
	else:
		s += outlined(path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
			f(cx - 8), f(cy - 3), f(cx - 19), f(cy - 7), f(cx - 26), f(cy + 2), f(cx - 21), f(cy + 0), f(cx - 15), f(cy + 3),
			f(cx - 10), f(cy + 4.5), f(cx - 8), f(cy + 3))), BEAK, 1.4)
		s += line("M%s %s Q%s %s %s %s" % (f(cx - 9), f(cy + 0.5), f(cx - 16), f(cy - 0.5), f(cx - 23), f(cy + 1.2)), BEAK_DARK, 1.2)
	# Odd googly eyes: one big, one small.
	if eyes == "squeeze":
		s += eye(cx - 6, cy - 6, 3.8, 4.2, "squeeze_r", lw=1.4) + eye(cx + 2.5, cy - 7, 3.0, 3.4, "squeeze_l", lw=1.4)
	else:
		s += eye(cx + 2.5, cy - 7.5, 3.2, 3.6, "normal", look=(-0.6, -0.4), lw=1.2)
		s += eye(cx - 5.5, cy - 6.5, 4.6, 5.0, "wide" if cry else "normal", look=(-1, 0.6), lw=1.3)
	s += blush(cx - 1, cy - 1, 2.4, 1.4) + blush(cx + 8, cy - 2, 2.0, 1.2)
	# Tiny front wing (on the body's side, behind the eyes).
	s += '<g transform="translate(5 7) rotate(%s %s %s)">%s</g>' % (f(wing), f(cx + 2), f(cy + 2), outlined(
		path("M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (f(cx + 2), f(cy + 2), f(cx + 5), f(cy - 10), f(cx + 15), f(cy - 9),
			f(cx + 12), f(cy - 4), f(cx + 13), f(cy + 1), f(cx + 8), f(cy + 5), f(cx + 2), f(cy + 2))), WING, OUT * 0.7))
	return translate(s, 0, bob)


def build() -> dict[str, str]:
	gen = "tools/krakoukass_svg.py"
	name = "krakoukass"
	frames = {
		"fly_1": document(SIZE, name, gen, [critter(wing=-25, cry=False, bob=-1.0, tuft=-1.5, legs=-1.0)]),
		"fly_2": document(SIZE, name, gen, [critter(wing=30, cry=False, bob=1.0, tuft=1.5, legs=1.0)]),
		"cry": document(SIZE, name, gen, [critter(wing=-35, cry=True, bob=-1.5, tuft=3.0, legs=-2.0),
			line("M5 14 L2 10", INK, 1.3, 0.7) + line("M10 11 L9 6", INK, 1.3, 0.7) + line("M2 21 L-1 20", INK, 1.3, 0.7)]),
	}
	flat_one = squash(critter(wing=60, cry=True, bob=0.0, tuft=0.0, eyes="squeeze"), 32, 50, 1.15, 0.55)
	extras = star(14, 20, 3.4) + star(32, 12, 2.8) + star(50, 20, 3.4) + puff(6, 50, 0.4) + puff(58, 50, 0.4)
	frames["squashed"] = document(SIZE, name, gen, [flat_one, extras])
	return frames


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/krakoukass"
	write_frames(out, build())


if __name__ == "__main__":
	main()
