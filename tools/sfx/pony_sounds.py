#!/usr/bin/env python3
"""Soft sounds of the Pony world (world 10, the riding school):
  neigh.wav     the pony's happy whinny: a fluttering voice going up then down
  clop.wav      two hooves on grass: a round wooden "clip-clop"
  bar_knock.wav a jump bar knocked down: a hollow wooden "tonk" and a soft roll
  bar_clear.wav a bar cleared: a rising two-note chime with a sparkle
  plop.wav      a dropping: a silly soft "ploup" with a little squelch
  whoosh.wav    the skipping rope going round: a soft airy "fwoo"
Everything is low-passed with a soft attack: nothing sharp, nothing loud.
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/pony_sounds.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from world_sounds import SR, add, bell, lowpass, save, tone, tvec  # noqa: E402


def neigh() -> np.ndarray:
	"""A cartoon whinny: pitch climbs, then flutters down (fast vibrato)."""
	dur = 1.1
	t = tvec(dur)
	u = t / dur
	contour = 520 + 380 * np.sin(np.pi * np.minimum(1, u * 2.2)) * (1 - u) + 120 * (1 - u)
	flutter = 1 + 0.07 * np.sin(2 * np.pi * (11 + 8 * u) * t)
	env = np.minimum(1, t / 0.05) * np.minimum(1, (dur - t) / 0.3) * (0.7 + 0.3 * np.sin(2 * np.pi * 9 * t) ** 2)
	x = tone(t, contour * flutter, (1.0, 0.6, 0.35, 0.2, 0.1)) * env
	rng = np.random.default_rng(3)
	x += lowpass(rng.uniform(-1, 1, len(t)), 12) * env * 0.12  # breath
	# A little snort at the end.
	out = np.zeros(int(1.35 * SR))
	add(out, lowpass(lowpass(x, 6), 4), 0.0)
	ts = tvec(0.18)
	add(out, lowpass(rng.uniform(-1, 1, len(ts)), 20) * np.minimum(1, ts / 0.02) * np.exp(-ts * 18) * 0.5, 1.1)
	return out


def _hoof(seed: int) -> np.ndarray:
	rng = np.random.default_rng(seed)
	t = tvec(0.12)
	body = tone(t, 330 + 160 * np.exp(-t * 60), (1.0, 0.4)) * np.exp(-t * 45)
	click = lowpass(rng.uniform(-1, 1, len(t)), 5) * np.exp(-t * 120) * 0.5
	return (body + click) * np.minimum(1, t / 0.002)


def clop() -> np.ndarray:
	out = np.zeros(int(0.35 * SR))
	add(out, _hoof(1), 0.0)
	add(out, _hoof(2) * 0.8, 0.13)
	return out


def bar_knock() -> np.ndarray:
	rng = np.random.default_rng(9)
	out = np.zeros(int(0.9 * SR))
	t = tvec(0.4)
	add(out, tone(t, 180 + 60 * np.exp(-t * 30), (1.0, 0.5, 0.3)) * np.minimum(1, t / 0.003) * np.exp(-t * 14), 0.0)
	for i in range(5):  # the bar bounces and rolls on the grass
		tt = tvec(0.08)
		add(out, tone(tt, 240 - i * 15, (1.0, 0.3)) * np.exp(-tt * 50) * (0.45 - i * 0.07), 0.18 + i * 0.1 - i * i * 0.006)
	t = tvec(0.6)
	add(out, lowpass(rng.uniform(-1, 1, len(t)), 30) * np.exp(-t * 6) * 0.08, 0.15)
	return out


def bar_clear() -> np.ndarray:
	out = np.zeros(int(0.9 * SR))
	add(out, bell(0.6, 783.99, 7) * 0.5, 0.0)
	add(out, bell(0.7, 1174.66, 6) * 0.5, 0.11)
	add(out, bell(0.5, 1567.98, 9) * 0.25, 0.2)
	return out


def plop() -> np.ndarray:
	"""A round bubbly "ploup": a quick falling pitch, then a tiny wet wobble."""
	t = tvec(0.34)
	f = 520 * np.exp(-t * 9) + 110
	body = tone(t, f, (1.0, 0.2)) * np.exp(-t * 11)
	t2 = tvec(0.12)
	wob = tone(t2, 190 + 60 * np.sin(2 * np.pi * 28 * t2), (1.0, 0.15)) * np.exp(-t2 * 22)
	out = np.zeros(len(t))
	add(out, body, 0.0)
	add(out, wob * 0.5, 0.17)
	return out


def whoosh() -> np.ndarray:
	rng = np.random.default_rng(21)
	dur = 0.6
	t = tvec(dur)
	env = np.sin(np.pi * t / dur) ** 2
	x = rng.uniform(-1, 1, len(t))
	# A band that sweeps: two smoothing passes of changing strength.
	x = lowpass(x, 8) - lowpass(x, 40) * 0.6
	return lowpass(x, 3) * env


if __name__ == "__main__":
	for name, fn in [("neigh", neigh), ("clop", clop), ("bar_knock", bar_knock), ("bar_clear", bar_clear),
			("plop", plop), ("whoosh", whoosh)]:
		# Hooves clop all along the gallop: keep them quiet.
		save(name, fn(), 0.28 if name == "clop" else 0.55)
		print(name)
