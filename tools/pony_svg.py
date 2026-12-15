#!/usr/bin/env python3
"""Writes the heroine's pony as cut-out SVG pieces into assets/sprites/pony/.

ONE drawing (a cream-white pony with a pink and lilac mane, a blue saddle
cloth with a gold star), cut in pieces that scripts/player/pony.gd turns
around their joints: body, head (with the neck and mane), tail, and one leg
used four times (the far legs are shaded darker). Every pose is the same
drawing: the pony never changes from one frame to the next.

Coordinates: pony pixels, hooves on y = 0, centre x = 0, facing RIGHT. Each
piece's viewBox is its box in that frame (pony.gd PIECES uses the same boxes),
rendered at SCALE x for crisp edges. CC0, made for Tiny Fury.
    python3 tools/pony_svg.py
"""
from __future__ import annotations

import os

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sprites", "pony")
SCALE = 3
INK = "#3a2638"
COAT = "#fff6ec"
COAT_SHADE = "#ecdccd"
MANE = "#ff7ab8"
MANE_2 = "#b48cff"
MANE_HI = "#ffc2df"
MUZZLE = "#f8d6cc"
HOOF = "#8a5a44"
CLOTH = "#4fb3ff"
CLOTH_DARK = "#2f86cc"
GOLD = "#ffd24a"
SADDLE = "#a0603a"
LINE = f'stroke="{INK}" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"'

# name: (x0, y0, x1, y1) box in pony pixels.
BOXES = {
	"body": (-90, -104, 72, -38),
	"head": (18, -160, 116, -60),
	"tail": (-112, -98, -56, -16),
	"leg": (-10, -58, 10, 2),
}


def svg(name: str, inner: str) -> None:
	x0, y0, x1, y1 = BOXES[name]
	w, h = x1 - x0, y1 - y0
	doc = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w * SCALE}" height="{h * SCALE}" '
		f'viewBox="{x0} {y0} {w} {h}">\n{inner}\n</svg>\n')
	with open(os.path.join(OUT, name + ".svg"), "w") as f:
		f.write(doc)


def body() -> str:
	outline = ("M -64,-88 C -84,-86 -88,-60 -74,-50 C -64,-42 -44,-46 -32,-48 L 30,-48 "
		"C 46,-46 64,-50 66,-66 C 68,-82 56,-94 36,-92 L -20,-90 C -36,-94 -50,-92 -64,-88 Z")
	return "\n".join([
		f'<path d="{outline}" fill="{COAT}" {LINE}/>',
		# Soft shade under the belly and on the haunch.
		f'<path d="M -70,-54 C -56,-46 -40,-50 -30,-52 L 30,-52 C 44,-50 56,-54 62,-60 '
		f'C 60,-50 46,-47 30,-49 L -32,-49 C -46,-47 -62,-44 -70,-54 Z" fill="{COAT_SHADE}"/>',
		f'<path d="M -78,-70 C -78,-80 -70,-86 -60,-86" fill="none" stroke="#ffffff" stroke-width="3" stroke-linecap="round" opacity="0.8"/>',
		# Saddle cloth with a gold star, then the little saddle.
		f'<path d="M -26,-92 L 14,-92 C 18,-80 18,-68 12,-60 L -22,-60 C -28,-68 -30,-80 -26,-92 Z" fill="{CLOTH}" {LINE}/>',
		f'<path d="M -22,-64 L 12,-64" stroke="{GOLD}" stroke-width="3" stroke-linecap="round"/>',
		'<path d="M -5,-84 L -2.6,-78.6 3,-78.2 -1.2,-74.6 0.2,-69 -5,-72 -10.2,-69 -8.8,-74.6 -13,-78.2 -7.4,-78.6 Z" '
		f'fill="{GOLD}" stroke="{CLOTH_DARK}" stroke-width="1"/>',
		f'<path d="M -22,-94 C -18,-102 -10,-100 -4,-96 C 2,-100 10,-102 14,-94 Z" fill="{SADDLE}" {LINE}/>',
	])


