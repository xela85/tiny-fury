#!/usr/bin/env python3
"""Composes Tiny Fury's world themes: MIDI -> FluidSynth (GM SoundFont) -> OGG.

Each world has its own tempo, key, instruments, rhythm and a long form
(intro, A, B, variation, bridge, A', outro) of 1.5-2 minutes, so the music
does not feel like a short repeating loop. Melodies are generated from a
seeded random walk over the scale, anchored on chord tones, with phrase
repetition and variation.  Result is deterministic.

Usage:  python3 tools/music/compose.py [world ...]   (default: all worlds)
Needs:  fluidsynth, ffmpeg, a GM SoundFont (FluidR3_GM.sf2, MIT-style licence).
Output: assets/audio/music/<name>.ogg  (seamless loop)
"""
import os, random, struct, subprocess, sys, tempfile, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "audio", "music")
SF2 = os.environ.get("SF2", "/usr/share/sounds/sf2/FluidR3_GM.sf2")
PPQ = 480
SR = 44100

MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]
DORIAN = [0, 2, 3, 5, 7, 9, 10]
LYDIAN = [0, 2, 4, 6, 7, 9, 11]
MIXO = [0, 2, 4, 5, 7, 9, 10]
PENTA_MAJ = [0, 2, 4, 7, 9]
PENTA_MIN = [0, 3, 5, 7, 10]

# GM drum notes
KICK, SNARE, SIDE, HAT, OHAT, RIDE, SHAKER, CLAVE = 36, 38, 37, 42, 46, 51, 70, 75
TOM_L, TOM_M, TOM_H = 41, 45, 50
BONGO_H, BONGO_L, CONGA_H, CONGA_L, CONGA_M = 60, 61, 63, 64, 62
CABASA, TRI, CLAP, TAMB, COWBELL = 69, 81, 39, 54, 56


class Midi:
	def __init__(self, bpm):
		self.bpm = bpm
		self.ev = []  # (tick, order, bytes)
		self.rng = random.Random(7)

	def prog(self, ch, p, vol=100, pan=64, rev=60, cho=20):
		for cc, v in ((7, vol), (10, pan), (91, rev), (93, cho)):
			self.ev.append((0, 0, bytes([0xB0 | ch, cc, v])))
		if ch != 9:
			self.ev.append((0, 0, bytes([0xC0 | ch, p])))

	def note(self, ch, t, dur, pitch, vel, human=True):
		"""t, dur in beats."""
		if human:
			t += self.rng.uniform(-0.012, 0.012) if t > 0 else 0
			vel += self.rng.randint(-6, 6)
		tick = max(0, int(t * PPQ))
		off = tick + max(10, int(dur * PPQ))
		vel = max(1, min(127, int(vel)))
		self.ev.append((tick, 2, bytes([0x90 | ch, pitch, vel])))
		self.ev.append((off, 1, bytes([0x80 | ch, pitch, 0])))

	def save(self, path):
		def vlq(n):
			b = [n & 0x7F]
			n >>= 7
			while n:
				b.append((n & 0x7F) | 0x80)
				n >>= 7
			return bytes(reversed(b))
		tempo = int(60_000_000 / self.bpm)
		data = b"\x00\xff\x51\x03" + tempo.to_bytes(3, "big")
		last = 0
		for tick, _, msg in sorted(self.ev, key=lambda e: (e[0], e[1])):
			data += vlq(tick - last) + msg
			last = tick
		data += b"\x00\xff\x2f\x00"
		with open(path, "wb") as f:
			f.write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, PPQ))
			f.write(b"MTrk" + struct.pack(">I", len(data)) + data)


def chord_notes(root, kind, octave=4):
	base = 12 * (octave + 1) + root
	iv = {"maj": [0, 4, 7], "min": [0, 3, 7], "maj7": [0, 4, 7, 11], "min7": [0, 3, 7, 10],
		"dom7": [0, 4, 7, 10], "sus2": [0, 2, 7], "sus4": [0, 5, 7], "add9": [0, 4, 7, 14],
		"min9": [0, 3, 7, 14], "lyd": [0, 4, 7, 11, 18]}[kind]
	return [base + i for i in iv]


NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def parse_chord(s):
	"""'Dm7' 'F#' 'Bbmaj7' 'Gsus2' -> (root_pc, kind)"""
	r = NOTE[s[0]]
	i = 1
	if len(s) > 1 and s[1] == "#":
		r += 1; i = 2
	elif len(s) > 1 and s[1] == "b":
		r -= 1; i = 2
	q = s[i:]
	kind = {"": "maj", "m": "min", "maj7": "maj7", "m7": "min7", "7": "dom7", "sus2": "sus2",
		"sus4": "sus4", "add9": "add9", "m9": "min9", "lyd": "lyd"}[q]
	return r % 12, kind


def melody_phrase(rng, scale, key, chords, bars, lo, hi, density, beats_per_bar=4, rest_p=0.15,
		motif=None, steps=(-2, -1, -1, 0, 1, 1, 2, 3, -3)):
	"""Returns [(beat, dur, pitch)] over `bars`. Notes land on chord tones on strong beats."""
	pcs = [(key + s) % 12 for s in scale]
	pool = [p for p in range(lo, hi + 1) if p % 12 in pcs]
	def nearest(p, targets):
		return min(targets, key=lambda x: abs(x - p))
	out = []
	idx = rng.randrange(len(pool) // 3, 2 * len(pool) // 3)
	rhythms = {"sparse": [2, 1, 1, 2, 1, 1, 4, 3, 1], "mid": [1, 0.5, 0.5, 1, 1, 1, 2, 0.5, 0.5, 1.5, 1],
		"busy": [0.5, 0.5, 0.5, 0.5, 1, 0.5, 0.5, 1, 0.75, 0.25, 0.5, 0.5]}[density]
	t = 0.0
	total = bars * beats_per_bar
	ri = rng.randrange(len(rhythms))
	while t < total - 1e-6:
		d = min(rhythms[ri % len(rhythms)], total - t)
		ri += 1
		bar = int(t // beats_per_bar)
		ch = chords[min(bar, len(chords) - 1)]
		root, kind = parse_chord(ch)
		ctones = {n % 12 for n in chord_notes(root, kind)}
		if rng.random() < rest_p and t > 0:
			t += d
			continue
		idx = max(0, min(len(pool) - 1, idx + rng.choice(steps)))
		strong = abs(t % beats_per_bar) < 1e-6 or abs(t % beats_per_bar - 2) < 1e-6
		if strong:
			cands = [p for p in pool if p % 12 in ctones]
			if cands:
				p = nearest(pool[idx], cands)
				idx = pool.index(p)
		out.append((t, d * 0.92, pool[idx]))
		t += d
	# resolve: last note to chord root-ish
	if out:
		root, kind = parse_chord(chords[min(bars - 1, len(chords) - 1)])
		cands = [p for p in pool if p % 12 in {n % 12 for n in chord_notes(root, kind)}]
		t0, d0, p0 = out[-1]
		out[-1] = (t0, d0, nearest(p0, cands))
	return out


def vary(rng, phrase, scale, key, amount=0.3):
	pcs = [(key + s) % 12 for s in scale]
	res = []
	for t, d, p in phrase:
		if rng.random() < amount:
			p += rng.choice((-2, -1, 1, 2))
			while p % 12 not in pcs:
				p += 1
		res.append((t, d, p))
	return res


# ---------------------------------------------------------------- arrangement helpers

def comp_pad(m, ch, t, chords, bpb, octave=3, vel=62, dur_mult=1.0):
	for i, c in enumerate(chords):
		r, k = parse_chord(c)
		for n in chord_notes(r, k, octave):
			m.note(ch, t + i * bpb, bpb * dur_mult, n, vel)


def bass_line(m, ch, t, chords, bpb, style, vel=88, octave=2):
	for i, c in enumerate(chords):
		r, k = parse_chord(c)
		root = 12 * (octave + 1) + r
		fifth = root + 7
		b = t + i * bpb
		if style == "root":
			m.note(ch, b, bpb * 0.9, root, vel)
		elif style == "pulse":  # root, root, fifth, octave
			for j, (off, dd, n) in enumerate([(0, 1.0, root), (1.5, 0.5, root), (2, 1.0, fifth), (3, 0.5, root + 12), (3.5, 0.5, fifth)]):
				m.note(ch, b + off, dd * 0.9, n, vel - (6 if j else 0))
		elif style == "walk":
			for j, n in enumerate([root, root + 7, root + 12, root + 7]):
				m.note(ch, b + j, 0.9, n, vel - (4 if j % 2 else 0))
		elif style == "tropical":  # offbeat latin tumbao
			for off, dd, n in [(0, 0.75, root), (1.5, 0.5, fifth), (2, 0.75, root), (3.5, 0.5, root + 12)]:
				m.note(ch, b + off, dd, n, vel)
		elif style == "long":
			m.note(ch, b, bpb * 0.98, root, vel - 8)
		elif style == "drive":  # eighths
			for j in range(int(bpb * 2)):
				m.note(ch, b + j * 0.5, 0.45, root if j % 4 != 3 else fifth, vel - (8 if j % 2 else 0))


def arp(m, ch, t, chords, bpb, octave, pattern, vel=60, step=0.5):
	for i, c in enumerate(chords):
		r, k = parse_chord(c)
		ns = chord_notes(r, k, octave)
		ns = ns + [n + 12 for n in ns]
		for j in range(int(bpb / step)):
			n = ns[pattern[j % len(pattern)] % len(ns)]
			m.note(ch, t + i * bpb + j * step, step * 1.6, n, vel - (8 if j % 2 else 0))


def drums(m, t, bars, bpb, style, intensity=1.0, fill=False):
	rng = m.rng
	for b in range(bars):
		o = t + b * bpb
		last = (b == bars - 1) and fill
		def h(off, n, v, d=0.2):
			m.note(9, o + off, d, n, int(v * intensity))
		if style == "jungle":  # toms + congas + shaker, 4/4 swung groove
			h(0, TOM_L, 95); h(1.5, CONGA_L, 70); h(2, TOM_M, 80); h(2.75, CONGA_H, 70); h(3.5, BONGO_H, 65)
			h(1, CLAVE, 55)
			for k in range(8): h(k * 0.5, SHAKER, 40 + (12 if k % 2 else 0))
			if last: [h(3 + k * 0.25, TOM_H - k * 3, 75 + k * 6) for k in range(4)]
		elif style == "volcano":  # taiko stomp
			h(0, KICK, 105); h(0, TOM_L, 100); h(1.5, TOM_L, 80); h(2, KICK, 100); h(2, SNARE, 70); h(3, TOM_M, 70); h(3.5, TOM_L, 90)
			for k in range(4): h(k, CABASA, 38)
			if last: [h(3 + k * 0.25, TOM_L + (3 - k) * 3, 80 + k * 8) for k in range(4)]
		elif style == "ice":  # barely there: soft ride + tick
			h(0, KICK, 50); h(2, SIDE, 40)
			for k in range(4): h(k, TRI if False else HAT, 25)
		elif style == "beach":  # reggae/latin
			h(0, KICK, 82); h(2, KICK, 75); h(1, SIDE, 65); h(3, SIDE, 65)
			for k in range(8): h(k * 0.5, SHAKER, 40 + (14 if k % 2 else 0))
			h(1.5, CONGA_H, 60); h(2.5, CONGA_L, 60); h(3.5, CONGA_M, 60)
			h(0, COWBELL, 40)
			if last: [h(3 + k * 0.25, BONGO_H if k % 2 else BONGO_L, 65 + k * 6) for k in range(4)]
		elif style == "cloud":  # airy: ride + soft kick on 1
			h(0, KICK, 55)
			h(1, RIDE, 28); h(2.5, RIDE, 26); h(3.5, SHAKER, 28)
			h(2, SIDE, 35)


# ---------------------------------------------------------------- worlds

def build_world(w):
	rng = random.Random(w["seed"])
	bpb = 4
	m = Midi(w["bpm"])
	for ch, spec in w["inst"].items():
		m.prog(ch, *spec)
	m.rng = random.Random(w["seed"] + 1)
	scale, key = w["scale"], w["key"]
	secs = w["form"]
	t = 0.0
	motifs = {}
	for name, sec in secs:
		prog = w["chords"][sec["chords"]]
		bars = sec["bars"]
		chords = (prog * ((bars + len(prog) - 1) // len(prog)))[:bars]
		layers = sec["layers"]
		if "pad" in layers:
			comp_pad(m, 1, t, chords, bpb, octave=w.get("pad_oct", 3), vel=w.get("pad_vel", 58))
		if "bass" in layers:
			bass_line(m, 2, t, chords, bpb, w["bass_style"] if sec.get("bass") is None else sec["bass"], vel=w.get("bass_vel", 86))
		if "arp" in layers:
			arp(m, 3, t, chords, bpb, w.get("arp_oct", 4), w["arp_pattern"], vel=w.get("arp_vel", 56), step=w.get("arp_step", 0.5))
		if "drums" in layers:
			drums(m, t, bars, bpb, w["drums"], sec.get("drum_int", 1.0), fill=True)
		for lead_ch, lead_key, dens in (("lead", 4, sec.get("dens", "mid")), ("counter", 5, "sparse")):
			if lead_key == 5 and "counter" not in layers:
				continue
			if lead_key == 4 and "lead" not in layers:
				continue
			mkey = (name[0], lead_ch)
			phrase_bars = 2 if bars >= 2 else bars
			lo, hi = w["lead_range"] if lead_ch == "lead" else w["counter_range"]
			if mkey not in motifs:
				motifs[mkey] = melody_phrase(rng, scale, key, chords[:phrase_bars], phrase_bars, lo, hi, dens,
					rest_p=w.get("rest", 0.15))
			base = motifs[mkey]
			notes = []
			nph = max(1, bars // phrase_bars)
			for q in range(nph):
				ph = base if q % 2 == 0 else vary(rng, base, scale, key, 0.35)
				# on different chords the same phrase is re-anchored to the new chord tones
				if q >= 1:
					ph = melody_phrase(random.Random(w["seed"] + q + hash(name) % 97), scale, key, chords[q * phrase_bars:(q + 1) * phrase_bars] or chords[:phrase_bars], phrase_bars, lo, hi, dens, rest_p=w.get("rest", 0.15)) if sec.get("fresh") else ph
				notes += [(q * phrase_bars * bpb + a, d, p) for a, d, p in ph]
			ch_midi = 4 if lead_ch == "lead" else 5
			for a, d, p in notes:
				v = sec.get("lead_vel", 84) if lead_ch == "lead" else 56
				m.note(ch_midi, t + a, d, p + sec.get("shift", 0) if lead_ch == "lead" else p, v)
		t += bars * bpb
	return m, t


WORLDS = {}

# ---- Jungle: marimba + kalimba + flute, warm, tribal groove (D mixolydian)
WORLDS["jungle_loop"] = dict(
	seed=11, bpm=104, key=2, scale=MIXO, lead_range=(62, 86), counter_range=(69, 91), rest=0.2,
	inst={1: (89, 60, 40, 80, 40), 2: (33, 92, 64, 20, 0), 3: (108, 80, 90, 70, 20), 4: (12, 100, 54, 55, 15),
		5: (73, 78, 78, 70, 20), 9: (0, 100, 64, 40, 0)},
	chords={"A": ["D", "D", "C", "G"], "B": ["Bm7", "G", "D", "A"], "C": ["Em7", "Em7", "G", "A"]},
	bass_style="tropical", drums="jungle", arp_pattern=[0, 2, 1, 3, 2, 4, 1, 3],
	form=[("intro", dict(bars=4, chords="A", layers=["pad", "arp"])),
		("A", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "arp"], dens="mid", drum_int=0.8)),
		("B", dict(bars=8, chords="B", layers=["pad", "bass", "drums", "lead", "counter"], dens="busy", fresh=True)),
		("A2", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "counter", "arp"], dens="mid", shift=0)),
		("C", dict(bars=8, chords="C", layers=["pad", "arp", "counter"], dens="sparse", bass="long")),
		("B2", dict(bars=8, chords="B", layers=["pad", "bass", "drums", "lead", "arp"], dens="busy", fresh=True, drum_int=1.1)),
		("A3", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "counter"], dens="mid", fresh=True)),
		("outro", dict(bars=4, chords="A", layers=["pad", "arp", "bass"]))])

