#!/usr/bin/env python3
"""Writes the ice boss, the Ice Mammoth (idle, walk_1, walk_2, roar, dizzy, hug), as SVG
into assets/sprites/enemies/glacier/. Facing LEFT, feet on y=252 of a 256 canvas.

Its own silhouette (no T-Rex rig): a round woolly mammoth with big floppy ears, a trunk, two cream
tusks, a bobble hat and a red scarf. Kind: big eyes, never scary. Then run the painted passes:
  python3 tools/paint/svg_lines.py assets/sprites/enemies/glacier/*.svg
  python3 tools/paint/svg_volume.py assets/sprites/enemies/glacier/*.svg

Usage: python3 tools/glacier_svg.py [out_dir]
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import trex_svg as t  # noqa: E402  (reused for the doudou and the cartoon effects)
from dino_svg_common import (  # noqa: E402
	INK, MOUTH, TONGUE, WHITE, blob, blush, brow, circle, document, ellipse, eye, f, flat, line,
	outlined, path, puff, rotate, squash, translate, write_frames,
)

SIZE = 256
GROUND = 252.0
OUT = 4.5
FUR = "#a8d6f5"
FUR_DARK = "#6fa9dd"
FUR_LIGHT = "#e4f5ff"
TUSK = "#fff4d6"
HAT = "#e8523f"
NECK = (112.0, 146.0)


def tufts(cx: float, cy: float, rx: float, ry: float, n: int, a0: float, a1: float, r: float) -> list[str]:
	import math
	out = []
	for i in range(n):
		a = math.radians(a0 + (a1 - a0) * i / (n - 1))
		out.append(circle(cx + math.cos(a) * rx, cy + math.sin(a) * ry, r))
	return out


def leg(x: float, back: bool, lift: float = 0.0) -> str:
	col = FUR_DARK if back else FUR
	top = 190.0
	bottom = GROUND - lift
	s = blob([path("M%s %s L%s %s Q%s %s %s %s L%s %s Z" % (
		f(x - 21), f(top), f(x + 21), f(top), f(x + 26), f(bottom - 6), f(x), f(bottom), f(x - 26), f(bottom - 6)))], col, OUT)
	s += blob([ellipse(x, bottom - 4, 27, 11)], col, OUT)
	for tx in (-13, 0, 13):
		s += outlined(ellipse(x + tx - 2, bottom - 4, 5, 4.5), TUSK, 2.5)
	return s


def torso(sway: float) -> str:
	shapes = [ellipse(150, 168, 84, 66)] + tufts(150, 168, 84, 66, 9, 90, 200, 13)
	s = blob(shapes, FUR, OUT)
	s += flat([ellipse(142, 200, 56, 26)], FUR_LIGHT, 0.7)
	for x, y in ((170, 130), (196, 150), (206, 178), (120, 128)):
		s += line("M%s %s q4 -8 8 0 q4 -8 8 0" % (f(x), f(y)), FUR_DARK, 3)
	# Little tail tuft on the right.
	s += blob([ellipse(236, 168 + sway * 0.3, 11, 15, 20)], FUR_DARK, 3.5)
	# Red scarf.
	s += outlined(ellipse(112, 150, 26, 12, 24), HAT, 3.2)
	s += outlined(ellipse(120, 168, 8, 16, 12), HAT, 3)
	return s


def ear(rot: float) -> str:
	return rotate(blob([ellipse(100, 112, 23, 32)], FUR_DARK, 3.6) + flat([ellipse(100, 114, 12, 20)], "#ffb3c4", 0.8), rot, 100, 92)


def tusks() -> str:
	d = "M62 168 Q28 186 22 150 Q20 142 28 146 Q34 172 66 158 Z"
	return rotate(outlined(path(d), TUSK, 3.2), 0, 62, 168)


def trunk(pose: str) -> str:
	a = (64, 144)
	if pose == "roar":
		b, c = (10, 122), (26, 66)
	elif pose == "dizzy":
		b, c = (22, 196), (38, 238)
	elif pose == "hug":
		b, c = (30, 196), (74, 206)
	elif pose == "walk":
		b, c = (24, 170), (34, 218)
	else:
		b, c = (22, 176), (40, 226)
	d = "M%s %s Q%s %s %s %s" % (f(a[0]), f(a[1]), f(b[0]), f(b[1]), f(c[0]), f(c[1]))
	s = line(d, INK, 34 + OUT * 0) + line(d, FUR, 26)
	# Trunk wrinkles and a pink tip.
	s += flat([circle(c[0], c[1], 13)], "#ffb3c4", 0.0)
	s += blob([circle(c[0], c[1], 12)], "#ffb3c4", 3.4)
	return s


def head(eyes: str = "normal", mouth: str = "pout", brows: float = 4.0, pose: str = "idle") -> str:
	s = ear(0)
	s += blob([circle(82, 124, 48)] + tufts(82, 124, 44, 44, 6, 190, 300, 11), FUR, OUT)
	s += flat([ellipse(70, 148, 30, 16)], FUR_LIGHT, 0.7)
	s += tusks()
	s += trunk(pose)
	# Eyes (3/4 view: two big eyes).
	kinds = {"normal": ("normal", "normal"), "squeeze": ("squeeze_l", "squeeze_l"), "swirl": ("swirl", "swirl"), "happy": ("happy", "happy")}
	k1, k2 = kinds[eyes]
	s += eye(64, 118, 11, 13, k1)
	s += eye(94, 116, 10, 12, k2)
	if eyes == "normal":
		s += brow(50, 102, 76, 110, brows) + brow(106, 102, 84, 110, brows)
	s += blush(54, 138, 9, 5.5) + blush(104, 136, 9, 5.5)
	# Mouth under the trunk base.
	if mouth == "roar":
		s += outlined(ellipse(92, 148, 15, 12), MOUTH, 2.6) + flat([ellipse(92, 154, 9, 5)], TONGUE)
	elif mouth == "smile":
		s += line("M80 146 Q92 158 104 146", INK, 3)
	elif mouth == "dizzy":
		s += line("M80 150 Q86 144 92 150 Q98 156 104 150", INK, 3)
	else:
		s += line("M82 152 Q92 146 102 153", INK, 3.2)
	# Bobble hat.
	hat = outlined(path("M44 96 Q80 52 122 92 Q84 78 44 96 Z"), HAT, 3.2)
	hat += outlined(circle(82, 56, 9), WHITE, 2.8)
	return s + hat


def frame(*, bob=0.0, sway=0.0, head_tilt=0.0, eyes="normal", mouth="pout", brows=4.0, pose="idle",
		hug=False, lifts=(0.0, 0.0, 0.0, 0.0), extras_front="") -> list[str]:
	upper = torso(sway) + rotate(head(eyes, mouth, brows, pose), head_tilt, NECK[0], NECK[1])
	if hug:
		upper += rotate(squash(t.plush(84, 214), 84, 236, 1.2, 1.2), -8, 84, 214)
	upper = translate(upper, 0, bob)
	body = leg(190, True, lifts[0]) + leg(100, True, lifts[1]) + upper + leg(168, False, lifts[2]) + leg(126, False, lifts[3])
	return [squash(body, 128, GROUND, 0.9, 0.9), extras_front]


FRAMES: dict[str, dict] = {
	"idle": dict(brows=5.0),
	"walk_1": dict(sway=-6.0, head_tilt=-2.0, pose="walk", lifts=(0, 12, 12, 0)),
	"walk_2": dict(bob=-5.0, sway=6.0, head_tilt=2.0, pose="walk", lifts=(12, 0, 0, 12),
		extras_front=puff(40, 244, 0.9) + puff(214, 246, 0.7)),
	"roar": dict(bob=-4.0, head_tilt=10.0, eyes="squeeze", mouth="roar", pose="roar",
		extras_front=t.sound_arcs(20, 60) + puff(30, 24, 1.0) + puff(190, 24, 0.8)),
	"dizzy": dict(head_tilt=6.0, eyes="swirl", mouth="dizzy", pose="dizzy", extras_front=t.orbit_stars(80, 30)),
	"hug": dict(head_tilt=-4.0, eyes="happy", mouth="smile", pose="hug", hug=True,
		extras_front=t.heart(26, 60, 9, 3) + t.heart(150, 30, 12, 3) + t.heart(204, 70, 7, 2.6)),
}


def build() -> dict[str, str]:
	return {name: document(SIZE, "Ice mammoth boss", "tools/glacier_svg.py", frame(**params)) for name, params in FRAMES.items()}


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/enemies/glacier"
	write_frames(out, build())


if __name__ == "__main__":
	main()