def head() -> str:
	neck = "M 24,-86 C 34,-110 50,-128 64,-136 L 86,-126 C 78,-112 66,-92 60,-70 C 48,-64 32,-70 24,-86 Z"
	face = ("M 60,-138 C 72,-152 94,-146 106,-124 C 114,-110 112,-98 100,-96 "
		"C 88,-94 78,-102 70,-110 C 62,-118 56,-128 60,-138 Z")
	mane = ("M 64,-144 C 50,-150 38,-140 40,-128 C 28,-126 24,-112 32,-104 C 20,-100 20,-86 30,-80 "
		"L 38,-90 C 44,-106 52,-122 66,-134 Z")
	return "\n".join([
		f'<path d="{neck}" fill="{COAT}" {LINE}/>',
		f'<path d="M 64,-136 C 52,-120 44,-104 40,-88" fill="none" stroke="{COAT_SHADE}" stroke-width="5" stroke-linecap="round"/>',
		f'<path d="M 66,-138 L 62,-158 L 78,-142 Z" fill="{COAT}" {LINE}/>',
		f'<path d="M 66,-142 L 64,-152 L 73,-143 Z" fill="{MANE_HI}"/>',
		f'<path d="{face}" fill="{COAT}" {LINE}/>',
		f'<ellipse cx="100" cy="-106" rx="11" ry="10" fill="{MUZZLE}" {LINE}/>',
		f'<ellipse cx="105" cy="-109" rx="2.2" ry="1.6" fill="{INK}"/>',
		f'<path d="M 96,-99 C 99,-97 103,-98 105,-100" fill="none" {LINE}/>',
		f'<ellipse cx="90" cy="-114" rx="5" ry="3" fill="#ff9cc4" opacity="0.7"/>',
		# Big kind eye with a highlight and lashes.
		f'<ellipse cx="81" cy="-125" rx="6" ry="7" fill="{INK}"/>',
		'<circle cx="83" cy="-128" r="2.4" fill="#ffffff"/>',
		'<circle cx="79" cy="-122" r="1.1" fill="#ffffff"/>',
		f'<path d="M 75,-130 L 71,-134 M 78,-132 L 76,-137 M 82,-132 L 82,-137" {LINE} stroke-width="1.8"/>',
		f'<path d="{mane}" fill="{MANE}" {LINE}/>',
		f'<path d="M 54,-136 C 46,-128 40,-116 38,-104" fill="none" stroke="{MANE_2}" stroke-width="5" stroke-linecap="round"/>',
		f'<path d="M 58,-142 C 52,-140 46,-134 46,-128" fill="none" stroke="{MANE_HI}" stroke-width="2.5" stroke-linecap="round"/>',
		# Forelock over the forehead.
		f'<path d="M 64,-146 C 74,-150 82,-144 84,-136 C 78,-140 72,-138 68,-134 Z" fill="{MANE}" {LINE}/>',
	])


def tail() -> str:
	shape = ("M -62,-90 C -86,-96 -106,-76 -102,-50 C -100,-36 -106,-28 -98,-20 "
		"C -88,-34 -84,-50 -78,-62 C -74,-72 -66,-76 -60,-78 Z")
	return "\n".join([
		f'<path d="{shape}" fill="{MANE}" {LINE}/>',
		f'<path d="M -70,-86 C -88,-84 -96,-66 -94,-46" fill="none" stroke="{MANE_2}" stroke-width="5" stroke-linecap="round"/>',
		f'<path d="M -66,-88 C -78,-90 -88,-82 -92,-72" fill="none" stroke="{MANE_HI}" stroke-width="2.5" stroke-linecap="round"/>',
	])


def leg() -> str:
	return "\n".join([
		f'<path d="M -8,-56 C -9,-40 -6,-26 -5,-12 L 5,-12 C 6,-26 9,-40 8,-56 Z" fill="{COAT}" {LINE}/>',
		f'<path d="M 3,-50 C 4,-36 3,-24 3,-14" fill="none" stroke="{COAT_SHADE}" stroke-width="3" stroke-linecap="round"/>',
		f'<path d="M -7,-14 C -8,-18 8,-18 7,-14 Z" fill="#ffffff" {LINE} stroke-width="1.6"/>',
		f'<rect x="-6.5" y="-13" width="13" height="12.5" rx="3" fill="{HOOF}" {LINE}/>',
	])


if __name__ == "__main__":
	os.makedirs(OUT, exist_ok=True)
	for name, fn in [("body", body), ("head", head), ("tail", tail), ("leg", leg)]:
		svg(name, fn())
		print(name)
