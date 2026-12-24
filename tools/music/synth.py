#!/usr/bin/env python3
"""Tiny Fury music, modern take (issue #82): no General MIDI any more.

Everything is synthesised in numpy (no samples, no SoundFont), then mixed like
a modern track: warm detuned pads, soft plucks and electric piano, sub bass,
punchy but gentle drums, side-chain ducking, stereo delay, a long convolution
reverb and a soft limiter. Chords are written by hand (7ths and 9ths), the
melody is a hand-written motif per world, varied over a long form
(intro, A, B, A', bridge, A'', outro) so it does not feel like a short loop.
The end wraps into the start (reverb tail included): seamless loop.

Usage:  python3 tools/music/synth.py [name ...]   (default: all)
Needs:  numpy, ffmpeg.   Output: assets/audio/music/<name>.ogg
Deterministic (seeded). Compositions and code: CC0 1.0.
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "audio", "music")
SR = 44100

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6,
        "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
QUAL = {"maj7": [0, 4, 7, 11], "maj9": [0, 4, 7, 11, 14], "m7": [0, 3, 7, 10],
        "m9": [0, 3, 7, 10, 14], "7sus": [0, 5, 7, 10], "6": [0, 4, 7, 9],
        "add9": [0, 4, 7, 14], "m": [0, 3, 7], "maj": [0, 4, 7], "7": [0, 4, 7, 10],
        "maj7#11": [0, 4, 7, 11, 18], "m11": [0, 3, 7, 10, 17], "sus2": [0, 2, 7]}


def hz(midi):
	return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def chord(name, octave=3):
	"""'Dmaj9' -> list of midi notes from the root at `octave`."""
	root = name[:2] if len(name) > 1 and name[1] in "#b" else name[:1]
	q = name[len(root):] or "maj"
	base = 12 * (octave + 1) + NOTE[root]
	return [base + i for i in QUAL[q]]


# --- Instruments (each returns a mono float array for one note) -------------

def env(n, a, d, s, r, length):
	"""ADSR envelope, times in seconds, `length` = held time."""
	t = np.arange(n) / SR
	e = np.where(t < a, t / max(a, 1e-4), 1.0)
	dec = np.clip((t - a) / max(d, 1e-4), 0, 1)
	e = np.where(t >= a, 1.0 - (1.0 - s) * dec, e)
	rel = np.clip((t - length) / max(r, 1e-4), 0, 1)
	return e * np.where(t > length, 1.0 - rel, 1.0)


def saw(f, t, harmonics=None):
	"""Band-limited saw (additive)."""
	nh = harmonics or max(1, min(40, int(16000 / f)))
	out = np.zeros_like(t)
	for k in range(1, nh + 1):
		out += np.sin(2 * np.pi * f * k * t) / k * (0.92 ** k)
	return out * 0.6


def pad(f, dur, rng):
	n = int((dur + 1.2) * SR)
	t = np.arange(n) / SR
	out = np.zeros(n)
	for det in (-0.11, -0.04, 0.0, 0.05, 0.12):
		ff = f * 2 ** (det / 12)
		out += saw(ff, t + rng.uniform(0, 1), harmonics=max(1, min(12, int(6000 / ff))))
	return out * env(n, 0.6, 0.8, 0.8, 1.1, dur) * 0.12


def pluck(f, dur, rng, bright=1.0):
	n = int((dur + 0.6) * SR)
	t = np.arange(n) / SR
	out = np.zeros(n)
	for k in range(1, 14):
		if f * k > 15000:
			break
		out += np.sin(2 * np.pi * f * k * t + rng.uniform(0, 6.28)) / k ** 1.3 * np.exp(-t * (2.5 + k * 1.6 / bright))
	return out * env(n, 0.003, 0.05, 1.0, 0.25, dur + 0.3) * 0.5


def epiano(f, dur, rng):
	"""Two-operator FM electric piano: bell-like attack, warm body."""
	n = int((dur + 0.8) * SR)
	t = np.arange(n) / SR
	idx = 1.6 * np.exp(-t * 3.0) + 0.25
	body = np.sin(2 * np.pi * f * t + idx * np.sin(2 * np.pi * f * t))
	tine = 0.25 * np.sin(2 * np.pi * f * 4.0 * t) * np.exp(-t * 9.0)
	return (body + tine) * env(n, 0.004, 1.2, 0.35, 0.4, dur) * 0.35


def bell(f, dur, rng):
	n = int((dur + 1.5) * SR)
	t = np.arange(n) / SR
	m = np.sin(2 * np.pi * f * 3.5 * t) * 2.2 * np.exp(-t * 2.0)
	return np.sin(2 * np.pi * f * t + m) * np.exp(-t * 1.8) * env(n, 0.002, 0.1, 1.0, 0.5, dur + 1.0) * 0.28


def steel(f, dur, rng):
	"""Steel-drum-ish (beach)."""
	n = int((dur + 0.7) * SR)
	t = np.arange(n) / SR
	out = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 5) \
		+ 0.35 * np.sin(2 * np.pi * f * 3.02 * t) * np.exp(-t * 8)
	return out * np.exp(-t * 2.6) * env(n, 0.003, 0.1, 1.0, 0.3, dur + 0.3) * 0.3


def sub(f, dur, rng):
	n = int((dur + 0.15) * SR)
	t = np.arange(n) / SR
	out = np.sin(2 * np.pi * f * t) + 0.18 * np.sin(2 * np.pi * 2 * f * t) + 0.06 * np.sin(2 * np.pi * 3 * f * t)
	return np.tanh(out * 1.3) * env(n, 0.01, 0.2, 0.85, 0.08, dur) * 0.45


def lead(f, dur, rng):
	"""Soft square-ish lead with vibrato (boss and bridges)."""
	n = int((dur + 0.3) * SR)
	t = np.arange(n) / SR
	vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.4, 0, 1)
	ph = 2 * np.pi * f * np.cumsum(vib) / SR
	out = sum(np.sin(k * ph) / k for k in (1, 3, 5, 7) if f * k < 14000)
	return out * env(n, 0.02, 0.3, 0.7, 0.2, dur) * 0.22


def kick(rng, punch=1.0):
	n = int(0.45 * SR)
	t = np.arange(n) / SR
	f = 48 + 110 * np.exp(-t * 28) * punch
	ph = 2 * np.pi * np.cumsum(f) / SR
	return np.tanh(np.sin(ph) * np.exp(-t * 7) * 1.6) * 0.8


def noise_hit(rng, length, decay, tone, hp=True):
	n = int(length * SR)
	t = np.arange(n) / SR
	x = rng.standard_normal(n)
	if hp:
		x = np.diff(np.concatenate([[0], x]))  # crude high-pass
	return (x * 0.6 + tone) * np.exp(-t * decay)


def snare(rng):
	n = int(0.3 * SR)
	t = np.arange(n) / SR
	tone = 0.5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25)
	return noise_hit(rng, 0.3, 18, tone) * 0.45


def clap(rng):
	out = np.zeros(int(0.3 * SR))
	for k, d in enumerate((0.0, 0.011, 0.022)):
		h = noise_hit(rng, 0.25, 30 if k < 2 else 14, 0)
		i = int(d * SR)
		out[i:i + len(h)] += h[:len(out) - i]
	return out * 0.3


def hat(rng, open_=False):
	return noise_hit(rng, 0.25 if open_ else 0.06, 12 if open_ else 70, 0) * 0.12


def shaker(rng):
	n = int(0.09 * SR)
	t = np.arange(n) / SR
	return noise_hit(rng, 0.09, 40, 0) * np.clip(t / 0.02, 0, 1) * 0.07


def tom(rng, f=90):
	n = int(0.5 * SR)
	t = np.arange(n) / SR
	ph = 2 * np.pi * np.cumsum(f * (1 + 0.5 * np.exp(-t * 20))) / SR
	return np.sin(ph) * np.exp(-t * 6) * 0.55


INSTR = {"pad": pad, "pluck": pluck, "ep": epiano, "bell": bell, "steel": steel, "sub": sub, "lead": lead}


# --- Mixing helpers ----------------------------------------------------------

class Bus:
	def __init__(self, n):
		self.x = np.zeros((n, 2))

	def add(self, sig, at, gain=1.0, pan=0.0):
		i = int(at * SR)
		if i >= len(self.x):
			return
		sig = sig[:len(self.x) - i]
		l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
		self.x[i:i + len(sig), 0] += sig * gain * l * 1.414
		self.x[i:i + len(sig), 1] += sig * gain * r * 1.414


def eq(x, low_cut=0.0, high_cut=20000.0, tilt=0.0):
	"""Gentle FFT-domain filter on a stereo buffer."""
	n = len(x)
	f = np.fft.rfftfreq(n, 1 / SR)
	resp = np.ones_like(f)
	if low_cut > 0:
		resp *= 1 / np.sqrt(1 + (low_cut / np.maximum(f, 1)) ** 4)
	if high_cut < 20000:
		resp *= 1 / np.sqrt(1 + (f / high_cut) ** 4)
	if tilt:
		resp *= (np.maximum(f, 20) / 1000.0) ** (tilt / 6.0)
	return np.stack([np.fft.irfft(np.fft.rfft(x[:, c]) * resp, n) for c in (0, 1)], axis=1)


def reverb(x, seconds=2.6, rng=None, damp=5000.0):
	rng = rng or np.random.default_rng(1)
	n = int(seconds * SR)
	t = np.arange(n) / SR
	ir = rng.standard_normal((n, 2)) * np.exp(-t * 6.9 / seconds)[:, None]
	ir[: int(0.012 * SR)] = 0  # pre-delay
	ir = eq(ir, low_cut=200, high_cut=damp)
	ir /= np.sqrt((ir ** 2).sum(axis=0))
	size = 1 << int(np.ceil(np.log2(len(x) + n)))
	out = np.stack([np.fft.irfft(np.fft.rfft(x[:, c], size) * np.fft.rfft(ir[:, c], size), size)[:len(x)]
			for c in (0, 1)], axis=1)
	return out


def delay(x, seconds, feedback=0.35, mix=0.25):
	out = x.copy()
	d = int(seconds * SR)
	tap = x.copy()
	for k in range(1, 6):
		tap = np.roll(tap, d, axis=0) * feedback
		tap[:d] = 0
		if k % 2:
			tap = tap[:, ::-1]  # ping-pong
		out += tap * mix
	return out


def sidechain(n, kicks, depth=0.5, release=0.22):
	g = np.ones(n)
	t = np.arange(int(release * SR)) / SR
	shape = 1 - depth * (1 - t / release) ** 2
	for k in kicks:
		i = int(k * SR)
		j = min(n, i + len(shape))
		g[i:j] = np.minimum(g[i:j], shape[:j - i])
	return g[:, None]


def limit(x, ceiling=0.89):
	peak = np.max(np.abs(x)) + 1e-9
	x = x / peak * 1.4
	return np.tanh(x) * ceiling


# --- Songs -------------------------------------------------------------------
# Melody motifs: (beat, length, scale degree) over 2 bars (8 beats). Degrees
# index the song scale (0 = tonic, 7 = octave). Hand-written per world.

SONGS = {
	"jungle_loop": dict(bpm=104, key=62, scale=[0, 2, 4, 5, 7, 9, 11], mode="playful",
		prog_a=["Dmaj9", "Bm7", "Gmaj7", "A6"], prog_b=["Em9", "F#m7", "Gmaj9", "A7sus"],
		lead="pluck", keys="ep", motif=[(0, 0.5, 4), (0.5, 0.5, 5), (1, 1, 7), (2.5, 0.5, 6), (3, 1, 4),
			(4, 0.5, 2), (4.5, 0.5, 4), (5, 1.5, 5), (6.5, 0.5, 4), (7, 1, 2)],
		drums="light", perc="shaker", pad_oct=3),
	"volcano_loop": dict(bpm=96, key=64, scale=[0, 2, 3, 5, 7, 8, 10], mode="epic",
		prog_a=["Em9", "Cmaj7", "Am9", "B7sus"], prog_b=["Cmaj9", "D6", "Em9", "B7sus"],
		lead="lead", keys="pluck", motif=[(0, 1.5, 0), (1.5, 0.5, 2), (2, 1, 4), (3, 1, 3),
			(4, 1.5, 4), (5.5, 0.5, 5), (6, 2, 2)],
		drums="toms", perc="hat", pad_oct=2),
	"ice_loop": dict(bpm=84, key=65, scale=[0, 2, 4, 6, 7, 9, 11], mode="dreamy",
		prog_a=["Fmaj7#11", "Gadd9", "Em7", "Am9"], prog_b=["Dm9", "Gadd9", "Cmaj9", "Fmaj7#11"],
		lead="bell", keys="ep", motif=[(0, 1, 7), (1, 1, 6), (2, 2, 4), (4, 0.5, 2), (4.5, 0.5, 4),
			(5, 1, 6), (6, 2, 5)],
		drums="soft", perc="shaker", pad_oct=3),
	"beach_loop": dict(bpm=112, key=69, scale=[0, 2, 4, 5, 7, 9, 11], mode="sunny",
		prog_a=["Amaj7", "F#m7", "Dmaj9", "E7sus"], prog_b=["Bm7", "C#m7", "Dmaj7", "E6"],
		lead="steel", keys="pluck", motif=[(0, 0.5, 2), (0.5, 0.5, 4), (1, 0.5, 5), (1.5, 1, 4), (3, 0.5, 2),
			(3.5, 0.5, 0), (4, 1, 2), (5, 0.5, 4), (5.5, 1.5, 5), (7, 1, 7)],
		drums="groove", perc="shaker", pad_oct=3),
	"nuages_loop": dict(bpm=90, key=63, scale=[0, 2, 4, 5, 7, 9, 11], mode="dreamy",
		prog_a=["Ebmaj7", "Cm9", "Abmaj9", "Bb6"], prog_b=["Fm9", "Gm7", "Abmaj7", "Bb7sus"],
		lead="bell", keys="pad", motif=[(0, 1.5, 4), (1.5, 0.5, 5), (2, 2, 7), (4, 1, 6), (5, 1, 5),
			(6, 2, 4)],
		drums="soft", perc="hat", pad_oct=3),
	"bonbons_loop": dict(bpm=118, key=67, scale=[0, 2, 4, 5, 7, 9, 11], mode="playful",
		prog_a=["Gmaj9", "Em7", "Cmaj7", "D6"], prog_b=["Am9", "Bm7", "Cmaj9", "D7sus"],
		lead="bell", keys="pluck", motif=[(0, 0.5, 7), (0.5, 0.5, 6), (1, 0.5, 4), (1.5, 0.5, 6), (2, 1, 7),
			(3.5, 0.5, 9), (4, 0.5, 8), (4.5, 0.5, 7), (5, 1, 4), (6, 0.5, 5), (6.5, 1.5, 4)],
		drums="groove", perc="shaker", pad_oct=3),
	"jardin_loop": dict(bpm=100, key=65, scale=[0, 2, 4, 5, 7, 9, 11], mode="sunny",
		prog_a=["Fmaj9", "Dm7", "Bbmaj7", "C7sus"], prog_b=["Gm9", "Am7", "Bbmaj9", "C6"],
		lead="pluck", keys="ep", motif=[(0, 0.5, 4), (0.5, 0.5, 2), (1, 1, 4), (2, 0.5, 5), (2.5, 0.5, 4),
			(3, 1, 2), (4, 0.5, 0), (4.5, 0.5, 2), (5, 0.5, 4), (5.5, 1, 7), (7, 1, 6)],
		drums="light", perc="shaker", pad_oct=3),
	"lune_loop": dict(bpm=80, key=62, scale=[0, 2, 4, 6, 7, 9, 11], mode="dreamy",
		prog_a=["Dmaj7#11", "Bm9", "Gmaj9", "Em9"], prog_b=["Gmaj7#11", "F#m7", "Emaj9", "A6"],
		lead="bell", keys="pad", motif=[(0, 1, 7), (1, 0.5, 9), (1.5, 1.5, 11), (3, 1, 9), (4, 2, 4),
			(6, 0.5, 6), (6.5, 1.5, 7)],
		drums="soft", perc="hat", pad_oct=3),
	"musique_loop": dict(bpm=108, key=60, scale=[0, 2, 4, 5, 7, 9, 11], mode="playful",
		prog_a=["Cmaj9", "Am7", "Fmaj7", "G6"], prog_b=["Dm9", "Em7", "Fmaj9", "G7sus"],
		lead="pluck", keys="ep", motif=[(0, 0.5, 0), (0.5, 0.5, 2), (1, 0.5, 4), (1.5, 0.5, 7), (2, 1, 4),
			(3.5, 0.5, 2), (4, 0.5, 4), (4.5, 0.5, 5), (5, 0.5, 7), (5.5, 0.5, 9), (6, 1.5, 7)],
		drums="light", perc="shaker", pad_oct=3),
	"poney_loop": dict(bpm=124, key=67, scale=[0, 2, 4, 5, 7, 9, 11], mode="sunny",
		prog_a=["Gmaj9", "Cmaj7", "Em7", "D6"], prog_b=["Am9", "D7sus", "Gmaj7", "Cadd9"],
		lead="steel", keys="pluck", motif=[(0, 0.75, 4), (0.75, 0.25, 4), (1, 0.75, 5), (1.75, 0.25, 4), (2, 1, 7),
			(3.5, 0.5, 5), (4, 0.75, 4), (4.75, 0.25, 2), (5, 0.75, 4), (5.75, 0.25, 5), (6, 1.5, 4)],
		drums="groove", perc="shaker", pad_oct=3),
	"cirque_loop": dict(bpm=132, key=70, scale=[0, 2, 4, 5, 7, 9, 11], mode="playful",
		prog_a=["Bbmaj7", "Gm7", "Ebmaj9", "F6"], prog_b=["Cm9", "F7sus", "Bbmaj7", "Ebadd9"],
		lead="bell", keys="pluck", motif=[(0, 0.5, 4), (0.5, 0.5, 5), (1, 0.5, 4), (1.5, 0.5, 2), (2, 1, 0),
			(3, 0.5, 4), (3.5, 0.5, 7), (4, 0.5, 9), (4.5, 0.5, 7), (5, 0.5, 5), (5.5, 0.5, 4), (6, 1.5, 2)],
		drums="groove", perc="shaker", pad_oct=3),
	# World 12, the giant cuckoo clock: a music box (bells over soft plucks),
	# the hi-hat ticks like a clock. Also exported reversed (time rewind).
	# A PALINDROME (Clock world, played backwards while she rewinds time): the
	# form, each 4-bar progression (X Y Y X) and both 8-beat motifs read the
	# same both ways, so the rewound music is the same tune, only "breathing in"
	# (bell swells). No kick or snare (they suck backwards): ticking hats only.
	"horloge_loop": dict(bpm=96, key=68, scale=[0, 2, 4, 5, 7, 9, 11], mode="clock", palindrome=True,
		prog_a=["Abmaj9", "Dbmaj9", "Dbmaj9", "Abmaj9"], prog_b=["Fm9", "Eb6", "Eb6", "Fm9"],
		lead="bell", keys="pluck",
		motif=[(0, 1, 2), (1, 0.5, 4), (1.5, 0.5, 7), (2, 1.5, 9), (3.5, 1, 8),
			(4.5, 1.5, 9), (6, 0.5, 7), (6.5, 0.5, 4), (7, 1, 2)],
		motif_b=[(0, 0.5, 4), (0.5, 0.5, 5), (1, 1, 7), (2, 1, 9), (3, 2, 11),
			(5, 1, 9), (6, 1, 7), (7, 0.5, 5), (7.5, 0.5, 4)],
		form=[("intro", 4, "pk"), ("A", 8, "pkbdm"), ("B", 8, "pkbdm"), ("A2", 8, "pkbdm"),
			("B2", 8, "pkbdm"), ("A3", 8, "pkbdm"), ("outro", 4, "pk")],
		drums="tick", perc="hat", pad_oct=3),
	# World 13, cleaning day in the flat: a light whistling-while-she-works tune.
	"menage_loop": dict(bpm=120, key=65, scale=[0, 2, 4, 5, 7, 9, 11], mode="playful",
		prog_a=["Fmaj9", "Dm7", "Gm9", "C6"], prog_b=["Bbmaj7", "Am7", "Gm9", "C7sus"],
		lead="pluck", keys="pluck", motif=[(0, 0.5, 4), (0.5, 0.5, 4), (1, 0.5, 5), (1.5, 1, 7), (2.5, 0.5, 5), (3, 0.5, 4),
			(4, 0.5, 2), (4.5, 0.5, 4), (5, 1, 2), (6, 0.5, 1), (6.5, 1, 0)],
		drums="light", perc="shaker", pad_oct=3),
	"boss_loop": dict(bpm=138, key=60, scale=[0, 2, 3, 5, 7, 8, 10], mode="boss",
		prog_a=["Cm9", "Abmaj7", "Eb6", "Bb7sus"], prog_b=["Fm9", "Abmaj9", "G7sus", "G7"],
		lead="lead", keys="pluck", motif=[(0, 0.5, 0), (0.5, 0.5, 2), (1, 0.5, 4), (1.5, 1.5, 7), (3.5, 0.5, 6),
			(4, 0.5, 4), (4.5, 0.5, 5), (5, 1, 4), (6, 0.5, 2), (6.5, 1.5, 4)],
		drums="drive", perc="hat", pad_oct=3),
}

# (section, bars, layers): the long form. Layers: p=pad k=keys b=bass d=drums m=melody v=variation
FORM = [("intro", 4, "pk"), ("A", 8, "pkbdm"), ("B", 8, "pkbdmv"), ("A2", 8, "pkbdm"),
	("bridge", 4, "pkb"), ("B2", 8, "pkbdmv"), ("A3", 8, "pkbdm"), ("outro", 4, "pkd")]


def degree_note(song, deg, octave_base):
	sc = song["scale"]
	o, i = divmod(deg, 7)
	return octave_base + song["key"] - 60 + 12 * o + sc[i]


def snap_note(m, chord_name, octave):
	"""Move a melody note that grates (a semitone) against a sounding chord tone
	onto the nearest chord tone; notes already in the chord are left alone."""
	pcs = {c % 12 for c in chord(chord_name, octave)}
	if m % 12 in pcs or not any((m - p) % 12 in (1, 11) for p in pcs):
		return m
	for off in (-1, 1, -2, 2):
		if (m + off) % 12 in pcs:
			return m + off
	return m


def vary(motif, k, rng):
	"""Deterministic variations of the motif: k=0 as is, 1 answer, 2 inverted tail, 3 embellished."""
	out = []
	for (b, l, d) in motif:
		if k == 1 and b >= 4:
			d = d + 2
		elif k == 2 and b >= 4:
			d = max(0, 9 - d)
		elif k == 3 and l >= 1:
			out.append((b, l / 2, d))
			b, l, d = b + l / 2, l / 2, d + 1
		out.append((b, l, d))
	return out


def render(name):
	song = SONGS[name]
	rng = np.random.default_rng(sum(map(ord, name)))
	beat = 60.0 / song["bpm"]
	form = song.get("form", FORM)
	bars = sum(b for _, b, _ in form)
	length = bars * 4 * beat
	tail = 3.0
	n = int((length + tail) * SR)
	b_pad, b_keys, b_bass, b_drums, b_mel = (Bus(n) for _ in range(5))
	kicks = []
	t0 = 0.0
	boss = song["mode"] == "boss"
	for sec, nbars, layers in form:
		prog = song["prog_b"] if sec.startswith("B") or sec == "bridge" else song["prog_a"]
		for bar in range(nbars):
			tb = t0 + bar * 4 * beat
			ch = prog[bar % 4]
			notes = chord(ch, song["pad_oct"])
			root = notes[0]
			if "p" in layers:
				for i, m in enumerate(notes):
					b_pad.add(pad(hz(m + 12), 4 * beat, rng), tb, 0.9, pan=-0.5 + i / max(1, len(notes) - 1))
			if "k" in layers:
				kfn = INSTR[song["keys"]]
				pat = [0, 1.5, 2.5, 3] if song["mode"] in ("sunny", "playful") else [0, 2] if song["mode"] == "dreamy" else [0, 1, 2, 3] if song["mode"] == "clock" else [0, 0.5, 1.5, 2, 3, 3.5]
				if sec in ("intro", "outro"):
					pat = [0, 2]
				for j, pb in enumerate(pat):
					m = notes[(j + bar) % len(notes)] + 12
					b_keys.add(kfn(hz(m), beat * 0.9, rng), tb + pb * beat, 0.55, pan=(-0.3 if j % 2 else 0.3))
			if "b" in layers:
				bpat = [(0, 1.5), (1.5, 0.5), (2, 1.5), (3.5, 0.5)] if not boss else [(i * 0.5, 0.45) for i in range(8)]
				if song["mode"] in ("dreamy", "clock"):
					bpat = [(0, 3.5)]
				for j, (pb, pl) in enumerate(bpat):
					m = root - 12 + (12 if boss and j % 2 else 0)
					if not boss and j == 3:
						m += 7
					b_bass.add(sub(hz(m), pl * beat, rng), tb + pb * beat, 0.9)
			if "d" in layers:
				dm = song["drums"]
				hits = []
				if dm in ("light", "groove", "drive"):
					hits += [("k", 0), ("k", 2)] if dm != "drive" else [("k", i) for i in range(4)]
					if dm == "groove":
						hits += [("k", 2.75)]
					hits += [("c" if dm == "groove" else "s", 1), ("c" if dm == "groove" else "s", 3)]
				elif dm == "toms":
					hits += [("k", 0), ("t", 1.5), ("k", 2), ("t", 2.75), ("t2", 3.25), ("s", 3)]
				elif dm == "soft":
					hits += [("k", 0), ("k", 2.5), ("c", 3)] if sec not in ("intro", "outro") else [("k", 0)]
				if sec == "outro":
					hits = [h for h in hits if h[0] == "k"][:1]
				for kind, pb in hits:
					at = tb + pb * beat
					if kind == "k":
						b_drums.add(kick(rng), at, 0.9)
						kicks.append(at)
					elif kind == "s":
						b_drums.add(snare(rng), at, 0.7, pan=0.05)
					elif kind == "c":
						b_drums.add(clap(rng), at, 0.8, pan=-0.05)
					elif kind == "t":
						b_drums.add(tom(rng, 85), at, 0.8, pan=-0.3)
					elif kind == "t2":
						b_drums.add(tom(rng, 120), at, 0.7, pan=0.3)
				steps = 8 if dm != "soft" else 4
				for i in range(steps):
					fn = shaker if song["perc"] == "shaker" else hat
					g = 0.9 if i % 2 else 0.55
					b_drums.add(fn(rng), tb + i * (4 / steps) * beat + (0.03 if i % 2 else 0), g, pan=0.35)
				if dm == "drive":
					b_drums.add(hat(rng, open_=True), tb + 3.5 * beat, 0.6, pan=-0.3)
			if "m" in layers and bar % 2 == 0:
				k = (bar // 2) % 4 if "v" in layers else (0 if bar % 4 == 0 else 1)
				motif = song["motif"]
				if song.get("palindrome"):
					k = 0 # variations would break the mirror
					if sec.startswith("B") and "motif_b" in song:
						motif = song["motif_b"]
				lfn = INSTR[song["lead"]]
				for (mb, ml, d) in vary(motif, k, rng):
					m = degree_note(song, d, 72)
					if song.get("snap", True):
						m = snap_note(m, prog[(bar + int(mb // 4)) % 4], song["pad_oct"])
					b_mel.add(lfn(hz(m), ml * beat * 0.95, rng), tb + mb * beat, 0.6, pan=0.1)
		# A drum fill-ish lift into each new section (except before the outro).
		t0 += nbars * 4 * beat
	# Mix.
	sc = sidechain(n, kicks, depth=0.45 if not boss else 0.55)
	pad_mix = eq(b_pad.x, low_cut=180, high_cut=5500) * sc
	keys_mix = eq(b_keys.x, low_cut=150, high_cut=9000)
	bass_mix = eq(b_bass.x, high_cut=900) * sc
	drums_mix = eq(b_drums.x, low_cut=30)
	mel_mix = eq(b_mel.x, low_cut=200, high_cut=11000)
	mel_mix = delay(mel_mix, beat * 0.75, feedback=0.4, mix=0.22)
	keys_mix = delay(keys_mix, beat * 0.5, feedback=0.3, mix=0.15)
	dry = pad_mix * 0.7 + keys_mix * 0.8 + bass_mix * 0.9 + drums_mix * 0.8 + mel_mix * 0.85
	wet = reverb(pad_mix * 0.6 + keys_mix * 0.7 + mel_mix * 0.8 + drums_mix * 0.15,
			seconds=3.2 if song["mode"] == "dreamy" else 2.4)
	mix = dry + wet * (0.45 if song["mode"] == "dreamy" else 0.32)
	mix = eq(mix, low_cut=25, tilt=0.6)
	# Seamless loop: fold the tail back onto the start.
	L = int(length * SR)
	loop = mix[:L].copy()
	tl = mix[L:]
	loop[:len(tl)] += tl
	return limit(loop)


def write_ogg(name, x):
	os.makedirs(OUT, exist_ok=True)
	with tempfile.TemporaryDirectory() as tmp:
		wav = os.path.join(tmp, name + ".wav")
		with wave.open(wav, "wb") as w:
			w.setnchannels(2)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3",
				os.path.join(OUT, name + ".ogg")], check=True)


## Tracks also exported played backwards (<name>_rev.ogg): the Clock world
## plays them while she rewinds time (scripts/audio/sfx.gd, music_rewind).
REVERSED = ["horloge_loop", "boss_loop"]


def write_reversed(name):
	src = os.path.join(OUT, name + ".ogg")
	subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-af", "areverse", "-c:a", "libvorbis", "-q:a", "3",
			os.path.join(OUT, name + "_rev.ogg")], check=True)


if __name__ == "__main__":
	if sys.argv[1:2] == ["--rev"]:
		for nm in sys.argv[2:] or REVERSED:
			write_reversed(nm)
			print("%s_rev" % nm)
		sys.exit(0)
	names = sys.argv[1:] or list(SONGS)
	for nm in names:
		x = render(nm)
		write_ogg(nm, x)
		if nm in REVERSED:
			write_reversed(nm)
		print("%s: %.0f s, %d KB" % (nm, len(x) / SR, os.path.getsize(os.path.join(OUT, nm + ".ogg")) // 1024))
