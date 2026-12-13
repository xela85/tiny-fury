#!/usr/bin/env python3
"""Writes assets/audio/sfx/ice_break.wav: a short crystal "tiling!" for the
breakable ice blocks of the Banquise (a soft crack, then bright glassy pings
that ring out). Deterministic (fixed seed).

    python3 tools/sfx/ice_break.py
"""
import os
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "sfx", "ice_break.wav")


def main() -> None:
	rng = np.random.default_rng(31)
	dur = 0.55
	t = np.arange(int(dur * SR)) / SR
	out = np.zeros_like(t)
	# Crack: a 25 ms burst of filtered noise.
	n = int(0.025 * SR)
	crack = rng.uniform(-1, 1, n)
	crack = np.convolve(crack, np.ones(3) / 3, mode="same") * np.linspace(1, 0, n) ** 2
	out[:n] += 0.9 * crack
	# Glassy pings: high partials with fast decays, scattered over 0.2 s.
	for i in range(9):
		start = int(rng.uniform(0.0, 0.2) * SR) if i else 0
		f = rng.uniform(1800, 4200)
		tt = t[: len(t) - start]
		env = np.exp(-tt * rng.uniform(14, 26))
		ping = np.sin(2 * np.pi * f * tt) + 0.35 * np.sin(2 * np.pi * f * 2.76 * tt)
		out[start:] += 0.32 * env * ping
	out *= np.minimum(1.0, (len(t) - np.arange(len(t))) / (0.05 * SR))
	out = out / np.max(np.abs(out)) * 0.8
	data = (out * 32767).astype("<i2").tobytes()
	with wave.open(OUT, "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(SR)
		w.writeframes(data)
	print("wrote", OUT)


if __name__ == "__main__":
	main()
