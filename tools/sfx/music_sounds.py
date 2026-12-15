#!/usr/bin/env python3
"""Soft sounds of the Music world (Pays de la Musique):
  note.wav      one wooden marimba note (C5). The game plays it at other pitches
                (xylophone keys, the four coloured drums of the boss).
  drum_boom.wav a bouncy drum: a round, low "boum" with a soft skin wobble
  honk.wav      the Maestro (a crested dino) sings through his crest: a warm "bwooo"
  cheer.wav     the Maestro is delighted: soft claps and a rising chime
Everything is low-passed with a soft attack: nothing sharp, nothing loud.
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/music_sounds.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from world_sounds import SR, add, bell, lowpass, save, tone, tvec  # noqa: E402


def note() -> np.ndarray:
	"""Marimba: a sine with its wooden overtones (x4 and x10), quick decay."""
	dur = 0.9
	t = tvec(dur)
	f = 523.25
	env = np.minimum(1, t / 0.006)
	x = np.sin(2 * np.pi * f * t) * np.exp(-t * 4.5)
	x += 0.35 * np.sin(2 * np.pi * f * 4.0 * t) * np.exp(-t * 16)
	x += 0.08 * np.sin(2 * np.pi * f * 9.9 * t) * np.exp(-t * 40)
	x += 0.25 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 7)
	return x * env


def drum_boom() -> np.ndarray:
	rng = np.random.default_rng(31)
	out = np.zeros(int(0.7 * SR))
	t = tvec(0.6)
	f = 70 + 90 * np.exp(-t * 9)
	add(out, tone(t, f, (1.0, 0.3)) * np.minimum(1, t / 0.008) * np.exp(-t * 6), 0.0)
	t = tvec(0.05)
	add(out, lowpass(rng.uniform(-1, 1, len(t)), 18) * np.exp(-t * 80) * 0.6, 0.0)  # soft mallet
	t = tvec(0.4)
	add(out, tone(t, 300 + 120 * np.sin(2 * np.pi * 9 * t), (1.0,)) * np.minimum(1, t / 0.03) * np.exp(-t * 9) * 0.18, 0.05)
	return out


def honk() -> np.ndarray:
	"""Warm, slightly nasal horn with a gentle vibrato and a little rise."""
	dur = 0.9
	t = tvec(dur)
	f = 196 * (1 + 0.06 * np.minimum(1, t / 0.25)) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))
	env = np.minimum(1, t / 0.09) * np.minimum(1, (dur - t) / 0.25)
	x = tone(t, f, (1.0, 0.55, 0.35, 0.2, 0.1)) * env
	return lowpass(lowpass(x, 9), 5)


def cheer() -> np.ndarray:
	rng = np.random.default_rng(41)
	out = np.zeros(int(1.4 * SR))
	for i in range(14):
		t = tvec(0.05)
		clap = lowpass(rng.uniform(-1, 1, len(t)), 6) * np.exp(-t * 70)
		add(out, clap * rng.uniform(0.5, 0.9), 0.02 + i * 0.07 + rng.uniform(0, 0.03))
	for i, fr in enumerate([523.25, 659.25, 783.99, 1046.5]):
		add(out, bell(0.6, fr, 6) * 0.35, 0.1 + i * 0.12)
	return out


if __name__ == "__main__":
	for name, fn in [("note", note), ("drum_boom", drum_boom), ("honk", honk), ("cheer", cheer)]:
		save(name, fn())
		print(name)