# ---- Volcan: low strings ostinato, brass, taiko, choir (E phrygian-ish minor)
WORLDS["volcano_loop"] = dict(
	seed=23, bpm=98, key=4, scale=MINOR, lead_range=(55, 79), counter_range=(64, 84), rest=0.1, bass_vel=96,
	inst={1: (52, 62, 64, 85, 30), 2: (33, 100, 64, 15, 0), 3: (48, 76, 40, 60, 20), 4: (61, 96, 74, 55, 10),
		5: (56, 82, 54, 60, 10), 9: (0, 110, 64, 45, 0)},
	chords={"A": ["Em", "Em", "C", "D"], "B": ["Am", "Am", "C", "B"], "C": ["Em", "G", "Bb", "B"]},
	bass_style="drive", drums="volcano", arp_pattern=[0, 0, 2, 0, 1, 0, 2, 3], arp_oct=2, arp_vel=70, arp_step=0.5, pad_vel=64,
	form=[("intro", dict(bars=4, chords="A", layers=["pad", "arp", "drums"], drum_int=0.7)),
		("A", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "arp"], dens="mid")),
		("B", dict(bars=8, chords="B", layers=["pad", "bass", "drums", "lead", "arp", "counter"], dens="busy", fresh=True, drum_int=1.15)),
		("A2", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "arp"], dens="mid", shift=0)),
		("C", dict(bars=8, chords="C", layers=["pad", "arp", "drums", "counter"], dens="sparse", bass="long", drum_int=0.6)),
		("B2", dict(bars=8, chords="B", layers=["pad", "bass", "drums", "lead", "arp", "counter"], dens="busy", fresh=True, drum_int=1.2)),
		("A3", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "arp"], dens="mid", fresh=True)),
		("outro", dict(bars=4, chords="A", layers=["pad", "arp", "bass"]))])

