"""Shared drawing helpers for the dinosaur enemy rigs (raptor, pterodactyl, T-Rex).

Same style as tools/heroine_svg.py: thick dark outline, flat bright colours,
big eyes. Every helper returns a plain SVG snippet string.

The key trick is `blob()`: several overlapping shapes are drawn twice, first
as fat dark silhouettes, then filled on top, so they merge into one body with
a single clean outline (head + neck + body + tail, ...).
"""
from __future__ import annotations

import math
from pathlib import Path

INK = "#2b1a12"
WHITE = "#ffffff"
BLUSH = "#ff8f8f"
STAR = "#ffe14d"
TONGUE = "#ff7b8a"
MOUTH = "#7a2230"
HEART = "#ff5c8a"

Point = tuple[float, float]


def f(v: float) -> str:
	return ("%.1f" % v).rstrip("0").rstrip(".")


def pts(points: list[Point]) -> str:
	return " ".join("%s,%s" % (f(x), f(y)) for x, y in points)


def _with(shape: str, attrs: str) -> str:
	assert shape.endswith("/>"), shape
	return shape[:-2] + " " + attrs + "/>"


# --- primitive shapes (no paint attributes: blob() adds them) ---------------

def ellipse(cx: float, cy: float, rx: float, ry: float, rot: float = 0.0) -> str:
	t = ' transform="rotate(%s %s %s)"' % (f(rot), f(cx), f(cy)) if rot else ""
	return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s"%s/>' % (f(cx), f(cy), f(rx), f(ry), t)


def circle(cx: float, cy: float, r: float) -> str:
	return '<circle cx="%s" cy="%s" r="%s"/>' % (f(cx), f(cy), f(r))


def path(d: str) -> str:
	return '<path d="%s"/>' % d


def poly(points: list[Point]) -> str:
	return '<polygon points="%s"/>' % pts(points)


def blob(shapes: list[str], fill: str, out: float) -> str:
	"""Merge shapes into one outlined silhouette of colour `fill`."""
	s = "".join(_with(sh, 'fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"' % (INK, INK, f(out * 2))) for sh in shapes)
	s += "".join(_with(sh, 'fill="%s"' % fill) for sh in shapes)
	return s


def flat(shapes: list[str], fill: str, opacity: float = 1.0) -> str:
	"""Shapes filled with no outline (belly patches, spots, shading)."""
	o = ' opacity="%s"' % f(opacity) if opacity < 1.0 else ""
	return "".join(_with(sh, 'fill="%s"%s' % (fill, o)) for sh in shapes)


def outlined(shape: str, fill: str, width: float) -> str:
	return _with(shape, 'fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"' % (fill, INK, f(width)))


def line(d: str, color: str, width: float, opacity: float = 1.0) -> str:
	o = ' opacity="%s"' % f(opacity) if opacity < 1.0 else ""
	return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"%s/>' % (
		d, color, f(width), o)


def limb(a: Point, b: Point, c: Point, color: str, width: float, out: float) -> str:
	"""A bendy limb: dark wide stroke under a coloured one (as in heroine_svg)."""
	d = "M%s %s Q%s %s %s %s" % (f(a[0]), f(a[1]), f(b[0]), f(b[1]), f(c[0]), f(c[1]))
	return line(d, INK, width + out * 2) + line(d, color, width)


# --- faces --------------------------------------------------------------------

