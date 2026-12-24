#!/usr/bin/env python3
"""Soft sounds of the flat (world 13, cleaning day):
  scrub.wav    one cell of grime wiped: a tiny squeaky-clean "tik" + bell in F
               (clean_house.gd plays it higher and higher in a streak)
  sponge.wav   a wet sponge starts sliding: squish + bubbles
  suck.wav     swallowed by a vacuum hose: a rising "fffwoop"
  vacuum.wav   the Aspirosaure inhales: a round low hum that swells and fades
  plugged.wav  his nose is blocked: "mmmMMMMp!" rising, muffled
  sneeze.wav   "a-TCHOUM", soft and silly
Low-passed with a soft attack: nothing sharp, nothing loud.
Deterministic (fixed seeds). CC0, made for Tiny Fury.
    python3 tools/sfx/menage_sounds.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from world_sounds import SR, add, bell, lowpass, save, tone, tvec  # noqa: E402


def noise(n: int, seed: int, k: int) -> np.ndarray:
	x = lowpass(lowpass(np.random.default_rng(seed).uniform(-1, 1, n), k), max(2, k // 2))
	return x / (np.abs(x).max() + 1e-9)


def swell(t: np.ndarray, up: float, down: float) -> np.ndarray:
	return np.minimum(1, t / up) * np.minimum(1, (t[-1] - t) / down)


def scrub() -> np.ndarray:
	out = np.zeros(int(0.42 * SR))
	add(out, bell(0.4, 698.46, 6) * 0.7, 0.0)
	t = tvec(0.07)
	add(out, tone(t, 1396.9 * (1 + 0.35 * t / 0.07), (1.0, 0.2)) * np.sin(np.pi * t / 0.07) * 0.22, 0.0)
	add(out, noise(len(t), 1, 6) * np.exp(-t * 60) * 0.2, 0.0)
	return out


def sponge() -> np.ndarray:
	out = np.zeros(int(0.7 * SR))
	t = tvec(0.3)
	add(out, noise(len(t), 2, 14) * swell(t, 0.05, 0.2) * 0.7, 0.0)
	add(out, tone(t, 190 + 160 * t / 0.3, (1.0, 0.3)) * swell(t, 0.04, 0.2) * 0.4, 0.0)
	for i, f in enumerate([520, 690, 610, 840, 980]):
		b = tvec(0.07)
		add(out, tone(b, f * (1 + 0.6 * b / 0.07), (1.0,)) * np.sin(np.pi * b / 0.07) * 0.3, 0.2 + i * 0.075)
	return out


def suck() -> np.ndarray:
	t = tvec(0.6)
	x = t / 0.6
	out = noise(len(t), 3, 12) * x ** 1.5 * np.minimum(1, (1 - x) / 0.08) * 0.7
	out += tone(t, 180 + 620 * x ** 2, (1.0, 0.35, 0.1)) * x * np.minimum(1, (1 - x) / 0.08) * 0.5
	return out


def vacuum() -> np.ndarray:
	t = tvec(1.9)
	e = np.sin(np.pi * t / 1.9) ** 0.8
	f = 112 + 26 * np.sin(np.pi * t / 1.9) + 2.0 * np.sin(2 * np.pi * 7 * t)
	return (tone(t, f, (1.0, 0.5, 0.25, 0.12)) * 0.45 + noise(len(t), 4, 20) * 0.55) * e


def plugged() -> np.ndarray:
	t = tvec(1.5)
	x = t / 1.5
	wob = 1 + 0.03 * np.sin(2 * np.pi * (6 + 10 * x) * t)
	return tone(t, (150 + 260 * x ** 2) * wob, (1.0, 0.25, 0.08)) * swell(t, 0.1, 0.05) * (0.35 + 0.65 * x)


def sneeze() -> np.ndarray:
	out = np.zeros(int(1.0 * SR))
	t = tvec(0.22)
	add(out, tone(t, 300 + 260 * t / 0.22, (1.0, 0.4, 0.15)) * swell(t, 0.06, 0.05) * 0.45, 0.0)
	b = tvec(0.6)
	add(out, noise(len(b), 5, 7) * np.minimum(1, b / 0.01) * np.exp(-b * 9), 0.27)
	add(out, tone(b, 420 * np.exp(-b * 2.4) + 90, (1.0, 0.45, 0.2)) * np.minimum(1, b / 0.01) * np.exp(-b * 6) * 0.8, 0.27)
	return out


if __name__ == "__main__":
	for name, x in [("scrub", scrub()), ("sponge", sponge()), ("suck", suck()), ("vacuum", vacuum()), ("plugged", plugged()), ("sneeze", sneeze())]:
		save(name, x)
