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
SKIN = "#ffe0c9"
SKIN_SHADE = "#f2b998"
HAIR = "#e5492f"
HAIR_LIGHT = "#ff9466"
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

OUT = 3.2  # main outline width (svg_lines.py thins and tints it)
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
	s = limb(hip, knee, foot, skin, 4.6)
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
	s = limb(shoulder, elbow, hand, skin, 4.2)
	s += '<circle cx="%s" cy="%s" r="3.9" fill="%s" stroke="%s" stroke-width="2.6"/>' % (f(hand[0]), f(hand[1]), skin, INK)
	return s


def sleeve(cx: float, cy: float, back: bool) -> str:
	return '<circle cx="%s" cy="%s" r="3.8" fill="%s" stroke="%s" stroke-width="2.6"/>' % (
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


def hair_back(cx: float, cy: float, wind: float) -> str:
	"""Fluffy copper bob behind the head, two bouncy pigtails with yellow scrunchies and a small
	cowlick of three tufts (her fury shows only a little)."""
	s = ""
	# Pigtails: round, puffy bunches on both sides, bouncing up with `wind`.
	for side, (ax, ay) in ((-1, (cx - 18, cy - 6)), (1, (cx + 17, cy - 12))):
		px, py = ax + side * 9, ay + 7 - wind * 1.8
		lobes = [(px, py, 7.5, 8.5), (px + side * 3, py + 6, 5.5, 5.5), (px - side * 1, py - 5, 5.5, 5)]
		for lx, ly, rx, ry in lobes:
			s += '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s"/>' % (
				f(lx), f(ly), f(rx + 1.1), f(ry + 1.1), "#8f2a1f")
		for lx, ly, rx, ry in lobes:
			s += '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s"/>' % (f(lx), f(ly), f(rx), f(ry), HAIR)
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1.1" stroke-linecap="round" opacity="0.9"/>' % (
			f(px - side * 3), f(py - 3), f(px + side * 2), f(py + 1), f(px + side * 1), f(py + 8), HAIR_DARK)
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1.6" stroke-linecap="round" opacity="0.85"/>' % (
			f(px - side * 1), f(py - 6), f(px + side * 3), f(py - 6), f(px + side * 5), f(py - 2), HAIR_LIGHT)
		# Scrunchie where the bunch meets the head
		s += '<ellipse cx="%s" cy="%s" rx="2.6" ry="3.6" transform="rotate(%s %s %s)" fill="%s" stroke="%s" stroke-width="1.8"/>' % (
			f(ax + side * 2.5), f(ay + 1), f(side * -30), f(ax + side * 2.5), f(ay + 1), BOLT, INK)
	# Back of the bob, around the head.
	s += '<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (
		f(cx - 19), f(cy + 12),
		f(cx - 26), f(cy - 6), f(cx - 13), f(cy - 19),
		f(cx), f(cy - 28), f(cx + 15), f(cy - 19),
		f(cx + 24), f(cy - 10), f(cx + 21), f(cy + 2),
		f(cx), f(cy + 16), f(cx - 19), f(cy + 12),
		HAIR, INK, f(OUT))
	# Cowlick: three little flame tufts on top.
	for dx, h, lean in ((-5, 7, -3), (0, 9 + wind * 0.5, 0), (5, 6, 3)):
		x0 = cx + dx
		y0 = cy - 20
		s += '<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Z" fill="%s" stroke="%s" stroke-width="2" stroke-linejoin="round"/>' % (
			f(x0 - 3), f(y0 + 1), f(x0 - 2 + lean), f(y0 - h * 0.6), f(x0 + lean), f(y0 - h),
			f(x0 + 1 + lean * 0.3), f(y0 - h * 0.4), f(x0 + 3), f(y0 + 1), HAIR, INK)
	return s


def hair_front(cx: float, cy: float) -> str:
	"""Soft rounded bangs with three points, strands and a glossy highlight."""
	d = "M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" % (
		f(cx - 19), f(cy + 2),
		f(cx - 20), f(cy - 20), f(cx + 1), f(cy - 21),
		f(cx + 20), f(cy - 20), f(cx + 21), f(cy - 1),
		f(cx + 18), f(cy - 10), f(cx + 14), f(cy - 8),
		f(cx + 11), f(cy - 13), f(cx + 5), f(cy - 8),
		f(cx + 1), f(cy - 14), f(cx - 4), f(cy - 7),
		f(cx - 9), f(cy - 11), f(cx - 13), f(cy - 4),
		f(cx - 16), f(cy - 4), f(cx - 19), f(cy + 2))
	s = '<path d="%s" fill="%s" stroke="%s" stroke-width="2.6" stroke-linejoin="round"/>' % (d, HAIR, INK)
	for x0, x1 in ((-12, -13), (-4, -3), (5, 6), (12, 14)):
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1" stroke-linecap="round" opacity="0.85"/>' % (
			f(cx + x0 * 0.5), f(cy - 19), f(cx + x0), f(cy - 15), f(cx + x1), f(cy - 9), HAIR_DARK)
	s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="#ffd7bf" stroke-width="1.6" stroke-linecap="round" opacity="0.85"/>' % (
		f(cx + 3), f(cy - 18.5), f(cx + 10), f(cy - 18), f(cx + 15), f(cy - 13))
	return s


