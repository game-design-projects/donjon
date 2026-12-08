#!/usr/bin/env python3
"""The notes of a tune, without playing it: every onset build-themes.py writes for a tune (its melody, bass, ostinato,
chords and drums), with its time, pitch, loudness and part, as the rendered .ogg has them. What the rhythm game's charts are
written from (data/charts/, docs/MONSTER_GAMES.md), so a chart's notes are the music's notes, not a guessed beat.

  uv run --no-project --with numpy --with scipy python -I tools/music/export_score.py --only fight-rock,fight-slime --out /tmp/score

It writes <out>/<tune>.json: {"tune", "seconds", "bpm", "meter", "unit", "events": [{"t", "stem", "m", "vel", "dur"}]}.
The sampler's small random lateness (`jitter`, up to 6 ms) is drawn as the render draws it. Pitches are as written, not moved
into each instrument's range (that needs the orchestra's samples): a line can sit an octave off, its times never.
"""
from __future__ import annotations

import argparse
import importlib.util
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
spec = importlib.util.spec_from_file_location("build_themes", os.path.join(HERE, "build-themes.py"))
bt = importlib.util.module_from_spec(spec)
sys.modules["build_themes"] = bt
spec.loader.exec_module(bt)
S = bt.S

events: list = []


def _note(self, stem, inst, m, t, dur, vel=1.0, pan=0.0, jitter=0.006):
    m = S.midi(m) if isinstance(m, str) else m
    if jitter:
        t += S.rng.uniform(-jitter, jitter)
        vel *= S.rng.uniform(0.95, 1.03)
    events.append({"t": round(float(t), 4), "stem": stem, "inst": inst, "m": int(m), "vel": round(float(vel), 3), "dur": round(float(dur), 4)})


def _add(self, stem, sig, t, pan=0.0):
    vel = float(sig[0]) if len(sig) == 1 else 0.5
    events.append({"t": round(float(t), 4), "stem": stem, "inst": "drum", "m": 0, "vel": round(vel, 3), "dur": 0.0})


S.Score.note = _note
S.Score.add = _add
bt.timp = lambda m, vel: np.array([vel])
bt.O.fit_octave = lambda inst, notes: 0 # an instrument's range needs its samples (not fetched here); only the octave moves, never a time
bt.drum = lambda c, vel: np.array([vel])


def export(t) -> dict:
    events.clear()
    fam = t.family
    unit = 60.0 / (fam.bpm * t.tempo)
    bar_s = fam.meter * unit
    bars = max(16, int(np.ceil(t.min_seconds / bar_s / 8)) * 8)
    p = bt.plan(t, bars)
    seconds = len(p.chords) * bar_s
    sc = S.Score(seconds)
    tonic = fam.tonic + t.shift - (12 if t.deep and fam.tonic + t.shift > 64 else 0)
    c = bt.Ctx(t, sc, unit, bar_s, tonic, np.random.default_rng(t.seed + 1))
    bt.accompany(c, p)
    bt.melody(c, p)
    out = sorted(events, key=lambda e: e["t"])
    for e in out:
        e["t"] = round(e["t"] % seconds, 4) # the loop is circular, as the render's
    out.sort(key=lambda e: e["t"])
    return {"tune": t.name, "seconds": round(seconds, 4), "bpm": round(fam.bpm * t.tempo, 3), "meter": fam.meter, "unit": round(unit, 5),
            "strong": list(fam.strong), "sections": [[label, b0 * bar_s, (b0 + n) * bar_s] for label, b0, n in p.sections], "events": out}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    want = [n for n in a.only.split(",") if n]
    for name, t in bt.tunes().items():
        if want and name not in want:
            continue
        d = export(t)
        with open(os.path.join(a.out, name + ".json"), "w") as f:
            json.dump(d, f)
        print("%s: %d events, %.2f s, %.1f/min, %d/%s" % (name, len(d["events"]), d["seconds"], d["bpm"], d["meter"], "x"))


if __name__ == "__main__":
    main()
