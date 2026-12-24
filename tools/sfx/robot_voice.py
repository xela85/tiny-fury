#!/usr/bin/env python3
"""The Aspirosaure's voice (world 13): "Serre canne !", a small cheerful robot.
eSpeak NG speaks (apt install espeak-ng), then a light metallic echo.
    python3 tools/sfx/robot_voice.py
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from world_sounds import SR, save  # noqa: E402

VOICE = ["-v", "fr+f3", "-p", "72", "-s", "135", "-a", "160"]


def speak(text: str) -> np.ndarray:
	with tempfile.TemporaryDirectory() as d:
		path = os.path.join(d, "voice.wav")
		subprocess.run(["espeak-ng", *VOICE, "-w", path, text], check=True)
		with wave.open(path) as w:
			rate = w.getframerate()
			x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
	loud = np.nonzero(np.abs(x) > 0.01)[0]
	x = x[loud[0]:loud[-1]]
	return np.interp(np.arange(0, len(x), rate / SR), np.arange(len(x)), x)


def robot(x: np.ndarray) -> np.ndarray:
	out = np.concatenate([x, np.zeros(int(0.09 * SR))])
	for ms, gain in [(9, 0.35), (17, 0.2), (60, 0.12)]:
		k = int(ms * SR / 1000)
		out[k:k + len(x)] += gain * x[:len(out) - k]
	return out


if __name__ == "__main__":
	save("serre_canne", robot(speak("Serre canne !")), peak=0.85)