# ---- Banquise: celesta, harp, music box, strings, glassy (E lydian)
WORLDS["ice_loop"] = dict(
	seed=31, bpm=80, key=4, scale=LYDIAN, lead_range=(72, 96), counter_range=(60, 84), rest=0.25, pad_vel=50, bass_vel=70,
	inst={1: (49, 56, 40, 90, 50), 2: (42, 74, 64, 40, 0), 3: (46, 70, 86, 75, 30), 4: (8, 92, 60, 85, 30),
		5: (10, 70, 36, 80, 30), 9: (0, 70, 64, 50, 0)},
	chords={"A": ["Emaj7", "Emaj7", "Cmaj7", "Amaj7"], "B": ["C#m7", "Amaj7", "Emaj7", "B"], "C": ["Amaj7", "G#m7", "F#m7", "B"]},
	bass_style="long", drums="ice", arp_pattern=[0, 1, 2, 3, 2, 1, 4, 2], arp_oct=4, arp_step=0.5, arp_vel=52,
	form=[("intro", dict(bars=4, chords="A", layers=["pad", "arp"])),
		("A", dict(bars=8, chords="A", layers=["pad", "bass", "arp", "lead"], dens="sparse")),
		("B", dict(bars=8, chords="B", layers=["pad", "bass", "arp", "lead", "counter", "drums"], dens="mid", fresh=True)),
		("A2", dict(bars=8, chords="A", layers=["pad", "bass", "lead", "counter", "drums"], dens="sparse")),
		("C", dict(bars=8, chords="C", layers=["pad", "arp", "counter"], dens="sparse")),
		("B2", dict(bars=8, chords="B", layers=["pad", "bass", "arp", "lead", "drums"], dens="mid", fresh=True)),
		("A3", dict(bars=8, chords="A", layers=["pad", "bass", "arp", "lead", "counter"], dens="sparse", fresh=True)),
		("outro", dict(bars=4, chords="A", layers=["pad", "arp"]))])