def eyes(cx: float, cy: float, kind: str) -> str:
	"""Big shiny eyes: green iris, pupil, two catch-lights, lid line and lashes."""
	ex = [cx + 4.5, cx + 15.0]
	ey = cy + 3.0
	s = ""
	if kind == "squeeze":
		for i, x in enumerate(ex):
			d = 1 if i == 0 else -1
			s += '<path d="M%s %s L%s %s L%s %s" fill="none" stroke="%s" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>' % (
				f(x - d * 3.5), f(ey - 3.2), f(x + d * 2.5), f(ey), f(x - d * 3.5), f(ey + 3.2), INK)
		return s
	ry = 6.0 if kind != "wide" else 6.8
	rx = 4.6 if kind != "wide" else 5.2
	for i, x in enumerate(ex):
		erx = rx - (0.7 if i == 0 else 0)  # far eye a bit narrower (3/4 view)
		s += '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#ffffff" stroke="%s" stroke-width="1.8"/>' % (
			f(x), f(ey), f(erx), f(ry), INK)
		px = x + 0.9
		py = ey + (0.8 if kind != "up" else -1.4)
		pr = min(erx, ry) * (0.82 if kind != "wide" else 0.7)
		s += '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (f(px), f(py), f(pr), IRIS)
		s += '<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.6"/>' % (f(px), f(py + pr * 0.35), f(pr * 0.7), "#7ccf8a")
		s += '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (f(px + 0.2), f(py), f(pr * 0.48), "#1c2a24")
		s += '<circle cx="%s" cy="%s" r="%s" fill="#ffffff"/>' % (f(px + pr * 0.35), f(py - pr * 0.45), f(pr * 0.36))
		s += '<circle cx="%s" cy="%s" r="%s" fill="#ffffff" opacity="0.9"/>' % (f(px - pr * 0.4), f(py + pr * 0.45), f(pr * 0.16))
		top = ey - ry
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="2.2" stroke-linecap="round"/>' % (
			f(x - erx - 0.3), f(ey - ry * 0.3), f(x), f(top - 1.6), f(x + erx + 0.3), f(ey - ry * 0.45), INK)
		s += '<path d="M%s %s l2 -1.6 M%s %s l2.2 -0.6" fill="none" stroke="%s" stroke-width="1.1" stroke-linecap="round"/>' % (
			f(x + erx * 0.7), f(top + 0.4), f(x + erx + 0.1), f(ey - ry * 0.5), INK)
	return s


def brows(cx: float, cy: float, anger: float) -> str:
	"""Thin brows; a gentle frown (inner ends dip by a third of `anger`)."""
	y = cy - 4.2
	a = anger * 0.3
	left = (cx + 1.0, y - 1.0, cx + 8.0, y + a * 0.7)
	right = (cx + 12.0, y + a * 0.7, cx + 19.0, y - 1.0)
	s = ""
	for x0, y0, x1, y1 in (left, right):
		s += '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round"/>' % (
			f(x0), f(y0), f((x0 + x1) / 2), f(min(y0, y1) - 1.0), f(x1), f(y1), "#8a2a20")
	return s


