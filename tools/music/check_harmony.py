#!/usr/bin/env python3
"""Fails (exit 1) if a melody note sits a semitone from a sounding chord tone. Needs numpy."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import synth as S

bad = 0
for name, s in S.SONGS.items():
	for sec, nb, lay in S.FORM:
		if "m" not in lay:
			continue
		prog = s["prog_b"] if sec.startswith("B") or sec == "bridge" else s["prog_a"]
		for bar in range(0, nb, 2):
			k = (bar // 2) % 4 if "v" in lay else (0 if bar % 4 == 0 else 1)
			for (b, l, d) in S.vary(s["motif"], k, None):
				ch = prog[(bar + int(b // 4)) % 4]
				m = S.degree_note(s, d, 72)
				if s.get("snap", True):
					m = S.snap_note(m, ch, s["pad_oct"])
				pcs = {c % 12 for c in S.chord(ch, s["pad_oct"])}
				if m % 12 not in pcs and any((m - p) % 12 in (1, 11) for p in pcs):
					bad += 1
					print("clash %s %s bar %d beat %.1f %s" % (name, sec, bar, b, ch))
print("harmony clashes:", bad)
sys.exit(1 if bad else 0)