# ---- Plage: nylon guitar, steel drum, marimba, latin groove (G major)
WORLDS["beach_loop"] = dict(
	seed=43, bpm=112, key=7, scale=MAJOR, lead_range=(67, 90), counter_range=(72, 93), rest=0.18, pad_vel=46,
	inst={1: (24, 70, 44, 70, 30), 2: (32, 94, 64, 20, 0), 3: (24, 78, 84, 50, 20), 4: (114, 98, 60, 60, 10),
		5: (12, 76, 72, 55, 10), 9: (0, 100, 64, 35, 0)},
	chords={"A": ["G", "Em7", "C", "D"], "B": ["Am7", "D7" if False else "D", "G", "Em7"], "C": ["C", "D", "Bm7", "Em7"]},
	bass_style="tropical", drums="beach", arp_pattern=[0, 2, 1, 2, 0, 2, 1, 3], arp_oct=4, arp_step=0.5, arp_vel=60,
	form=[("intro", dict(bars=4, chords="A", layers=["arp", "drums", "pad"], drum_int=0.6)),
		("A", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "arp"], dens="mid")),
		("B", dict(bars=8, chords="B", layers=["pad", "bass", "drums", "lead", "counter", "arp"], dens="busy", fresh=True)),
		("A2", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "counter", "arp"], dens="mid")),
		("C", dict(bars=8, chords="C", layers=["pad", "arp", "bass", "counter"], dens="sparse", bass="long")),
		("B2", dict(bars=8, chords="B", layers=["pad", "bass", "drums", "lead", "arp"], dens="busy", fresh=True, drum_int=1.1)),
		("A3", dict(bars=8, chords="A", layers=["pad", "bass", "drums", "lead", "counter", "arp"], dens="mid", fresh=True)),
		("outro", dict(bars=4, chords="A", layers=["arp", "bass", "pad", "drums"], drum_int=0.5))])

