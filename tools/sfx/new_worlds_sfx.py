#!/usr/bin/env python3
"""Writes the sound effects of the Giant Garden and the Moon (worlds 7 and 8):
  grow.wav  magic seed sprouting: a rising "fwooop" with soft rustle and bells
  dig.wav   the mole-dino digging: a quick crunchy soil rumble
  ufo.wav   the flying saucer: a wobbly theremin "wee-oo"
  boing.wav a moon ball sent back: a soft rubbery boing
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/new_worlds_sfx.py
"""
import os
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")


def save(name: str, x: np.ndarray) -> None:
	x = x / (np.max(np.abs(x)) + 1e-9) * 0.8
	n = len(x)
	ramp = int(0.01 * SR)
	x[:ramp] *= np.linspace(0, 1, ramp)
	x[n - ramp:] *= np.linspace(1, 0, ramp)
	with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(SR)
		w.writeframes((x * 32767).astype("<i2").tobytes())


def smooth(x: np.ndarray, k: int) -> np.ndarray:
	return np.convolve(x, np.ones(k) / k, mode="same")


def grow() -> np.ndarray:
	rng = np.random.default_rng(7)
	dur = 1.1
	t = np.arange(int(dur * SR)) / SR
	f = 180 * (2 ** (t / dur * 2.2))
	ph = np.cumsum(f) / SR
	body = np.sin(2 * np.pi * ph) * 0.5 + 0.25 * np.sin(4 * np.pi * ph)
	env = np.minimum(1, t / 0.05) * np.exp(-t * 1.6)
	rustle = smooth(rng.uniform(-1, 1, len(t)), 6) * np.exp(-t * 3) * 0.35
	out = body * env + rustle
	for i, note in enumerate([72, 76, 79, 84]):
		start = int((0.35 + i * 0.12) * SR)
		tt = t[: len(t) - start]
		fr = 440 * 2 ** ((note - 69) / 12)
		out[start:] += 0.28 * np.exp(-tt * 9) * np.sin(2 * np.pi * fr * tt)
	return out


def dig() -> np.ndarray:
	rng = np.random.default_rng(11)
	dur = 0.45
	t = np.arange(int(dur * SR)) / SR
	out = np.zeros_like(t)
	for i in range(6):
		start = int(i * 0.06 * SR)
		n = int(0.05 * SR)
		burst = smooth(rng.uniform(-1, 1, n), 18) * np.exp(-np.arange(n) / SR * 60)
		out[start:start + n] += burst * (1 - i * 0.1)
	out += 0.4 * np.sin(2 * np.pi * 70 * t) * np.exp(-t * 6)
	return out


def ufo() -> np.ndarray:
	dur = 0.9
	t = np.arange(int(dur * SR)) / SR
	f = 620 + 260 * np.sin(2 * np.pi * 5.5 * t) - 200 * t
	ph = np.cumsum(f) / SR
	return np.sin(2 * np.pi * ph) * np.minimum(1, t / 0.05) * np.exp(-t * 1.5) * (0.8 + 0.2 * np.sin(2 * np.pi * 11 * t))


def boing() -> np.ndarray:
	dur = 0.5
	t = np.arange(int(dur * SR)) / SR
	f = 160 + 340 * np.exp(-t * 9) + 30 * np.sin(2 * np.pi * 14 * t) * np.exp(-t * 4)
	ph = np.cumsum(f) / SR
	return (np.sin(2 * np.pi * ph) + 0.3 * np.sin(4 * np.pi * ph)) * np.exp(-t * 5)


if __name__ == "__main__":
	for name, fn in [("grow", grow), ("dig", dig), ("ufo", ufo), ("boing", boing)]:
		save(name, fn())
		print(name)
