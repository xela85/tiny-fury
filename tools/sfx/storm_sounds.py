#!/usr/bin/env python3
"""Sounds of the final boss (the Nuagosaure and his storm):
  inflate.wav  he swallows air: three rubbery gulps, each higher
  deflate.wav  he is let go like a balloon: a silly wobbling "pfffrrrrt"
  thunder.wav  a soft, round, far-away rumble
Low-passed with a soft attack: nothing sharp, nothing scary.
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/storm_sounds.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from menage_sounds import noise, swell  # noqa: E402
from world_sounds import SR, add, save, tone, tvec  # noqa: E402


def inflate() -> np.ndarray:
	out = np.zeros(int(1.1 * SR))
	for i in range(3):
		t = tvec(0.32)
		x = t / 0.32
		env = swell(t, 0.05, 0.1)
		f = (150 + 70 * i) * (1 + 0.8 * x ** 1.5)
		add(out, tone(t, f, (1.0, 0.45, 0.2)) * env * 0.6, i * 0.36)
		add(out, noise(len(t), 20 + i, 10) * env * x * 0.4, i * 0.36)
	return out


def deflate() -> np.ndarray:
	t = tvec(1.95)
	x = t / t[-1]
	# Flapping rubber: a buzz whose pitch wobbles and climbs, cut by a fast flutter.
	f = 105 + 70 * x + 26 * np.sin(2 * np.pi * (3 + 3 * x) * t)
	buzz = tone(t, f, (1.0, 0.8, 0.6, 0.45, 0.3, 0.2))
	flutter = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(24 + 20 * x) / SR)
	out = buzz * flutter * 0.4 + noise(len(t), 31, 6) * 0.35
	return out * np.minimum(1, t / 0.03) * (1 - x) ** 0.5


def thunder() -> np.ndarray:
	t = tvec(1.5)
	n = noise(len(t), 41, 160) * 0.9 + noise(len(t), 42, 60) * 0.35
	roll = 0.65 + 0.35 * np.sin(2 * np.pi * 5.5 * t + 1.2 * np.sin(2 * np.pi * 1.7 * t))
	return n * roll * np.minimum(1, t / 0.04) * np.exp(-t * 2.4)


if __name__ == "__main__":
	save("inflate", inflate(), 0.45)
	save("deflate", deflate(), 0.5)
	save("thunder", thunder(), 0.6)
