#!/usr/bin/env python3
"""Soft sounds of the Clock world (world 12, the giant cuckoo clock):
  rewind.wav       she starts rewinding time: a "vwoooop" swept down and back
                   (a reversed bell swell) with fast little backwards ticks
  rewind_stop.wav  time flows again: a soft wooden "tok" and a bright chime
  tick.wav         one soft clock tick (gears, pendulums)
  cuckoo.wav       the cuckoo's two-note call (a wooden flute, falling third)
  gear_lock.wav    a golden gear clicks into its lock: ratchet "trrr-clac" + chime
  crumble.wav      a clock-face floor falls apart: soft wooden clatter
  egg_back.wav     an egg flies back into the cuckoo's beak: "gloup!" + hiccup
  tape.wav         LOOP while she rewinds: a cassette rewinding (hiss, motor
                   whine that warbles, the reels' wobble, little squeaks);
                   every cycle fits the 2 s loop exactly, so it never clicks
Low-passed with a soft attack: nothing sharp, nothing loud.
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/clock_sounds.py
"""
import os
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from world_sounds import SR, add, bell, lowpass, save, tone, tvec  # noqa: E402


def _tick(rng, f=1800.0, amp=1.0) -> np.ndarray:
	t = tvec(0.08)
	click = lowpass(rng.uniform(-1, 1, len(t)), 4) * np.exp(-t * 90)
	body = tone(t, f, (1.0, 0.3)) * np.exp(-t * 60) * 0.5
	wood = tone(t, f * 0.31, (1.0, 0.4)) * np.exp(-t * 45) * 0.6
	return (click * 0.4 + body + wood) * amp


def rewind() -> np.ndarray:
	rng = np.random.default_rng(3)
	dur = 0.9
	out = np.zeros(int(dur * SR))
	t = tvec(dur)
	# A bell played backwards: swells up, then cut.
	f = 660.0 * (1.0 - 0.35 * t / dur)
	swell = tone(t, f, (1.0, 0.4, 0.15)) * (t / dur) ** 2.5
	add(out, swell * 0.8, 0.0)
	# Whoosh rising.
	noise = lowpass(lowpass(rng.uniform(-1, 1, len(t)), 18), 9) * (t / dur) ** 1.5
	add(out, noise * 0.5, 0.0)
	# Ticks speeding up (time racing backwards).
	at = 0.05
	gap = 0.14
	while at < dur - 0.08:
		add(out, _tick(rng, 2200.0, 0.35), at)
		at += gap
		gap = max(0.045, gap * 0.82)
	return out


def rewind_stop() -> np.ndarray:
	rng = np.random.default_rng(5)
	out = np.zeros(int(0.7 * SR))
	add(out, _tick(rng, 1200.0, 1.0), 0.0)
	add(out, bell(0.6, 1318.5, 7) * 0.35, 0.03)
	add(out, bell(0.5, 1975.5, 9) * 0.18, 0.09)
	return out


def tick() -> np.ndarray:
	return _tick(np.random.default_rng(7), 1700.0, 1.0)


def cuckoo() -> np.ndarray:
	out = np.zeros(int(0.85 * SR))
	for at, f in [(0.0, 784.0), (0.32, 622.25)]:
		t = tvec(0.42)
		e = np.minimum(1, t / 0.03) * np.exp(-t * 6.5)
		vib = 1.0 + 0.006 * np.sin(2 * np.pi * 5.5 * t)
		note = tone(t, f * vib, (1.0, 0.18, 0.06)) * e
		breath = lowpass(np.random.default_rng(int(f)).uniform(-1, 1, len(t)), 14) * e * 0.08
		add(out, note + breath, at)
	return out


def gear_lock() -> np.ndarray:
	rng = np.random.default_rng(11)
	out = np.zeros(int(1.1 * SR))
	for i in range(7):
		add(out, _tick(rng, 1500.0 + i * 90, 0.45), i * 0.045)
	t = tvec(0.25)
	add(out, tone(t, 140, (1.0, 0.5)) * np.exp(-t * 18), 0.33)
	for i, f in enumerate([1046.5, 1318.5, 1568.0, 2093.0]):
		add(out, bell(0.6, f, 7) * 0.22, 0.38 + i * 0.07)
	return out


def crumble() -> np.ndarray:
	rng = np.random.default_rng(13)
	out = np.zeros(int(0.9 * SR))
	for i in range(9):
		add(out, _tick(rng, rng.uniform(500, 900), rng.uniform(0.3, 0.7)), rng.uniform(0, 0.5))
	t = tvec(0.6)
	add(out, lowpass(rng.uniform(-1, 1, len(t)), 30) * np.exp(-t * 6) * 0.6, 0.0)
	return out


def egg_back() -> np.ndarray:
	out = np.zeros(int(0.8 * SR))
	t = tvec(0.3)
	gulp = tone(t, 180 + 380 * np.exp(-t * 14), (1.0, 0.4)) * np.minimum(1, t / 0.01) * np.exp(-t * 10)
	add(out, gulp, 0.0)
	t = tvec(0.18)
	hic = tone(t, 900 + 500 * (t / 0.18), (1.0, 0.25)) * np.minimum(1, t / 0.01) * np.exp(-t * 16)
	add(out, hic * 0.6, 0.32)
	add(out, bell(0.4, 1568.0, 9) * 0.2, 0.36)
	return out


def tape() -> np.ndarray:
	"""2 s seamless loop: whole numbers of cycles of every periodic part."""
	rng = np.random.default_rng(12)
	dur = 2.0
	t = tvec(dur)
	n = len(t)
	# Hiss: smoothed noise (noise has no seam to hear).
	hiss = lowpass(rng.uniform(-1, 1, n), 6)
	# Reels wobble at 7 Hz (14 cycles), motor whine warbling 1.1 kHz <-> 1.3 kHz at 3 Hz.
	wob = 0.65 + 0.35 * np.sin(2 * np.pi * 7.0 * t)
	whine_f = 1200.0 + 100.0 * np.sin(2 * np.pi * 3.0 * t)
	whine = tone(t, whine_f, (1.0, 0.35, 0.12))
	hum = tone(t, 110.0, (1.0, 0.5, 0.3)) * 0.5
	out = hiss * 0.35 * wob + whine * 0.22 * wob + hum * 0.25
	# Little squeaks of the tape (6 per loop), placed away from the ends.
	for k in range(6):
		at = 0.15 + k * 0.29 + rng.uniform(0, 0.05)
		st = tvec(0.07)
		sq = tone(st, 2600 + 900 * st / 0.07, (1.0, 0.3)) * np.sin(np.pi * st / 0.07) ** 2
		add(out, sq * 0.18, at)
	return out


if __name__ == "__main__":
	for name, fn, peak in [("rewind", rewind, 0.5), ("rewind_stop", rewind_stop, 0.45), ("tick", tick, 0.35),
			("cuckoo", cuckoo, 0.55), ("gear_lock", gear_lock, 0.5), ("crumble", crumble, 0.5),
			("egg_back", egg_back, 0.55)]:
		save(name, fn(), peak)
		print(name)
	# The loop: no fade in/out (it would dip at every turn).
	x = tape()
	x = x / (np.max(np.abs(x)) + 1e-9) * 0.32
	with wave.open(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx", "tape.wav"), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(SR)
		w.writeframes((x * 32767).astype("<i2").tobytes())
	print("tape")
