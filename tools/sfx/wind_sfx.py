#!/usr/bin/env python3
"""Soft "whoosh" of the cloud world's wind currents -> assets/audio/sfx/wind.wav.

Band-passed noise that swells and fades, with a gentle rising pitch sweep.
Deterministic (fixed seed). Self-made, CC0.

    python3 tools/sfx/wind_sfx.py
"""
import os
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio", "sfx", "wind.wav")


def main() -> None:
    rng = np.random.default_rng(55)
    dur = 0.9
    n = int(SR * dur)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    # Resonant band-pass whose centre rises 500 -> 1400 Hz (a "whoo-sh" up).
    out = np.zeros(n)
    y1 = y2 = 0.0
    for i in range(n):
        f = 500.0 + 900.0 * (t[i] / dur) ** 1.5
        r = 0.985
        c = 2 * r * np.cos(2 * np.pi * f / SR)
        y = noise[i] * (1 - r) + c * y1 - r * r * y2
        y2, y1 = y1, y
        out[i] = y
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.6
    # A little shimmer on top (airy sparkle).
    shimmer = 0.06 * np.sin(2 * np.pi * (1800 + 600 * t / dur) * t) * env ** 2
    out = out * env
    out = out / np.max(np.abs(out)) * 0.7 + shimmer
    out = np.clip(out, -0.8, 0.8)
    pcm = (out * 32767).astype(np.int16)
    with wave.open(OUT, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", OUT)


if __name__ == "__main__":
    main()
