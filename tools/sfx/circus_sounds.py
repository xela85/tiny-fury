#!/usr/bin/env python3
"""Soft sounds of the Circus world (world 11):
  cannon.wav  a confetti cannon: a round, padded "POUF" (low thump, no
              crack), a puff of air and a little sparkle of paper.
Low-passed with a soft attack: nothing sharp, nothing loud.
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/circus_sounds.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from world_sounds import add, bell, lowpass, save, tone, tvec  # noqa: E402


def cannon() -> np.ndarray:
	rng = np.random.default_rng(17)
	out = np.zeros(int(0.9 * 44100))
	t = tvec(0.35)
	thump = tone(t, 70 + 90 * np.exp(-t * 25), (1.0, 0.5, 0.2)) * np.minimum(1, t / 0.006) * np.exp(-t * 11)
	add(out, thump, 0.0)
	t = tvec(0.45)
	puff = lowpass(lowpass(rng.uniform(-1, 1, len(t)), 10), 6) * np.minimum(1, t / 0.01) * np.exp(-t * 9) * 0.6
	add(out, puff, 0.0)
	for i, f in enumerate([1318.5, 1760.0, 2093.0]):
		add(out, bell(0.35, f, 12) * 0.12, 0.08 + i * 0.05)
	return out


if __name__ == "__main__":
	save("cannon", cannon(), 0.55)
	print("cannon")