def mouth(cx: float, cy: float, kind: str) -> str:
	mx, my = cx + 10.5, cy + 12.5
	if kind == "pout":
		# Determined little half-smile.
		return '<path d="M%s %s Q%s %s %s %s" fill="none" stroke="%s" stroke-width="1.8" stroke-linecap="round"/>' % (
			f(mx - 3), f(my), f(mx + 0.5), f(my + 1.8), f(mx + 3.5), f(my - 1), INK)
	if kind == "grit":
		# Cheeky "let's go!" grin with a row of teeth.
		return (
			'<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Z" fill="#9a2c3a" stroke="%s" stroke-width="1.6" stroke-linejoin="round"/>'
			'<path d="M%s %s Q%s %s %s %s L%s %s Q%s %s %s %s Z" fill="#ffffff"/>'
		) % (
			f(mx - 4), f(my - 1), f(mx), f(my + 0.2), f(mx + 4), f(my - 1.6), f(mx + 1), f(my + 4.5), f(mx - 4), f(my - 1), INK,
			f(mx - 3.4), f(my - 0.7), f(mx), f(my + 0.4), f(mx + 3.4), f(my - 1.3), f(mx + 3), f(my + 0.5), f(mx), f(my + 1.6), f(mx - 3.2), f(my + 0.6))
	if kind == "o":
		return '<ellipse cx="%s" cy="%s" rx="2.3" ry="2.8" fill="#9a2c3a" stroke="%s" stroke-width="1.6"/>' % (f(mx), f(my), INK)
	if kind == "ouch":
		return '<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Z" fill="#9a2c3a" stroke="%s" stroke-width="1.6" stroke-linejoin="round"/>' % (
			f(mx - 3.5), f(my), f(mx - 1), f(my - 2.5), f(mx + 3.5), f(my - 0.5), f(mx + 1), f(my + 3.8), f(mx - 3.5), f(my), INK)
	if kind == "shout":
		# Big "HAAA!" power shout, round and cheerful rather than scary.
		return (
			'<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Z" fill="#9a2c3a" stroke="%s" stroke-width="1.8" stroke-linejoin="round"/>'
			'<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Z" fill="#ff8a96"/>'
			'<path d="M%s %s Q%s %s %s %s" fill="none" stroke="#ffffff" stroke-width="1.8" stroke-linecap="round"/>'
		) % (
			f(mx - 6), f(my - 2), f(mx), f(my - 3.5), f(mx + 6), f(my - 2.5), f(mx + 1), f(my + 9), f(mx - 6), f(my - 2), INK,
			f(mx - 3), f(my + 4.5), f(mx), f(my + 2), f(mx + 3), f(my + 4.5), f(mx), f(my + 6.5), f(mx - 3), f(my + 4.5),
			f(mx - 4.5), f(my - 1.6), f(mx), f(my - 2.6), f(mx + 4.6), f(my - 2),
		)
	raise ValueError(kind)


def head(cx: float, cy: float, eye: str, anger: float, mouth_kind: str, wind: float) -> str:
	s = hair_back(cx, cy, wind)
	# Face: round with soft cheeks, slightly wider at the bottom (cute 3/4 view).
	s += '<path d="M%s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Q%s %s %s %s Z" fill="%s" stroke="%s" stroke-width="%s"/>' % (
		f(cx - 19), f(cy + 1),
		f(cx - 19), f(cy - 19), f(cx + 1), f(cy - 19),
		f(cx + 21), f(cy - 19), f(cx + 21), f(cy + 2),
		f(cx + 21), f(cy + 18), f(cx + 4), f(cy + 19),
		f(cx - 17), f(cy + 19), f(cx - 19), f(cy + 1),
		SKIN, INK, f(OUT))
	# Ear
	s += '<ellipse cx="%s" cy="%s" rx="3.3" ry="4.2" fill="%s" stroke="%s" stroke-width="2.2"/>' % (
		f(cx - 15), f(cy + 5), SKIN, INK)
	s += '<path d="M%s %s q1.4 1.4 0 2.8" fill="none" stroke="%s" stroke-width="1.1" stroke-linecap="round"/>' % (
		f(cx - 15.4), f(cy + 3.6), SKIN_SHADE)
	s += hair_front(cx, cy)
	# Soft round blush and freckles.
	s += '<ellipse cx="%s" cy="%s" rx="3.6" ry="2.3" fill="%s" opacity="0.55"/>' % (f(cx + 1.5), f(cy + 11), BLUSH)
	s += '<ellipse cx="%s" cy="%s" rx="2.4" ry="2" fill="%s" opacity="0.5"/>' % (f(cx + 19), f(cy + 11), BLUSH)
	for fx, fy in ((0.0, 9.0), (2.2, 10.2), (4.2, 9.2)):
		s += '<circle cx="%s" cy="%s" r="0.5" fill="%s" opacity="0.8"/>' % (f(cx + fx), f(cy + fy), FRECKLE)
	s += eyes(cx, cy, eye)
	if eye != "squeeze":
		s += brows(cx, cy, anger)
	# Tiny nose.
	s += '<path d="M%s %s q1.6 0.6 0 1.8" fill="none" stroke="%s" stroke-width="1.3" stroke-linecap="round"/>' % (
		f(cx + 20.3), f(cy + 7.5), SKIN_SHADE)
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
		"<!-- Tiny Fury heroine (v2 design). CC0, made for Tiny Fury. Generated by tools/heroine_svg.py -->\n"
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