# ---- Nuages: soft piano, harp, choir, flute, floating (F lydian)
WORLDS["nuages_loop"] = dict(
	seed=57, bpm=72, key=5, scale=LYDIAN, lead_range=(65, 91), counter_range=(72, 93), rest=0.22, pad_vel=52, bass_vel=66,
	inst={1: (52, 58, 40, 95, 45), 2: (42, 66, 64, 30, 0), 3: (46, 72, 90, 80, 25), 4: (0, 82, 64, 70, 25),
		5: (73, 70, 80, 85, 30), 9: (0, 60, 64, 60, 0)},
	chords={"A": ["Fmaj7", "Gadd9", "Am7", "Bbmaj7"] if False else ["Fmaj7", "G", "Am7", "Bbmaj7"], "B": ["Dm7", "Bbmaj7", "Fmaj7", "C"], "C": ["Bbmaj7", "Am7", "Gm7", "C"]},
	bass_style="long", drums="cloud", arp_pattern=[0, 1, 2, 1, 3, 2, 4, 2], arp_oct=3, arp_step=0.5, arp_vel=50,
	form=[("intro", dict(bars=4, chords="A", layers=["pad", "arp"])),
		("A", dict(bars=8, chords="A", layers=["pad", "bass", "arp", "lead"], dens="sparse")),
		("B", dict(bars=8, chords="B", layers=["pad", "bass", "arp", "lead", "counter"], dens="mid", fresh=True)),
		("A2", dict(bars=8, chords="A", layers=["pad", "bass", "lead", "counter", "drums", "arp"], dens="sparse")),
		("C", dict(bars=8, chords="C", layers=["pad", "arp", "counter", "drums"], dens="sparse")),
		("B2", dict(bars=8, chords="B", layers=["pad", "bass", "arp", "lead", "drums"], dens="mid", fresh=True)),
		("A3", dict(bars=8, chords="A", layers=["pad", "bass", "arp", "lead", "counter", "drums"], dens="sparse", fresh=True)),
		("outro", dict(bars=4, chords="A", layers=["pad", "arp"]))])

# chord kinds used above but missing in parser
_EXTRA = {"add9": "add9"}


def render(name):
	w = WORLDS[name]
	m, beats = build_world(w)
	loop_s = beats * 60.0 / w["bpm"]
	with tempfile.TemporaryDirectory() as td:
		mid, wav = os.path.join(td, "a.mid"), os.path.join(td, "a.wav")
		m.save(mid)
		subprocess.run(["fluidsynth", "-ni", "-g", "0.7", "-R", "1", "-C", "1", "-r", str(SR), "-F", wav, SF2, mid],
			check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
		with wave.open(wav) as f:
			raw = np.frombuffer(f.readframes(f.getnframes()), dtype=np.int16).reshape(-1, f.getnchannels()).astype(np.float32) / 32768
	n = int(round(loop_s * SR))
	if len(raw) < n:
		raw = np.vstack([raw, np.zeros((n - len(raw), raw.shape[1]), np.float32)])
	body, tail = raw[:n].copy(), raw[n:]
	k = min(len(tail), n)
	body[:k] += tail[:k]  # reverb tail wraps onto the start: seamless loop
	peak = np.abs(body).max()
	body *= 0.89 / max(peak, 1e-6)
	out = os.path.join(OUT, name + ".ogg")
	with tempfile.TemporaryDirectory() as td:
		w2 = os.path.join(td, "b.wav")
		with wave.open(w2, "wb") as f:
			f.setnchannels(body.shape[1]); f.setsampwidth(2); f.setframerate(SR)
			f.writeframes((body * 32767).astype(np.int16).tobytes())
		subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", w2, "-af", "loudnorm=I=-20:TP=-2:LRA=9",
			"-c:a", "libvorbis", "-q:a", "4", out], check=True)
	print(f"{name}: {loop_s:.0f}s, {os.path.getsize(out)//1024} KB")


if __name__ == "__main__":
	for n in (sys.argv[1:] or list(WORLDS)):
		render(n)