def eye(cx: float, cy: float, rx: float, ry: float, kind: str = "normal", look: Point = (-1.0, 0.6), lw: float = 2.2) -> str:
	"""A big cartoon eye. kinds: normal, wide, squeeze_l, squeeze_r, swirl, happy, closed."""
	if kind in ("squeeze_l", "squeeze_r"):
		# > or < shaped squeezed eye. squeeze_l opens to the left: "<".
		d = -1 if kind == "squeeze_l" else 1
		w, h = rx * 0.9, ry * 0.6
		return line("M%s %s L%s %s L%s %s" % (f(cx - d * w), f(cy - h), f(cx + d * w * 0.7), f(cy), f(cx - d * w), f(cy + h)), INK, lw * 1.3)
	if kind == "happy":
		return line("M%s %s Q%s %s %s %s" % (f(cx - rx), f(cy + ry * 0.2), f(cx), f(cy - ry * 0.9), f(cx + rx), f(cy + ry * 0.2)), INK, lw * 1.3)
	if kind == "closed":
		return line("M%s %s Q%s %s %s %s" % (f(cx - rx), f(cy), f(cx), f(cy + ry * 0.6), f(cx + rx), f(cy)), INK, lw * 1.3)
	s = outlined(ellipse(cx, cy, rx, ry), WHITE, lw)
	if kind == "swirl":
		# A spiral, dizzy-cartoon style.
		p = []
		r_max = min(rx, ry) * 0.85
		for i in range(40):
			t = i / 39.0
			a = t * math.pi * 4.2
			r = r_max * t
			p.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
		s += '<polyline points="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % (
			pts(p), INK, f(lw * 0.8))
		return s
	pr = min(rx, ry) * (0.62 if kind == "normal" else 0.48)
	px = cx + look[0] * (rx - pr) * 0.75
	py = cy + look[1] * (ry - pr) * 0.75
	s += '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (f(px), f(py), f(pr), INK)
	s += '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (f(px + pr * 0.35), f(py - pr * 0.42), f(pr * 0.4), WHITE)
	s += '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (f(px - pr * 0.4), f(py + pr * 0.4), f(pr * 0.17), WHITE)
	return s


def brow(x0: float, y0: float, x1: float, y1: float, width: float) -> str:
	return line("M%s %s L%s %s" % (f(x0), f(y0), f(x1), f(y1)), INK, width)


def blush(cx: float, cy: float, rx: float, ry: float, opacity: float = 0.7) -> str:
	return flat([ellipse(cx, cy, rx, ry)], BLUSH, opacity)


# --- cartoon effects ------------------------------------------------------------

def star(x: float, y: float, r: float, lw: float = 1.8) -> str:
	p = []
	for i in range(10):
		a = math.radians(-90 + i * 36)
		rr = r if i % 2 == 0 else r * 0.47
		p.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
	return outlined(poly(p), STAR, lw)


def heart(x: float, y: float, s: float, lw: float = 2.0) -> str:
	d = "M%s %s C%s %s %s %s %s %s C%s %s %s %s %s %s Z" % (
		f(x), f(y + s * 0.9),
		f(x - s * 1.3), f(y + s * 0.1), f(x - s * 0.7), f(y - s * 0.9), f(x), f(y - s * 0.3),
		f(x + s * 0.7), f(y - s * 0.9), f(x + s * 1.3), f(y + s * 0.1), f(x), f(y + s * 0.9))
	return outlined(path(d), HEART, lw)


def puff(x: float, y: float, s: float, lw: float = 2.0) -> str:
	"""Little white dust/steam cloud."""
	d = "M-7 3 Q-11 3 -10 -1 Q-11 -6 -5 -6 Q-3 -11 2 -9 Q7 -11 8 -5 Q12 -3 9 2 Q8 5 3 4 Q0 7 -3 4 Q-5 6 -7 3 Z"
	return '<g transform="translate(%s %s) scale(%s)">%s</g>' % (f(x), f(y), f(s), outlined(path(d), WHITE, lw / s))


def squash(content: str, cx: float, ground: float, sx: float, sy: float) -> str:
	"""Squash/stretch a group around a point on the ground line."""
	return '<g transform="translate(%s %s) scale(%s %s) translate(%s %s)">%s</g>' % (
		f(cx), f(ground), f(sx), f(sy), f(-cx), f(-ground), content)


def rotate(content: str, deg: float, cx: float, cy: float) -> str:
	if not deg:
		return content
	return '<g transform="rotate(%s %s %s)">%s</g>' % (f(deg), f(cx), f(cy), content)


def translate(content: str, dx: float, dy: float) -> str:
	if not dx and not dy:
		return content
	return '<g transform="translate(%s %s)">%s</g>' % (f(dx), f(dy), content)


def document(size: int, name: str, generator: str, parts: list[str]) -> str:
	return (
		'<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">\n'
		"<!-- Tiny Fury %s. CC0, made for Tiny Fury. Generated by %s -->\n" % (size, size, size, size, name, generator)
		+ "\n".join(p for p in parts if p)
		+ "\n</svg>\n"
	)


def write_frames(out: Path, frames: dict[str, str]) -> None:
	out.mkdir(parents=True, exist_ok=True)
	for name, svg in frames.items():
		(out / (name + ".svg")).write_text(svg)
		print("wrote", out / (name + ".svg"))
