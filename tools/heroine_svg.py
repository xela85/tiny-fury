#!/usr/bin/env python3
"""Writes the heroine's SVG frames into assets/sprites/heroine/.

The frames share one hand-tuned rig (head, hair, dress, limbs) so the
character stays consistent from frame to frame; each pose only changes a few
numbers. The output SVGs are plain, readable files that can also be edited by
hand. Canvas: 96x96, feet at the bottom centre, facing right.

Usage: python3 tools/heroine_svg.py [out_dir]
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

INK = "#2b1a12"
SKIN = "#ffd2ad"
SKIN_SHADE = "#f0b48c"
HAIR = "#e8392b"
HAIR_LIGHT = "#ff7a4d"
DRESS = "#8e44d6"
DRESS_DARK = "#6a2bb0"
DRESS_LIGHT = "#b27bf0"
SHOE = "#2fc4c9"
SHOE_DARK = "#1d969b"
SOLE = "#ffffff"
BOLT = "#ffd23f"
BLUSH = "#ff8f8f"
STEAM = "#ffffff"
SPARK = "#ffe14d"
IRIS = "#3f9a66"
IRIS_DARK = "#1f5e3c"
HAIR_DARK = "#a8202a"
COLLAR = "#fff6ea"
FRECKLE = "#e0926c"

OUT = 4.0  # main outline width
HIP = (48.0, 72.0)


def f(v: float) -> str:
	return ("%.1f" % v).rstrip("0").rstrip(".")


def pts(points: list[tuple[float, float]]) -> str:
	return " ".join("%s,%s" % (f(x), f(y)) for x, y in points)


def limb(a: tuple[float, float], b: tuple[float, float], c: tuple[float, float], color: str, width: float) -> str:
	"""A bendy limb drawn as a dark wide stroke under a coloured one."""
	d = "M%s %s Q%s %s %s %s" % (f(a[0]), f(a[1]), f(b[0]), f(b[1]), f(c[0]), f(c[1]))
	return (
		'<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round"/>'
		'<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round"/>'
		% (d, INK, f(width + OUT * 1.5), d, color, f(width))
	)


def leg(hip: tuple[float, float], knee: tuple[float, float], foot: tuple[float, float], shoe_angle: float, back: bool) -> str:
	skin = SKIN_SHADE if back else SKIN
	shoe = SHOE_DARK if back else SHOE
	s = limb(hip, knee, foot, skin, 5.5)
	# Sneaker: rounded toe pointing right, white sole, a lace stripe.
	s += (
		'<g transform="translate(%s %s) rotate(%s)">'
		'<path d="M-6 -4 Q-6 -9 0 -9 Q6 -9 9 -4 Q12 -3 12 1 L12 2 L-7 2 Z" fill="%s" stroke="%s" stroke-width="3" stroke-linejoin="round"/>'
		'<path d="M-7 1 L12 1" stroke="%s" stroke-width="3" stroke-linecap="round"/>'
		'<path d="M-7 1 L12 1" stroke="%s" stroke-width="1.4" stroke-linecap="round"/>'
		'<path d="M1 -8 L4 -4" stroke="%s" stroke-width="1.6" stroke-linecap="round"/>'
		"</g>"
	) % (f(foot[0]), f(foot[1]), f(shoe_angle), shoe, INK, INK, SOLE, SOLE)
	return s


def arm(shoulder: tuple[float, float], elbow: tuple[float, float], hand: tuple[float, float], back: bool) -> str:
	skin = SKIN_SHADE if back else SKIN
	s = limb(shoulder, elbow, hand, skin, 5.0)
	s += '<circle cx="%s" cy="%s" r="4.6" fill="%s" stroke="%s" stroke-width="3"/>' % (f(hand[0]), f(hand[1]), skin, INK)
	return s


def sleeve(cx: float, cy: float, back: bool) -> str:
	return '<circle cx="%s" cy="%s" r="5" fill="%s" stroke="%s" stroke-width="3"/>' % (
		f(cx), f(cy), DRESS_DARK if back else DRESS, INK)


def dress(flare: float, hem_wave: float) -> str:
	"""Purple dress with a lightning-bolt badge. flare widens the skirt."""
	top_l, top_r = 39.0, 57.0
	bot_y = 75.0
	bl, br = 29.0 - flare, 67.0 + flare
	# Scalloped hem.
	hem = []
	n = 4
	for i in range(n):
		x0 = br - (br - bl) * i / n
		x1 = br - (br - bl) * (i + 1) / n
		hem.append("Q%s %s %s %s" % (f((x0 + x1) / 2), f(bot_y + 4 + hem_wave * (1 if i % 2 else -1)), f(x1), f(bot_y)))
	d = "M%s 50 Q48 47 %s 50 Q%s 62 %s %s %s Q%s 62 %s 50 Z" % (
		f(top_l), f(top_r), f(top_r + 3), f(br), f(bot_y), " ".join(hem), f(top_l - 3), f(top_l))
	s = '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (d, DRESS, INK, f(OUT))
	# Soft shading on the back side of the skirt.
	s += '<path d="M%s 54 Q%s 64 %s 73" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round" opacity="0.8"/>' % (
		f(top_l + 1), f(bl + 4), f(bl + 5), DRESS_DARK)
	s += '<path d="M%s 54 Q%s 62 %s 68" fill="none" stroke="%s" stroke-width="2" stroke-linecap="round" opacity="0.9"/>' % (
		f(top_r - 2), f(top_r + 3), f(br - 4), DRESS_LIGHT)
	# Hem trim and folds.
	trim = "M%s %s %s" % (f(br - 1), f(bot_y - 3), " ".join(
		"Q%s %s %s %s" % (f((br - (br - bl) * i / n + br - (br - bl) * (i + 1) / n) / 2), f(bot_y + 1 + hem_wave * (1 if i % 2 else -1)), f(br - (br - bl) * (i + 1) / n + 1), f(bot_y - 3))
		for i in range(n)))
	s += '<path d="%s" fill="none" stroke="%s" stroke-width="1.4" stroke-linecap="round" opacity="0.9"/>' % (trim, DRESS_LIGHT)
	for fx0, fx1 in ((44, 41), (52, 55)):
		s += '<path d="M%s 61 Q%s 67 %s %s" fill="none" stroke="%s" stroke-width="1" stroke-linecap="round" opacity="0.7"/>' % (
			f(fx0), f((fx0 + fx1) / 2 + 1), f(fx1), f(bot_y - 2), DRESS_DARK)
	# Round white collar.
	s += '<path d="M40 50.5 Q44 55 48 51 Q52 55 56 50.5 Q52 48.5 48 49 Q44 48.5 40 50.5 Z" fill="%s" stroke="%s" stroke-width="1.6" stroke-linejoin="round"/>' % (COLLAR, INK)
	# Lightning bolt badge.
	s += '<path d="M51 54 L45 63 L49 63 L46 70 L54 60 L50 60 L53 54 Z" fill="%s" stroke="%s" stroke-width="1.8" stroke-linejoin="round"/>' % (BOLT, INK)
	return s


HAIR_SPIKES = [
	# (angle in degrees, 0 = right, 90 = down; radius) around the head centre.
	(210, 23), (196, 31), (184, 24), (168, 31), (154, 25),
	(141, 31), (126, 25), (111, 31), (97, 25), (82, 32),
	(68, 25), (54, 30), (42, 24), (28, 29), (16, 22),
]


def hair_back(cx: float, cy: float, wind: float) -> str:
	"""The big spiky 'exploded' mop behind the head. wind lifts the spikes."""
	points = []
	for ang, r in HAIR_SPIKES:
		a = math.radians(-ang)  # spikes go up (negative y)
		x = cx + math.cos(a) * r
		y = cy + math.sin(a) * r
		if r > 28:
			y -= wind
		points.append((x, y))
	# Close the shape around the back of the neck.
	points.append((cx - 14, cy + 14))
	points.append((cx - 20, cy + 6))
	s = '<polygon points="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (
		pts(points), HAIR, INK, f(OUT))
	# Strands: soft darker and lighter curves from the crown toward each long spike.
	for i, (ang, r) in enumerate(HAIR_SPIKES):
		if r < 28:
			continue
		a = math.radians(-ang)
		tx, ty = cx + math.cos(a) * (r - 6), cy + math.sin(a) * (r - 6) - (wind if r > 28 else 0)
		mx, my = cx + math.cos(a + 0.25) * r * 0.55, cy + math.sin(a + 0.25) * r * 0.55
		col = HAIR_DARK if i % 2 else HAIR_LIGHT
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1.3" stroke-linecap="round" opacity="0.85"/>' % (
			f(cx + math.cos(a) * 12), f(cy + math.sin(a) * 12), f(mx), f(my), f(tx), f(ty), col)
	return s


def hair_front(cx: float, cy: float) -> str:
	"""Jagged fringe that caps the head, plus a shiny highlight."""
	points = []
	for i in range(11):
		a = math.radians(192 + i * 15.5)
		points.append((cx + 1 + math.cos(a) * 22, cy + 1 + math.sin(a) * 22))
	zig = [
		(cx + 20, cy - 3), (cx + 15, cy - 8), (cx + 12, cy - 2), (cx + 7, cy - 9),
		(cx + 3, cy - 3), (cx - 2, cy - 10), (cx - 6, cy - 2), (cx - 11, cy - 8),
		(cx - 14, cy + 1), (cx - 18, cy - 2),
	]
	points += zig
	s = '<polygon points="%s" fill="%s" stroke="%s" stroke-width="3" stroke-linejoin="round"/>' % (
		pts(points), HAIR, INK)
	s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round"/>' % (
		f(cx - 11), f(cy - 11), f(cx - 5), f(cy - 18), f(cx + 4), f(cy - 17), HAIR_LIGHT)
	for x0, x1 in ((-8, -11), (0, -2), (8, 7), (14, 15)):
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1.1" stroke-linecap="round" opacity="0.9"/>' % (
			f(cx + x0 * 0.6), f(cy - 17), f(cx + x0), f(cy - 12), f(cx + x1), f(cy - 5), HAIR_DARK)
	s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="#ffd0b0" stroke-width="1.1" stroke-linecap="round" opacity="0.8"/>' % (
		f(cx + 6), f(cy - 18.5), f(cx + 11), f(cy - 17), f(cx + 15), f(cy - 13))
	return s


def eyes(cx: float, cy: float, kind: str) -> str:
	ex = [cx + 5.0, cx + 15.5]
	ey = cy + 2.0
	s = ""
	if kind == "squeeze":
		for x in ex:
			s += '<path d="M%s %s L%s %s L%s %s" fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>' % (
				f(x - 3.5), f(ey - 3.5), f(x + 2.5), f(ey), f(x - 3.5), f(ey + 3.5), INK)
		# Mirror the second one so they read as > <.
		x = ex[1]
		s = s.rsplit("<path", 1)[0]
		s += '<path d="M%s %s L%s %s L%s %s" fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>' % (
			f(x + 3.5), f(ey - 3.5), f(x - 2.5), f(ey), f(x + 3.5), f(ey + 3.5), INK)
		return s
	ry = 5.6 if kind != "wide" else 6.4
	rx = 4.4 if kind != "wide" else 5.0
	for i, x in enumerate(ex):
		s += '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#ffffff" stroke="%s" stroke-width="2.2"/>' % (
			f(x), f(ey), f(rx - (0.4 if i == 0 else 0)), f(ry), INK)
		px = x + 1.4
		py = ey + (1.0 if kind != "up" else -1.6)
		pr = 3.3 if kind != "wide" else 2.8
		# Green iris with a darker rim, pupil and two catch-lights.
		s += '<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="0.7"/>' % (f(px), f(py), f(pr), IRIS, IRIS_DARK)
		s += '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (f(px + 0.2), f(py + 0.2), f(pr * 0.5), INK)
		s += '<circle cx="%s" cy="%s" r="1.15" fill="#ffffff"/>' % (f(px + 1.0), f(py - 1.3))
		s += '<circle cx="%s" cy="%s" r="0.55" fill="#ffffff"/>' % (f(px - 1.1), f(py + 1.2))
		# Upper lid line and two little lashes.
		top = ey - ry
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1.6" stroke-linecap="round"/>' % (
			f(x - rx), f(ey - ry * 0.35), f(x), f(top - 1.2), f(x + rx), f(ey - ry * 0.35), INK)
		s += '<path d="M%s %s l1.6 -1.8 M%s %s l1.9 -1.2" fill="none" stroke="%s" stroke-width="1" stroke-linecap="round"/>' % (
			f(x + rx * 0.55), f(top + 0.6), f(x + rx * 0.9), f(ey - ry * 0.5), INK)
	return s


def brows(cx: float, cy: float, anger: float) -> str:
	"""Thick frowning eyebrows; inner ends dip by `anger` pixels."""
	y = cy - 5.0
	left = (cx + 0.5, y - 1.5 - anger * 0.3, cx + 9.0, y + anger * 0.6)
	right = (cx + 12.0, y + anger * 0.6, cx + 20.5, y - 1.5 - anger * 0.3)
	s = ""
	for x0, y0, x1, y1 in (left, right):
		# Tapered brow: thick at the inner (frowning) end.
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round"/>' % (
			f(x0), f(y0), f((x0 + x1) / 2), f(min(y0, y1) - 1.2), f(x1), f(y1), "#5a1418")
	return s


def mouth(cx: float, cy: float, kind: str) -> str:
	mx, my = cx + 11.0, cy + 12.0
	if kind == "pout":
		# Grumpy little pout: a small upside-down curve.
		mx -= 1.5
		return '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round"/>' % (
			f(mx - 3.5), f(my + 1.5), f(mx), f(my - 1.5), f(mx + 3.5), f(my + 1.5), INK)
	if kind == "grit":
		# Determined clenched grin, teeth showing.
		return (
			'<rect x="%s" y="%s" width="10" height="5.5" rx="2.5" fill="#ffffff" stroke="%s" stroke-width="2.2"/>'
			'<path d="M%s %s L%s %s" stroke="%s" stroke-width="1.2"/>'
		) % (f(mx - 5), f(my - 2.5), INK, f(mx - 4), f(my + 0.2), f(mx + 4), f(my + 0.2), INK)
	if kind == "o":
		return '<ellipse cx="%s" cy="%s" rx="2.8" ry="3.4" fill="#7a2230" stroke="%s" stroke-width="2.2"/>' % (
			f(mx), f(my), INK)
	if kind == "ouch":
		# Wobbly open mouth.
		return '<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Z" fill="#7a2230" stroke="%s" stroke-width="2.2" stroke-linejoin="round"/>' % (
			f(mx - 4), f(my), f(mx - 1), f(my - 3), f(mx + 4), f(my - 0.5), f(mx + 1), f(my + 4.5), f(mx - 4), f(my), INK)
	if kind == "shout":
		# Huge yelling "RAAAH!" mouth with teeth and a tongue.
		return (
			'<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" fill="#7a2230" stroke="%s" stroke-width="2.6" stroke-linejoin="round"/>'
			'<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Z" fill="#ff7b8a"/>'
			'<path d="M%s %s L%s %s" stroke="#ffffff" stroke-width="2.4" stroke-linecap="round"/>'
		) % (
			f(cx + 2.5), f(cy + 8.5), f(cx + 9), f(cy + 6.5), f(cx + 16), f(cy + 8.5),
			f(cx + 14), f(cy + 20), f(cx + 6), f(cy + 19), f(cx + 2), f(cy + 16), f(cx + 2.5), f(cy + 8.5), INK,
			f(cx + 4.5), f(cy + 17.5), f(cx + 8), f(cy + 12.5), f(cx + 12.5), f(cy + 16.5),
			f(cx + 10), f(cy + 19.2), f(cx + 4.5), f(cy + 17.5),
			f(cx + 4.5), f(cy + 9.4), f(cx + 14), f(cy + 9.4),
		)
	raise ValueError(kind)


def head(cx: float, cy: float, eye: str, anger: float, mouth_kind: str, wind: float) -> str:
	s = hair_back(cx, cy, wind)
	# Ear on the back side of the head.
	s += '<ellipse cx="%s" cy="%s" rx="4" ry="5" fill="%s" stroke="%s" stroke-width="3"/>' % (
		f(cx - 9), f(cy + 3), SKIN, INK)
	s += '<circle cx="%s" cy="%s" r="20" fill="%s" stroke="%s" stroke-width="%s"/>' % (
		f(cx + 1), f(cy + 1), SKIN, INK, f(OUT))
	# Ear redrawn on top so it overlaps the face edge.
	s += '<ellipse cx="%s" cy="%s" rx="3.6" ry="4.6" fill="%s" stroke="%s" stroke-width="2.6"/>' % (
		f(cx - 12), f(cy + 4), SKIN, INK)
	s += '<path d="M%s %s q1.5 1.5 0 3" fill="none" stroke="%s" stroke-width="1.4" stroke-linecap="round"/>' % (
		f(cx - 12.5), f(cy + 2.5), SKIN_SHADE)
	s += hair_front(cx, cy)
	# Blush on the cheek.
	s += '<ellipse cx="%s" cy="%s" rx="3.8" ry="2.4" fill="%s" opacity="0.75"/>' % (f(cx + 2), f(cy + 10), BLUSH)
	s += '<ellipse cx="%s" cy="%s" rx="2.4" ry="2" fill="%s" opacity="0.6"/>' % (f(cx + 19), f(cy + 10), BLUSH)
	for fx, fy in ((-0.5, 7.5), (1.8, 8.6), (4.0, 7.6)):
		s += '<circle cx="%s" cy="%s" r="0.55" fill="%s"/>' % (f(cx + fx), f(cy + fy), FRECKLE)
	s += eyes(cx, cy, eye)
	if eye != "squeeze":
		s += brows(cx, cy, anger)
	# Button nose.
	s += '<path d="M%s %s q2.2 0.8 0 2.4" fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round"/>' % (
		f(cx + 20), f(cy + 5.5), SKIN_SHADE)
	s += mouth(cx, cy, mouth_kind)
	return s


def steam_puff(x: float, y: float, scale: float) -> str:
	return (
		'<g transform="translate(%s %s) scale(%s)">'
		'<path d="M-7 3 Q-11 3 -10 -1 Q-11 -6 -5 -6 Q-3 -11 2 -9 Q7 -11 8 -5 Q12 -3 9 2 Q8 5 3 4 Q0 7 -3 4 Q-5 6 -7 3 Z" '
		'fill="%s" stroke="%s" stroke-width="2.4" stroke-linejoin="round"/>'
		'<path d="M-4 -3 Q-1 -6 2 -5" fill="none" stroke="#d8e6f0" stroke-width="1.6" stroke-linecap="round"/>'
		"</g>"
	) % (f(x), f(y), f(scale), STEAM, INK)


def spark(x: float, y: float, rot: float, scale: float = 1.0) -> str:
	return (
		'<g transform="translate(%s %s) rotate(%s) scale(%s)">'
		'<path d="M-1 -7 L-4 1 L0 1 L-2 7 L5 -2 L1 -2 L3 -7 Z" fill="%s" stroke="%s" stroke-width="1.8" stroke-linejoin="round"/>'
		"</g>"
	) % (f(x), f(y), f(rot), f(scale), SPARK, INK)


def star(x: float, y: float, r: float) -> str:
	p = []
	for i in range(10):
		a = math.radians(-90 + i * 36)
		rr = r if i % 2 == 0 else r * 0.45
		p.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
	return '<polygon points="%s" fill="%s" stroke="%s" stroke-width="1.8" stroke-linejoin="round"/>' % (pts(p), SPARK, INK)


def motion_lines(x: float, y: float) -> str:
	s = ""
	for i, dy in enumerate((-6, 0, 6)):
		s += '<path d="M%s %s L%s %s" stroke="%s" stroke-width="2.2" stroke-linecap="round" opacity="0.55"/>' % (
			f(x - (4 if i == 1 else 0)), f(y + dy), f(x - 8 - (4 if i == 1 else 0)), f(y + dy), INK)
	return s


def frame(
	*,
	bob: float = 0.0,
	lean: float = 0.0,
	head_tilt: float = 0.0,
	back_leg: tuple = ((44, 72), (43, 81), (43, 90), 0),
	front_leg: tuple = ((52, 72), (53, 81), (53, 90), 0),
	back_arm: tuple = ((41, 54), (36, 60), (36, 66)),
	front_arm: tuple = ((55, 54), (60, 60), (60, 66)),
	eye: str = "normal",
	anger: float = 4.0,
	mouth_kind: str = "pout",
	wind: float = 0.0,
	flare: float = 0.0,
	hem_wave: float = 0.0,
	extras_back: str = "",
	extras_front: str = "",
) -> str:
	def bend(lg: tuple) -> tuple:
		# Hip follows the body bob, the knee half of it, the foot stays put.
		hip, knee, foot, ang = lg
		return (hip[0], hip[1] + bob), (knee[0], knee[1] + bob * 0.5), foot, ang

	parts = [extras_back]
	# Legs hang from the hips and are not affected by the upper body lean.
	parts.append(leg(*bend(back_leg), back=True))
	upper = []
	upper.append(arm(*back_arm, back=True))
	upper.append(sleeve(back_arm[0][0], back_arm[0][1], back=True))
	upper.append(dress(flare, hem_wave))
	hx, hy = 46.0, 32.0
	upper.append('<g transform="rotate(%s %s %s)">%s</g>' % (f(head_tilt), f(hx), f(hy + 18), head(hx, hy, eye, anger, mouth_kind, wind)))
	body = '<g transform="translate(0 %s) rotate(%s %s %s)">%s</g>' % (f(bob), f(lean), f(HIP[0]), f(HIP[1]), "".join(upper))
	parts.append(body)
	parts.append(leg(*bend(front_leg), back=False))
	front = arm(*front_arm, back=False) + sleeve(front_arm[0][0], front_arm[0][1], back=False)
	parts.append('<g transform="translate(0 %s) rotate(%s %s %s)">%s</g>' % (f(bob), f(lean), f(HIP[0]), f(HIP[1]), front))
	parts.append(extras_front)
	return (
		'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">\n'
		"<!-- Tiny Fury heroine. CC0, made for Tiny Fury. Generated by tools/heroine_svg.py -->\n"
		+ '<g transform="translate(48 96) scale(0.94) translate(-48 -96)">\n'
		+ "\n".join(p for p in parts if p)
		+ "\n</g>\n</svg>\n"
	)


FRAMES: dict[str, dict] = {}

# Idle: arms crossed-ish fists down, grumpy pout.
FRAMES["idle_1"] = dict(
	back_leg=((44, 72), (43, 82), (42, 92), 0),
	front_leg=((52, 72), (53, 82), (54, 92), 0),
	back_arm=((41, 54), (35, 60), (35, 66)),
	front_arm=((55, 54), (61, 59), (61, 65)),
	anger=4.0, mouth_kind="pout",
)
# Idle 2: stomping! front foot raised, fists up, body squashed.
FRAMES["idle_2"] = dict(
	bob=1.5, lean=-3,
	back_leg=((44, 72), (43, 82), (42, 92), 0),
	front_leg=((52, 72), (58, 76), (58, 84), -12),
	back_arm=((41, 54), (34, 58), (32, 64)),
	front_arm=((55, 54), (63, 57), (68, 62)),
	anger=6.0, mouth_kind="grit", flare=1.0, wind=1.5,
	extras_front=(
		'<path d="M66 89 L71 86" stroke="%s" stroke-width="2.2" stroke-linecap="round" opacity="0.6"/>'
		'<path d="M67 93 L73 93" stroke="%s" stroke-width="2.2" stroke-linecap="round" opacity="0.6"/>' % (INK, INK)
	),
)
# Run cycle: contact, down, passing, up (then mirrored legs).
RUN_LEAN = 8
FRAMES["run_1"] = dict(
	bob=0, lean=RUN_LEAN, head_tilt=-4,
	back_leg=((44, 72), (37, 80), (33, 88), -18),
	front_leg=((52, 72), (61, 80), (66, 90), 8),
	back_arm=((41, 54), (47, 60), (53, 58)),
	front_arm=((55, 54), (50, 60), (43, 63)),
	anger=5.0, mouth_kind="grit", hem_wave=1.0,
	extras_back=motion_lines(22, 62),
)
FRAMES["run_2"] = dict(
	bob=2, lean=RUN_LEAN, head_tilt=-4,
	back_leg=((44, 72), (40, 82), (37, 88), -30),
	front_leg=((52, 72), (57, 82), (56, 92), 0),
	back_arm=((41, 54), (44, 61), (49, 61)),
	front_arm=((55, 54), (52, 61), (47, 62)),
	anger=5.0, mouth_kind="grit", hem_wave=-1.0,
	extras_back=motion_lines(20, 60),
)
FRAMES["run_3"] = dict(
	bob=-1.5, lean=RUN_LEAN, head_tilt=-4,
	back_leg=((44, 72), (54, 79), (49, 86), -10),
	front_leg=((52, 72), (48, 82), (42, 89), -25),
	back_arm=((41, 54), (36, 61), (31, 61)),
	front_arm=((55, 54), (61, 59), (66, 55)),
	anger=5.0, mouth_kind="grit", hem_wave=1.0,
	extras_back=motion_lines(22, 64),
)
FRAMES["run_4"] = dict(
	bob=-2.5, lean=RUN_LEAN, head_tilt=-4,
	back_leg=((44, 72), (55, 77), (60, 85), 0),
	front_leg=((52, 72), (44, 80), (38, 86), -28),
	back_arm=((41, 54), (34, 60), (29, 58)),
	front_arm=((55, 54), (62, 58), (67, 53)),
	anger=5.0, mouth_kind="grit", hem_wave=-1.0,
	extras_back=motion_lines(20, 58),
)
# Jump: legs tucked, fist punching up, determined.
FRAMES["jump"] = dict(
	bob=-3, lean=4, head_tilt=-6,
	back_leg=((44, 72), (40, 79), (39, 84), -20),
	front_leg=((52, 72), (60, 76), (58, 84), -10),
	back_arm=((41, 54), (34, 58), (30, 63)),
	front_arm=((55, 54), (66, 52), (74, 45)),
	eye="up", anger=5.0, mouth_kind="grit", flare=1.5, wind=-2,
	extras_back=(
		'<path d="M38 89 L35 94" stroke="%s" stroke-width="2.2" stroke-linecap="round" opacity="0.5"/>'
		'<path d="M48 90 L48 95" stroke="%s" stroke-width="2.2" stroke-linecap="round" opacity="0.5"/>'
		'<path d="M58 89 L61 94" stroke="%s" stroke-width="2.2" stroke-linecap="round" opacity="0.5"/>' % (INK, INK, INK)
	),
)
# Fall: arms up flapping, legs dangling, hair blown up, "oh!" mouth.
FRAMES["fall"] = dict(
	bob=-1, lean=-2, head_tilt=3,
	back_leg=((44, 72), (40, 82), (38, 90), 10),
	front_leg=((52, 72), (57, 81), (57, 89), -8),
	back_arm=((41, 54), (31, 50), (25, 43)),
	front_arm=((55, 54), (67, 53), (74, 45)),
	eye="wide", anger=2.5, mouth_kind="o", flare=4.0, wind=2, hem_wave=1.5,
)
# Hurt: knocked back, eyes squeezed, cartoon stars. Never painful-looking.
FRAMES["hurt"] = dict(
	bob=0, lean=-8, head_tilt=-6,
	back_leg=((44, 72), (40, 82), (38, 91), -10),
	front_leg=((52, 72), (58, 80), (62, 87), -22),
	back_arm=((41, 54), (32, 52), (26, 47)),
	front_arm=((55, 54), (65, 57), (72, 54)),
	eye="squeeze", mouth_kind="ouch", flare=2.0, wind=2,
	extras_front=star(70, 14, 5.0) + star(82, 26, 3.6) + star(12, 36, 3.6),
)
# Power: the sonic shout! Big open mouth, fists back, steam and sparks.
FRAMES["power"] = dict(
	bob=1, lean=6, head_tilt=-3,
	back_leg=((44, 72), (38, 82), (34, 92), -6),
	front_leg=((52, 72), (60, 82), (63, 92), 4),
	back_arm=((41, 54), (34, 60), (28, 62)),
	front_arm=((55, 54), (49, 62), (42, 64)),
	anger=7.5, mouth_kind="shout", wind=3, flare=1.5,
	extras_front=(
		steam_puff(14, 12, 0.9) + steam_puff(82, 10, 0.75) + steam_puff(9, 30, 0.55)
		+ spark(88, 40, 15, 0.9) + spark(86, 58, -10, 0.7) + spark(17, 52, -20, 0.7)
	),
)


def main() -> None:
	out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/sprites/heroine"
	out.mkdir(parents=True, exist_ok=True)
	for name, params in FRAMES.items():
		(out / (name + ".svg")).write_text(frame(**params))
		print("wrote", out / (name + ".svg"))


if __name__ == "__main__":
	main()
