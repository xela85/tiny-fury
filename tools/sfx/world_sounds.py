#!/usr/bin/env python3
"""Soft sound effects for the recent worlds (Candy Land, Garden, Moon, Beach, Clouds):
  lever.wav      candy lever: a gentle wooden "tok" and a two-note chime
  belt_turn.wav  conveyor belt turning around: a soft ratchet "trrr-ouuum"
  candy_drop.wav a candy leaves its jar: a rounded "plink-oop"
  munch.wav      the greedy baby eats: three soft squishy "nom"s with a happy hum
  bubble.wav     entering a low-gravity bubble: a floating "bloop" with a shimmer
  mole_peek.wav  the mole peeks out of its hill: a squeaky "pwip"
  balloon_pop.wav a balloon of the cloud dino pops: a rubbery "pff-pop" with a sparkle
  tide_swell.wav the tide turning / a wave coming: a slow filtered swoosh
Everything is low-passed and has a slow attack: nothing sharp, nothing loud.
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/world_sounds.py
"""
import os
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")


def tvec(dur: float) -> np.ndarray:
	return np.arange(int(dur * SR)) / SR


def lowpass(x: np.ndarray, k: int) -> np.ndarray:
	return np.convolve(x, np.ones(k) / k, mode="same")


def tone(t: np.ndarray, freq, harmonics=(1.0, 0.25)) -> np.ndarray:
	f = freq if isinstance(freq, np.ndarray) else np.full_like(t, freq)
	ph = np.cumsum(f) / SR
	return sum(a * np.sin(2 * np.pi * (i + 1) * ph) for i, a in enumerate(harmonics))


def add(out: np.ndarray, x: np.ndarray, at: float) -> None:
	s = int(at * SR)
	n = min(len(x), len(out) - s)
	if n > 0:
		out[s:s + n] += x[:n]


def bell(dur: float, freq: float, decay: float) -> np.ndarray:
	t = tvec(dur)
	return np.minimum(1, t / 0.004) * np.exp(-t * decay) * (np.sin(2 * np.pi * freq * t) + 0.2 * np.sin(2 * np.pi * freq * 2.76 * t))


def save(name: str, x: np.ndarray, peak=0.55) -> None:
	x = lowpass(x, 3)
	x = x / (np.max(np.abs(x)) + 1e-9) * peak
	n = len(x)
	r = int(0.012 * SR)
	x[:r] *= np.linspace(0, 1, r)
	x[n - r:] *= np.linspace(1, 0, r)
	with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(SR)
		w.writeframes((x * 32767).astype("<i2").tobytes())


def lever() -> np.ndarray:
	out = np.zeros(int(0.7 * SR))
	t = tvec(0.12)
	add(out, np.sin(2 * np.pi * 200 * t) * np.exp(-t * 40) * 0.8, 0.0)  # wooden tok
	add(out, bell(0.5, 659.3, 7) * 0.5, 0.06)
	add(out, bell(0.5, 880.0, 7) * 0.45, 0.16)
	return out


def belt_turn() -> np.ndarray:
	rng = np.random.default_rng(3)
	out = np.zeros(int(0.65 * SR))
	for i in range(7):  # soft ratchet ticks, slowing down
		t = tvec(0.04)
		tick = lowpass(rng.uniform(-1, 1, len(t)), 30) * np.exp(-t * 90)
		add(out, tick * 1.4, i * (0.04 + 0.012 * i))
	t = tvec(0.6)
	f = 150 - 70 * (t / 0.6)
	add(out, tone(t, f) * np.minimum(1, t / 0.08) * np.exp(-t * 4) * 0.35, 0.05)
	return out


def candy_drop() -> np.ndarray:
	t = tvec(0.35)
	f = 900 * np.exp(-t * 3.0) + 350
	return tone(t, f, (1.0, 0.15)) * np.minimum(1, t / 0.01) * np.exp(-t * 9)


def munch() -> np.ndarray:
	rng = np.random.default_rng(5)
	out = np.zeros(int(1.0 * SR))
	for i in range(3):
		t = tvec(0.16)
		f = (330 - i * 30) * np.exp(-t * 6) + 150
		nom = tone(t, f, (1.0, 0.3)) * np.minimum(1, t / 0.02) * np.exp(-t * 14)
		nom += lowpass(rng.uniform(-1, 1, len(t)), 25) * np.exp(-t * 25) * 0.5
		add(out, nom, i * 0.2)
	t = tvec(0.45)
	hum = tone(t, 392 + 20 * np.sin(2 * np.pi * 6 * t), (1.0, 0.2)) * np.minimum(1, t / 0.08) * np.exp(-t * 4)
	add(out, hum * 0.35, 0.55)
	return out


def bubble() -> np.ndarray:
	out = np.zeros(int(0.8 * SR))
	t = tvec(0.28)
	f = 300 + 550 * (1 - np.exp(-t * 12))
	add(out, tone(t, f, (1.0, 0.1)) * np.minimum(1, t / 0.02) * np.exp(-t * 9), 0.0)
	for i, fr in enumerate([1318.5, 1568.0, 2093.0]):
		add(out, bell(0.4, fr, 11) * 0.18, 0.12 + i * 0.08)
	return out


def mole_peek() -> np.ndarray:
	rng = np.random.default_rng(9)
	out = np.zeros(int(0.4 * SR))
	t = tvec(0.1)
	add(out, lowpass(rng.uniform(-1, 1, len(t)), 40) * np.exp(-t * 40) * 1.2, 0.0)  # soil
	t = tvec(0.25)
	f = 500 + 450 * np.sin(np.pi * np.minimum(1, t / 0.18))
	add(out, tone(t, f, (1.0, 0.2)) * np.minimum(1, t / 0.015) * np.exp(-t * 11) * 0.7, 0.07)
	return out


def balloon_pop() -> np.ndarray:
	rng = np.random.default_rng(13)
	out = np.zeros(int(0.5 * SR))
	t = tvec(0.1)
	add(out, lowpass(rng.uniform(-1, 1, len(t)), 12) * np.exp(-t * 55) * 1.2, 0.0)  # soft pff
	t = tvec(0.12)
	add(out, np.sin(2 * np.pi * 140 * t) * np.exp(-t * 35), 0.03)  # round pop body
	for i, fr in enumerate([1568.0, 2093.0, 2637.0]):
		add(out, bell(0.3, fr, 14) * 0.2, 0.08 + i * 0.05)
	return out


def tide_swell() -> np.ndarray:
	rng = np.random.default_rng(21)
	dur = 1.6
	t = tvec(dur)
	n = lowpass(rng.uniform(-1, 1, len(t)), 60)
	n = lowpass(n, 40)
	env = np.sin(np.pi * t / dur) ** 2
	return n * env * 6 + tone(t, 110 + 30 * np.sin(np.pi * t / dur), (1.0,)) * env * 0.12


if __name__ == "__main__":
	for name, fn in [("lever", lever), ("belt_turn", belt_turn), ("candy_drop", candy_drop), ("munch", munch),
			("bubble", bubble), ("mole_peek", mole_peek), ("balloon_pop", balloon_pop), ("tide_swell", tide_swell)]:
		save(name, fn())
		print(name)
