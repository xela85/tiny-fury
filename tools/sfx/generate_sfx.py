#!/usr/bin/env python3
"""Tiny Fury sound generator (sfxr-style synthesis, numpy + wave).

Writes cute, cartoonish retro sound effects to assets/audio/sfx/*.wav and a
cheerful ~30 s chiptune jungle loop to assets/audio/music/jungle_loop.ogg
(OGG Vorbis via ffmpeg when available, else jungle_loop.wav).

Deterministic: a fixed seed, so re-running gives identical files.

    python3 tools/sfx/generate_sfx.py            # write everything
    python3 tools/sfx/generate_sfx.py --check    # print peak / RMS / duration
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
SEED = 1234
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")

SFX_PEAK = 0.8  # -1.9 dBFS: loud enough, never clipping
SFX_TARGET_RMS = 0.16  # rough loudness match between effects
MUSIC_PEAK = 0.7

rng = np.random.default_rng(SEED)


# --- Oscillators & envelopes -------------------------------------------------

def t_axis(dur: float) -> np.ndarray:
	return np.arange(int(dur * SR)) / SR


def phase_from_freq(freq: np.ndarray) -> np.ndarray:
	"""Integrate an instantaneous frequency curve into a phase (cycles)."""
	return np.cumsum(freq) / SR


def osc(kind: str, phase: np.ndarray, duty: float = 0.5) -> np.ndarray:
	p = phase % 1.0
	if kind == "sine":
		return np.sin(2 * np.pi * p)
	if kind == "square":
		return np.where(p < duty, 1.0, -1.0)
	if kind == "triangle":
		return 4.0 * np.abs(p - 0.5) - 1.0
	if kind == "saw":
		return 2.0 * p - 1.0
	raise ValueError(kind)


def noise(n: int, step: int = 1) -> np.ndarray:
	"""White noise; `step` > 1 holds samples for a crunchier, lower 'retro' noise."""
	vals = rng.uniform(-1.0, 1.0, n // step + 1)
	return np.repeat(vals, step)[:n]


def adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
	"""Attack / decay (to sustain level s) / release, in seconds; fills n samples."""
	env = np.full(n, s, dtype=float)
	na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
	na = min(na, n)
	if na:
		env[:na] = np.linspace(0.0, 1.0, na, endpoint=False)
	nd = min(nd, n - na)
	if nd:
		env[na:na + nd] = np.linspace(1.0, s, nd, endpoint=False)
	nr = min(nr, n)
	if nr:
		env[n - nr:] *= np.linspace(1.0, 0.0, nr)
	return env


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
	"""One-pole low-pass to soften harsh square edges."""
	a = np.exp(-2 * np.pi * cutoff / SR)
	y = np.empty_like(x)
	acc = 0.0
	for i, v in enumerate(x):
		acc = (1 - a) * v + a * acc
		y[i] = acc
	return y


def fade(x: np.ndarray, fade_in: float = 0.003, fade_out: float = 0.01) -> np.ndarray:
	"""Tiny fades so no effect starts or ends with a click."""
	x = x.copy()
	ni, no = int(fade_in * SR), int(fade_out * SR)
	if ni:
		x[:ni] *= np.linspace(0, 1, ni)
	if no:
		x[-no:] *= np.linspace(1, 0, no)
	return x


def tone(freq_start: float, freq_end: float, dur: float, kind: str = "square",
		duty: float = 0.5, curve: str = "exp", vibrato: float = 0.0,
		vib_rate: float = 12.0) -> np.ndarray:
	t = t_axis(dur)
	k = t / dur
	if curve == "exp":
		freq = freq_start * (freq_end / freq_start) ** k
	else:
		freq = freq_start + (freq_end - freq_start) * k
	if vibrato:
		freq = freq * (1 + vibrato * np.sin(2 * np.pi * vib_rate * t))
	return osc(kind, phase_from_freq(freq), duty)


def note_freq(midi: float) -> float:
	return 440.0 * 2 ** ((midi - 69) / 12)


def arpeggio(notes: list[float], note_dur: float, kind: str = "square",
		duty: float = 0.25, decay: float = 0.6) -> np.ndarray:
	parts = []
	for m in notes:
		n = int(note_dur * SR)
		ph = phase_from_freq(np.full(n, note_freq(m)))
		env = adsr(n, 0.002, note_dur * decay, 0.5, note_dur * 0.3)
		parts.append(osc(kind, ph, duty) * env)
	return np.concatenate(parts)


def mix(*layers: tuple[np.ndarray, float]) -> np.ndarray:
	n = max(len(x) for x, _ in layers)
	out = np.zeros(n)
	for x, gain in layers:
		out[:len(x)] += x * gain
	return out


def normalise(x: np.ndarray, peak: float = SFX_PEAK, target_rms: float | None = SFX_TARGET_RMS) -> np.ndarray:
	x = x - np.mean(x)
	if target_rms:
		rms = np.sqrt(np.mean(x ** 2))
		if rms > 0:
			x = x * (target_rms / rms)
	m = np.max(np.abs(x))
	if m > peak:
		x = x * (peak / m)
	return x


# --- Sound effects -----------------------------------------------------------

def sfx_jump() -> np.ndarray:
	# Springy "boing" upwards: square sweep with a little vibrato, softened.
	n = 0.22
	x = tone(260, 720, n, "square", duty=0.25, vibrato=0.03, vib_rate=30)
	x *= adsr(len(x), 0.004, 0.12, 0.4, 0.08)
	return lowpass(x, 5000)


def sfx_land() -> np.ndarray:
	# Soft "pof": low thump + a puff of filtered noise.
	thump = tone(180, 60, 0.12, "triangle") * adsr(int(0.12 * SR), 0.002, 0.08, 0.0, 0.0)
	puff = lowpass(noise(int(0.1 * SR), step=3), 1800) * adsr(int(0.1 * SR), 0.002, 0.07, 0.0, 0.0)
	return mix((thump, 1.0), (puff, 0.6))


def sfx_pop() -> np.ndarray:
	# Bubble-gum pop when an enemy is defeated: noise "pok", rising blip, sparkle.
	pok = lowpass(noise(int(0.03 * SR), step=2), 3000) * adsr(int(0.03 * SR), 0.0, 0.03, 0.0, 0.0)
	blip = tone(400, 1400, 0.07, "square") * adsr(int(0.07 * SR), 0.001, 0.05, 0.3, 0.02)
	sparkle = tone(1600, 2200, 0.12, "sine") * adsr(int(0.12 * SR), 0.001, 0.1, 0.0, 0.0)
	out = np.zeros(int(0.18 * SR))
	place(out, pok, 0.0)
	place(out, blip * 0.8, 0.0)
	place(out, sparkle * 0.5, 0.05)
	return lowpass(out, 7000)


def bell(midi: float, dur: float, attack: float = 0.008, decay: float = 0.18) -> np.ndarray:
	"""Soft music-box "ting": sine + quiet harmonics, gentle attack, exp decay."""
	t = t_axis(dur)
	f = note_freq(midi)
	x = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * 2 * f * t) \
		+ 0.08 * np.sin(2 * np.pi * 3.01 * f * t) * np.exp(-t / 0.05)
	env = np.exp(-t / decay)
	na = int(attack * SR)
	env[:na] *= np.linspace(0.0, 1.0, na) ** 2
	return x * env


def sfx_star() -> np.ndarray:
	# Collectible: soft two-note music-box "ti-ting" (G5 then C6), round and
	# mellow. Used to be a bright square-wave coin, judged too aggressive.
	out = np.zeros(int(0.45 * SR))
	place(out, bell(79, 0.3, decay=0.12), 0.0)
	place(out, bell(84, 0.38, decay=0.16), 0.07)
	return lowpass(out, 3500)


def sfx_lightning() -> np.ndarray:
	# Fury lightning power: crackly noise zap falling in pitch + electric buzz.
	n = int(0.45 * SR)
	t = t_axis(0.45)
	crackle = noise(n, step=4) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 37 * t)))
	crackle = lowpass(crackle, 4500) * adsr(n, 0.002, 0.3, 0.1, 0.1)
	buzz = tone(900, 120, 0.45, "saw", vibrato=0.08, vib_rate=50) * adsr(n, 0.002, 0.35, 0.0, 0.0)
	return mix((crackle, 0.8), (lowpass(buzz, 3500), 0.6))


def sfx_hurt() -> np.ndarray:
	# "Aïe!": short cartoon wobble falling down, not scary.
	x = tone(620, 300, 0.25, "square", duty=0.5, vibrato=0.06, vib_rate=18)
	x *= adsr(len(x), 0.003, 0.15, 0.4, 0.08)
	return lowpass(x, 3500)


def sfx_scream() -> np.ndarray:
	# Sonic scream power: big rising "waaah" with heavy vibrato + breathy noise.
	n = int(0.6 * SR)
	voice = tone(330, 660, 0.6, "saw", curve="lin", vibrato=0.05, vib_rate=9)
	voice2 = tone(332, 664, 0.6, "square", duty=0.3, curve="lin", vibrato=0.05, vib_rate=9)
	breath = lowpass(noise(n, step=1), 2500)
	x = mix((lowpass(voice, 2800), 0.7), (lowpass(voice2, 2800), 0.4), (breath, 0.25))
	return x * adsr(n, 0.03, 0.2, 0.75, 0.2)


def sfx_checkpoint() -> np.ndarray:
	# Happy rising arpeggio, tonic + fifth only (C G C G): fits major and minor music.
	return lowpass(arpeggio([72, 79, 84, 91], 0.09, "square", duty=0.25, decay=0.8)
		+ 0.0, 7000)


def sfx_victory() -> np.ndarray:
	# Short fanfare on tonic + fifth only (no third: fits major and minor music).
	lead = np.concatenate([
		arpeggio([67, 72, 79, 72], 0.11, "square", duty=0.25, decay=0.8),
		arpeggio([79], 0.11, "square", duty=0.25, decay=0.8),
		arpeggio([79], 0.11, "square", duty=0.25, decay=0.8),
		arpeggio([84], 0.6, "square", duty=0.25, decay=1.0),
	])
	harm = np.concatenate([
		arpeggio([55, 60, 67, 72], 0.11, "triangle", decay=0.8),
		arpeggio([67, 72], 0.11, "triangle", decay=0.8),
		arpeggio([72], 0.6, "triangle", decay=1.0),
	])
	return lowpass(mix((lead, 0.6), (harm, 0.5)), 7000)


def sfx_fury_full() -> np.ndarray:
	# Fury gauge full: shimmering power-up sweep up with a ding on top.
	sweep = tone(300, 1200, 0.35, "square", duty=0.125, vibrato=0.04, vib_rate=25)
	sweep *= adsr(len(sweep), 0.01, 0.2, 0.6, 0.1)
	ding = arpeggio([91, 96], 0.12, "triangle", decay=1.0)
	return lowpass(np.concatenate([sweep * 0.7, ding]), 7000)


def sfx_respawn() -> np.ndarray:
	# Heroine pops back in: soft "bloop" up then a twinkly sine arpeggio
	# (distinct from the star coin chime). No noise, so the rng order is kept.
	bloop = tone(220, 660, 0.12, "triangle") * adsr(int(0.12 * SR), 0.004, 0.08, 0.5, 0.03)
	twinkle = arpeggio([79, 86, 91, 98], 0.06, "sine", decay=0.9)
	return lowpass(np.concatenate([bloop, twinkle]), 7000)


def sfx_not_ready() -> np.ndarray:
	# Fury pressed too early: quiet, low two-note "boop-boop" going down. Not a buzzer.
	a = tone(330, 300, 0.07, "triangle") * adsr(int(0.07 * SR), 0.003, 0.05, 0.3, 0.02)
	b = tone(250, 220, 0.1, "triangle") * adsr(int(0.1 * SR), 0.003, 0.07, 0.2, 0.03)
	return lowpass(np.concatenate([a, np.zeros(int(0.03 * SR)), b]), 2500)


SFX = {
	"jump": sfx_jump,
	"land": sfx_land,
	"pop": sfx_pop,
	"star": sfx_star,
	"lightning": sfx_lightning,
	"hurt": sfx_hurt,
	"scream": sfx_scream,
	"checkpoint": sfx_checkpoint,
	"victory": sfx_victory,
	"fury_full": sfx_fury_full,
	"respawn": sfx_respawn,
	"not_ready": sfx_not_ready,
}

# Landing and thumps are naturally quieter; per-sound loudness trim.
SFX_GAIN = {"land": 0.8, "star": 0.55, "scream": 0.9, "not_ready": 0.45, "roar": 0.85, "splash": 0.7, "bark": 0.75, "krakoukass": 0.7, "flex": 0.7, "stretch": 0.6, "snap": 0.85}


# --- Music -------------------------------------------------------------------

BPM = 128
BEAT = 60.0 / BPM
STEP = BEAT / 4  # 16th notes
BARS = 16  # 16 bars * 4 beats @128 BPM = 30.0 s


def render_note(midi: float, dur: float, kind: str, duty: float, env: tuple) -> np.ndarray:
	n = int(round(dur * SR))
	ph = phase_from_freq(np.full(n, note_freq(midi)))
	return osc(kind, ph, duty) * adsr(n, *env)


def place(track: np.ndarray, sample: np.ndarray, start_s: float) -> None:
	i = int(round(start_s * SR))
	end = min(len(track), i + len(sample))
	track[i:end] += sample[:end - i]


def drum_kick() -> np.ndarray:
	x = tone(150, 45, 0.15, "sine")
	return x * adsr(len(x), 0.001, 0.13, 0.0, 0.0)


def drum_snare() -> np.ndarray:
	n = int(0.12 * SR)
	return lowpass(noise(n, step=2), 5000) * adsr(n, 0.001, 0.1, 0.0, 0.0) + \
		tone(220, 180, 0.12, "triangle") * adsr(n, 0.001, 0.05, 0.0, 0.0) * 0.5


def drum_hat() -> np.ndarray:
	n = int(0.04 * SR)
	x = noise(n)
	return (x - lowpass(x, 6000)) * adsr(n, 0.0, 0.035, 0.0, 0.0)


# Chord progression (C major, sunny): I - V - vi - IV, twice per 8 bars.
CHORDS = [  # root midi (bass octave), chord tones for arpeggio
	(48, [60, 64, 67]),  # C
	(43, [59, 62, 67]),  # G
	(45, [60, 64, 69]),  # Am
	(41, [60, 65, 69]),  # F
]

# Melody: 2 phrases of 4 bars (each bar = 16 steps). (step, midi, length in steps)
# Pentatonic-ish bouncy tune. None = rest.
PHRASE_A = [
	(0, 76, 2), (2, 79, 2), (4, 81, 2), (6, 79, 2), (8, 76, 4), (12, 72, 4),
	(16, 74, 2), (18, 76, 2), (20, 79, 4), (24, 74, 4), (28, 71, 4),
	(32, 72, 2), (34, 76, 2), (36, 81, 2), (38, 79, 2), (40, 76, 4), (44, 72, 2), (46, 74, 2),
	(48, 77, 2), (50, 76, 2), (52, 74, 2), (54, 72, 2), (56, 74, 8),
]
PHRASE_B = [
	(0, 79, 2), (2, 81, 2), (4, 84, 4), (8, 81, 2), (10, 79, 2), (12, 76, 4),
	(16, 79, 2), (18, 76, 2), (20, 74, 4), (24, 79, 4), (28, 83, 4),
	(32, 84, 2), (34, 83, 2), (36, 81, 2), (38, 79, 2), (40, 76, 2), (42, 79, 2), (44, 81, 4),
	(48, 77, 2), (50, 76, 2), (52, 74, 2), (54, 71, 2), (56, 72, 8),
]


LOOP_TAIL = 1.0  # seconds of room for notes ringing past the loop end


def music_jungle(chords: list = CHORDS, phrase_a: list = PHRASE_A, phrase_b: list = PHRASE_B,
		bpm: float = BPM, lead_duty: float = 0.25, transpose: int = 0, lead_kind: str = "square") -> np.ndarray:
	"""Renders the 16-bar loop, plus LOOP_TAIL seconds of ringing tails."""
	BEAT = 60.0 / bpm
	STEP = BEAT / 4
	total = BARS * 4 * BEAT
	n = int(round((total + LOOP_TAIL) * SR))
	lead = np.zeros(n)
	bass = np.zeros(n)
	arp = np.zeros(n)
	drums = np.zeros(n)
	kick, snare, hat = drum_kick(), drum_snare(), drum_hat()

	# Melody: A A' B A over 16 bars (each phrase 4 bars).
	phrases = [phrase_a, phrase_b, phrase_a, phrase_b]
	for p_i, phrase in enumerate(phrases):
		base = p_i * 64
		for step, midi, length in phrase:
			dur = length * STEP
			s = render_note(midi + transpose, dur * 0.95, lead_kind, lead_duty, (0.005, 0.08, 0.6, 0.04))
			# light vibrato-free echo for a "jungle" airiness
			place(lead, s, (base + step) * STEP)
			place(lead, s * 0.25, (base + step) * STEP + 3 * STEP)

	for bar in range(BARS):
		root, tones = chords[bar % 4]
		root += transpose
		tones = [t + transpose for t in tones]
		bar_t = bar * 16 * STEP
		# Bouncy bass: root on beats, octave on off-beats.
		for beat in range(4):
			r = root if beat % 2 == 0 else root + 12
			place(bass, render_note(r, BEAT * 0.45, "triangle", 0.5, (0.003, 0.05, 0.8, 0.03)), bar_t + beat * BEAT)
			place(bass, render_note(root + 7, BEAT * 0.2, "triangle", 0.5, (0.003, 0.03, 0.7, 0.02)), bar_t + beat * BEAT + 2 * STEP)
		# Soft arpeggio on 16ths, an octave up.
		for s_i in range(16):
			m = tones[s_i % 3] + 12
			place(arp, render_note(m, STEP * 0.8, "square", 0.125, (0.002, 0.04, 0.3, 0.02)), bar_t + s_i * STEP)
		# Drums: kick 1 & 3 (+ syncopated kick), snare 2 & 4, hats on 8ths;
		# bongo-ish fill every 4th bar.
		for beat in (0, 2):
			place(drums, kick, bar_t + beat * BEAT)
		place(drums, kick * 0.7, bar_t + 10 * STEP)
		for beat in (1, 3):
			place(drums, snare, bar_t + beat * BEAT)
		for e in range(8):
			place(drums, hat * (1.0 if e % 2 else 0.6), bar_t + e * 2 * STEP)
		if bar % 4 == 3:
			for k, m in enumerate([67, 64, 62, 60]):
				bongo = tone(note_freq(m) * 1.5, note_freq(m), 0.08, "sine") * adsr(int(0.08 * SR), 0.001, 0.07, 0.0, 0.0)
				place(drums, bongo, bar_t + (12 + k) * STEP)

	return mix((lowpass(lead, 6000), 0.30), (bass, 0.45), (lowpass(arp, 4000), 0.10), (drums, 0.45))


def music_jungle_seamless(full: np.ndarray | None = None, bpm: float = BPM) -> np.ndarray:
	"""Folds the tails that ring past the loop end back onto its start, so the
	loop point is seamless (what plays after the wrap is exactly what a
	continuous performance would sound like)."""
	if full is None:
		full = music_jungle()
	n = int(round(BARS * 4 * (60.0 / bpm) * SR))
	looped = full[:n].copy()
	looped[:len(full) - n] += full[n:]
	return normalise(looped, MUSIC_PEAK, target_rms=None)


# Volcano: same bouncy engine, but a cheeky minor "lava-hop" (D dorian),
# a bit slower and with a rounder lead. Still happy, never scary.
VOLCANO_BPM = 116
VOLCANO_CHORDS = [
	(50, [62, 65, 69]),  # Dm
	(43, [59, 62, 67]),  # G
	(45, [60, 64, 69]),  # Am
	(46, [62, 65, 70]),  # Bb
]
VOLCANO_A = [
	(0, 74, 2), (2, 77, 2), (4, 79, 2), (6, 77, 2), (8, 74, 4), (12, 69, 4),
	(16, 72, 2), (18, 74, 2), (20, 77, 4), (24, 76, 4), (28, 72, 4),
	(32, 74, 2), (34, 74, 2), (36, 81, 2), (38, 79, 2), (40, 77, 2), (42, 76, 2), (44, 74, 4),
	(48, 70, 2), (50, 72, 2), (52, 74, 2), (54, 76, 2), (56, 74, 8),
]
VOLCANO_B = [
	(0, 81, 2), (2, 79, 2), (4, 77, 4), (8, 79, 2), (10, 77, 2), (12, 74, 4),
	(16, 79, 4), (20, 76, 2), (22, 72, 2), (24, 74, 8),
	(32, 77, 2), (34, 79, 2), (36, 81, 2), (38, 82, 2), (40, 81, 4), (44, 77, 4),
	(48, 76, 2), (50, 74, 2), (52, 72, 2), (54, 69, 2), (56, 74, 8),
]


# Beach: sunny "island" swing in G major (I - vi - IV - V), a little slower
# than the jungle, with a soft round lead. Happy and relaxed.
BEACH_BPM = 112
BEACH_CHORDS = [
	(43, [59, 62, 67]),  # G
	(40, [59, 64, 67]),  # Em
	(48, [60, 64, 67]),  # C
	(50, [62, 66, 69]),  # D
]
BEACH_A = [
	(0, 79, 3), (3, 83, 1), (4, 86, 4), (8, 83, 2), (10, 79, 2), (12, 76, 4),
	(16, 79, 3), (19, 76, 1), (20, 71, 4), (24, 76, 4), (28, 79, 4),
	(32, 84, 3), (35, 81, 1), (36, 79, 4), (40, 76, 2), (42, 79, 2), (44, 84, 4),
	(48, 83, 2), (50, 81, 2), (52, 78, 2), (54, 81, 2), (56, 79, 8),
]
BEACH_B = [
	(0, 86, 2), (2, 83, 2), (4, 79, 4), (8, 83, 2), (10, 86, 2), (12, 88, 4),
	(16, 88, 3), (19, 84, 1), (20, 79, 4), (24, 84, 4), (28, 88, 4),
	(32, 84, 2), (34, 86, 2), (36, 88, 4), (40, 86, 2), (42, 84, 2), (44, 81, 4),
	(48, 81, 2), (50, 83, 2), (52, 85, 2), (54, 86, 2), (56, 86, 8),
]


def music_beach() -> np.ndarray:
	full = music_jungle(BEACH_CHORDS, BEACH_A, BEACH_B, BEACH_BPM, lead_duty=0.25)
	return music_jungle_seamless(full, BEACH_BPM)


def music_volcano() -> np.ndarray:
	full = music_jungle(VOLCANO_CHORDS, VOLCANO_A, VOLCANO_B, VOLCANO_BPM, lead_duty=0.5)
	return music_jungle_seamless(full, VOLCANO_BPM)


# Clouds: floaty, dreamy major (F lydian-ish), slower, soft triangle-ish lead.
CLOUD_BPM = 112
CLOUD_CHORDS = [
	(53, [60, 65, 69]),  # F
	(48, [60, 64, 67]),  # C
	(50, [62, 65, 69]),  # Dm
	(46, [62, 65, 70]),  # Bb
]
CLOUD_A = [
	(0, 77, 4), (4, 81, 2), (6, 84, 2), (8, 81, 4), (12, 77, 4),
	(16, 79, 4), (20, 76, 2), (22, 79, 2), (24, 84, 8),
	(32, 81, 2), (34, 77, 2), (36, 74, 4), (40, 77, 4), (44, 81, 4),
	(48, 82, 4), (52, 79, 2), (54, 77, 2), (56, 77, 8),
]
CLOUD_B = [
	(0, 84, 4), (4, 88, 2), (6, 86, 2), (8, 84, 4), (12, 81, 4),
	(16, 79, 2), (18, 83, 2), (20, 84, 4), (24, 79, 4), (28, 76, 4),
	(32, 77, 2), (34, 81, 2), (36, 86, 4), (40, 84, 4), (44, 81, 4),
	(48, 82, 2), (50, 81, 2), (52, 79, 2), (54, 74, 2), (56, 77, 8),
]


def music_clouds() -> np.ndarray:
	full = music_jungle(CLOUD_CHORDS, CLOUD_A, CLOUD_B, CLOUD_BPM, lead_duty=0.25)
	return music_jungle_seamless(full, CLOUD_BPM)


def sfx_roar() -> np.ndarray:
	# Cartoon T-Rex "ROOOAR": growly low sweep + rumbling noise, more silly than scary.
	n = 0.8
	growl = tone(140, 70, n, "saw", vibrato=0.08, vib_rate=18) * adsr(int(n * SR), 0.05, 0.3, 0.6, 0.3)
	rumble = lowpass(noise(int(n * SR), step=4), 700) * adsr(int(n * SR), 0.05, 0.4, 0.4, 0.3)
	return lowpass(mix((growl, 1.0), (rumble, 0.7)), 2500)


def sfx_boss_hit() -> np.ndarray:
	# Big rubbery "BOING-bonk" on the T-Rex's head.
	bonk = tone(300, 120, 0.12, "triangle") * adsr(int(0.12 * SR), 0.001, 0.1, 0.0, 0.0)
	boing = tone(180, 520, 0.35, "square", duty=0.25, vibrato=0.06, vib_rate=22) * adsr(int(0.35 * SR), 0.004, 0.2, 0.3, 0.1)
	out = np.zeros(int(0.45 * SR))
	place(out, bonk, 0.0)
	place(out, boing * 0.8, 0.06)
	return lowpass(out, 6000)


def sfx_geyser() -> np.ndarray:
	# Fizzy "fshhh-WHEE": hiss of steam rising in pitch.
	n = 0.5
	hiss = lowpass(noise(int(n * SR)), 5000) * adsr(int(n * SR), 0.01, 0.35, 0.2, 0.1)
	whee = tone(300, 1100, n, "sine", vibrato=0.04, vib_rate=12) * adsr(int(n * SR), 0.02, 0.3, 0.4, 0.1)
	return mix((hiss, 0.6), (whee, 0.8))


def sfx_splash() -> np.ndarray:
	# Funny "bloup!" when falling in lava (or a pit): bubbly downward blips.
	out = np.zeros(int(0.4 * SR))
	for i, f in enumerate([700, 500, 350]):
		b = tone(f * 1.4, f, 0.09, "sine") * adsr(int(0.09 * SR), 0.002, 0.08, 0.0, 0.0)
		place(out, b, i * 0.1)
	return out


# Ice floe: a gentle music-box loop (E minor pentatonic, soft sine lead),
# slower and twinkly. Same engine, still cheerful.
ICE_BPM = 112
ICE_CHORDS = [
	(40, [59, 64, 67]),  # Em
	(48, [60, 64, 67]),  # C
	(43, [59, 62, 67]),  # G
	(50, [62, 66, 69]),  # D
]
ICE_A = [
	(0, 83, 2), (2, 86, 2), (4, 83, 4), (8, 79, 4), (12, 76, 4),
	(16, 79, 2), (18, 83, 2), (20, 81, 4), (24, 79, 4), (28, 76, 4),
	(32, 74, 2), (34, 79, 2), (36, 83, 4), (40, 86, 4), (44, 83, 4),
	(48, 81, 2), (50, 79, 2), (52, 78, 4), (56, 74, 8),
]
ICE_B = [
	(0, 88, 2), (2, 86, 2), (4, 83, 4), (8, 86, 4), (12, 83, 4),
	(16, 84, 2), (18, 83, 2), (20, 79, 4), (24, 76, 4), (28, 79, 4),
	(32, 81, 2), (34, 83, 2), (36, 86, 4), (40, 83, 4), (44, 81, 4),
	(48, 78, 2), (50, 81, 2), (52, 83, 2), (54, 81, 2), (56, 83, 8),
]


def music_ice() -> np.ndarray:
	full = music_jungle(ICE_CHORDS, ICE_A, ICE_B, ICE_BPM, transpose=0, lead_kind="sine")
	return music_jungle_seamless(full, ICE_BPM)


# --- Creature voices (additive "vowel" synthesis) ------------------------------

def vowel(f0_start: float, f0_end: float, dur: float, formants: list[tuple[float, float]],
		vibrato: float = 0.0, vib_rate: float = 7.0) -> np.ndarray:
	"""A sung cartoon vowel: harmonics of a gliding f0, shaped by formant bumps (Hz, width)."""
	t = t_axis(dur)
	f0 = f0_start * (f0_end / f0_start) ** (t / dur)
	if vibrato:
		f0 = f0 * (1 + vibrato * np.sin(2 * np.pi * vib_rate * t))
	ph = phase_from_freq(f0)
	out = np.zeros(len(t))
	for k in range(1, 40):
		fk = f0 * k
		amp = sum(np.exp(-((fk - fc) / bw) ** 2) for fc, bw in formants) / k ** 0.3
		amp = np.where(fk < SR / 2.2, amp, 0.0)
		out += amp * np.sin(2 * np.pi * k * ph)
	return out


VOWEL_A = [(800, 260), (1250, 320), (2600, 500)]
VOWEL_OU = [(330, 160), (800, 260)]
VOWEL_M = [(260, 140), (2200, 400)]


def highpass_noise(n: int, cutoff: float) -> np.ndarray:
	x = noise(n)
	return x - lowpass(x, cutoff)


def sfx_bark() -> np.ndarray:
	# Small, happy sausage dog: "wouf-wouf!" (short gliding "ou" vowels with a breathy attack).
	out = np.zeros(int(0.42 * SR))
	for i, (a, b) in enumerate([(620, 390), (700, 430)]):
		n = int(0.13 * SR)
		w = vowel(a, b, 0.13, VOWEL_OU + [(1200, 300)]) * adsr(n, 0.008, 0.08, 0.3, 0.03)
		h = lowpass(noise(int(0.03 * SR)), 2500) * adsr(int(0.03 * SR), 0.0, 0.03, 0.0, 0.0)
		place(out, w, i * 0.2)
		place(out, h * 0.5, i * 0.2)
	return lowpass(out, 6000)


def sfx_krakoukass() -> np.ndarray:
	# The Krakoukass's call: "KRA-KOU-KASS!", a squawky parrot-ish voice.
	out = np.zeros(int(0.72 * SR))
	parts = [(0.0, 0.14, 720, 640, VOWEL_A), (0.19, 0.13, 900, 820, VOWEL_OU + [(1100, 260)]), (0.37, 0.16, 1050, 760, VOWEL_A)]
	for start, dur, a, b, form in parts:
		n = int(dur * SR)
		click = highpass_noise(int(0.018 * SR), 2500) * adsr(int(0.018 * SR), 0.0, 0.018, 0.0, 0.0)
		v = vowel(a, b, dur, form, vibrato=0.05, vib_rate=28) * adsr(n, 0.006, 0.06, 0.55, 0.04)
		place(out, click * 0.6, start)
		place(out, v, start + 0.012)
	ss = highpass_noise(int(0.16 * SR), 4500) * adsr(int(0.16 * SR), 0.01, 0.1, 0.4, 0.05)
	place(out, ss * 0.5, 0.53)
	return out


def sfx_flex() -> np.ndarray:
	# Bodybuilder showing off: a straining "hmmmmm-PF!" then a little sparkle "ting".
	n = int(0.42 * SR)
	hum = vowel(115, 175, 0.42, VOWEL_M, vibrato=0.04, vib_rate=11) * adsr(n, 0.04, 0.1, 0.8, 0.06)
	pf = lowpass(noise(int(0.07 * SR)), 1600) * adsr(int(0.07 * SR), 0.0, 0.07, 0.0, 0.0)
	ting = mix((tone(1760, 1760, 0.3, "sine"), 0.7), (tone(2637, 2637, 0.3, "sine"), 0.4)) * adsr(int(0.3 * SR), 0.002, 0.28, 0.0, 0.0)
	out = np.zeros(int(0.85 * SR))
	place(out, hum, 0.0)
	place(out, pf * 0.9, 0.42)
	place(out, ting * 0.45, 0.5)
	return out


def sfx_stretch() -> np.ndarray:
	# Grabbing the workout band: a rubbery "wiiiing" creaking up.
	n = int(0.5 * SR)
	t = t_axis(0.5)
	creak = tone(140, 420, 0.5, "saw", vibrato=0.12, vib_rate=30) * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t))
	return lowpass(creak, 2200) * adsr(n, 0.02, 0.2, 0.7, 0.1)


def sfx_snap() -> np.ndarray:
	# The band snaps and whips the champion: a bright "CLAC!" + a rubbery twang.
	crack = highpass_noise(int(0.05 * SR), 2000) * adsr(int(0.05 * SR), 0.0, 0.05, 0.0, 0.0)
	twang = tone(520, 160, 0.4, "triangle", vibrato=0.1, vib_rate=26) * adsr(int(0.4 * SR), 0.002, 0.3, 0.2, 0.1)
	out = np.zeros(int(0.45 * SR))
	place(out, crack, 0.0)
	place(out, lowpass(twang, 4000) * 0.8, 0.01)
	return out


# Added after the jungle loop was made: rendered after it, so the fixed-seed
# noise of the older sounds and of the jungle loop stays identical.
SFX_EXTRA = {
	"roar": sfx_roar,
	"boss_hit": sfx_boss_hit,
	"geyser": sfx_geyser,
	"splash": sfx_splash,
	"bark": sfx_bark,
	"krakoukass": sfx_krakoukass,
	"flex": sfx_flex,
	"stretch": sfx_stretch,
	"snap": sfx_snap,
}


# --- Output ------------------------------------------------------------------

def write_wav(path: str, x: np.ndarray) -> None:
	os.makedirs(os.path.dirname(path), exist_ok=True)
	data = np.clip(x, -1.0, 1.0)
	pcm = (data * 32767).astype("<i2")
	with wave.open(path, "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(SR)
		w.writeframes(pcm.tobytes())


def stats(name: str, x: np.ndarray) -> str:
	peak = float(np.max(np.abs(x)))
	rms = float(np.sqrt(np.mean(x ** 2)))
	clip = int(np.sum(np.abs(x) >= 0.999))
	return f"{name:12s} dur={len(x) / SR:6.3f}s peak={peak:.3f} ({20 * np.log10(peak):+.1f} dBFS) " \
		f"rms={rms:.3f} ({20 * np.log10(max(rms, 1e-9)):+.1f} dBFS) clipped={clip}"


def main() -> int:
	ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	ap.add_argument("--check", action="store_true", help="only print levels, write nothing")
	args = ap.parse_args()

	for name, fn in SFX.items():
		x = fade(normalise(fn()) * SFX_GAIN.get(name, 1.0))
		print(stats(name, x))
		if not args.check:
			write_wav(os.path.join(SFX_DIR, name + ".wav"), x)

	for name, fn in SFX_EXTRA.items():
		x = fade(normalise(fn()) * SFX_GAIN.get(name, 1.0))
		print(stats(name, x))
		if not args.check:
			write_wav(os.path.join(SFX_DIR, name + ".wav"), x)
	# Music is now composed by tools/music/compose.py (MIDI + SoundFont); the old
	# chiptune generators above are kept for reference but no longer write the OGGs.
	return 0


def write_music(name: str, music: np.ndarray) -> None:
	ffmpeg = shutil.which("ffmpeg")
	ogg = os.path.join(MUSIC_DIR, name + ".ogg")
	if ffmpeg:
		with tempfile.TemporaryDirectory() as tmp:
			src = os.path.join(tmp, name + ".wav")
			write_wav(src, music)
			os.makedirs(MUSIC_DIR, exist_ok=True)
			subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", src, "-c:a", "libvorbis",
				"-q:a", "5", "-map_metadata", "-1", "-fflags", "+bitexact", ogg], check=True)
		print("wrote", os.path.relpath(ogg, ROOT))
	else:
		write_wav(os.path.join(MUSIC_DIR, name + ".wav"), music)
		print("ffmpeg not found: wrote", name + ".wav")


if __name__ == "__main__":
	sys.exit(main())
