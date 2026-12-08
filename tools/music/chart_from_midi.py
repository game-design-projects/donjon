#!/usr/bin/env python3
"""DRUMS' charts (src/rules/minigames/beats.gd) from the music the fight really plays: Abdulla's fight themes, whose MIDI is in
tools/music/music-set/ beside the renders the game ships. A chart is written from the tune's own notes, level by level, and
every note is then checked against the onsets measured in the shipped .ogg: one without a measured onset within TOL_MS is
left out. The levels are the music's layers, not beat positions: level 1 what a listener would clap on (every kettle stroke
and the bass line's strongest attacks), 2 adds the theme's main rhythm (its long notes and the notes that start a phrase), 3
the whole theme, 4 the counter-line (high strings, the choir), 5 the moments two layers strike together, as two lanes. The
theme's notes take the lanes by pitch, so the chart has the tune's shape; the low voices take the two left lanes. Each level
keeps the one before and adds its layer's notes, the loudest first, where they leave a least gap (GAP_MS) to the rest.

  uv run --no-project --with mido==1.3.3 --with librosa==0.11.0 --with numpy python -I tools/music/chart_from_midi.py

It writes data/charts/<track>.json and prints, per track and level, the notes kept and dropped and the worst offset.
"""
from __future__ import annotations

import json
import os
import sys

import librosa
import mido
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "tools", "music", "music-set")
OUT = os.path.join(ROOT, "data", "charts")
TOL_MS = 20.0
GAP_MS = {1: 1300.0, 2: 420.0, 3: 340.0, 4: 300.0, 5: 300.0} # the least time from a note a level adds to any note already in (a chord is one)
# track in the game -> (MIDI and render in SRC, which channels play what)
TRACKS = {
    "set-fight": ("donjon_piano_battle", {"kettle": [5], "bass": [], "counter": [4]}),
    "set-boss": ("donjon_battle_boss", {"kettle": [5, 13], "bass": [11], "counter": [4, 7]}),
    "set-final": ("donjon_battle_final_boss", {"kettle": [5, 13], "bass": [11], "counter": [4, 7, 15]}),
}


def notes_of(path: str) -> tuple[list, float, int]:
    mid = mido.MidiFile(path)
    tempo = 500000
    t = 0.0
    tick = 0
    out = []
    held: dict = {}
    for msg in mido.merge_tracks(mid.tracks):
        t += mido.tick2second(msg.time, mid.ticks_per_beat, tempo)
        tick += msg.time
        if msg.type == "set_tempo":
            tempo = msg.tempo
        if msg.type == "note_on" and msg.velocity > 0:
            n = {"ms": t * 1000.0, "tick": tick, "ch": msg.channel, "m": msg.note, "vel": msg.velocity, "len": 0}
            out.append(n)
            held[(msg.channel, msg.note)] = n
        elif msg.type in ("note_off", "note_on"):
            n = held.pop((msg.channel, msg.note), None)
            if n is not None:
                n["len"] = tick - n["tick"]
    return out, 60e6 / tempo, mid.ticks_per_beat


def onsets_of(path: str) -> tuple[np.ndarray, float]:
    y, sr = librosa.load(path, sr=22050, mono=True)
    env = librosa.onset.onset_strength(y=y, sr=sr, hop_length=64)
    on = librosa.onset.onset_detect(onset_envelope=env, sr=sr, hop_length=64, units="time", backtrack=True)
    return on * 1000.0, len(y) / sr * 1000.0


def chart(track: str) -> dict:
    stem, roles = TRACKS[track]
    notes, bpm, tpb = notes_of(os.path.join(SRC, stem + ".mid"))
    onsets, loop_ms = onsets_of(os.path.join(SRC, stem + ".ogg"))
    # the layers of the music, from its channels: the theme is the piano's right hand (its top voice), the bass its left hand
    # or the double basses, the kettle the timpani (and the bells), the counter-line the high strings and the choir
    piano = [n for n in notes if n["ch"] == 0]
    by_tick: dict = {}
    for n in piano:
        if n["m"] >= 67 and (n["tick"] not in by_tick or n["m"] > by_tick[n["tick"]]["m"]):
            by_tick[n["tick"]] = n
    melody = sorted(by_tick.values(), key=lambda n: n["tick"])
    bass = [n for n in notes if n["ch"] in roles["bass"]] or [n for n in piano if n["m"] < 48]
    kettle = [n for n in notes if n["ch"] in roles["kettle"]]
    counter = [n for n in notes if n["ch"] in roles["counter"]]
    # level 1: what a listener would clap on: every kettle stroke and the bass line's strongest attacks
    bass_vel = sorted(n["vel"] for n in bass)
    strong_bass = [n for n in bass if n["vel"] >= bass_vel[int(len(bass_vel) * 0.6)]] if bass_vel else []
    # level 2: the theme's main rhythm: its long notes and the notes that start a phrase (after a rest of a beat or more)
    main = []
    for i, n in enumerate(melody):
        rest_before = n["tick"] - (melody[i - 1]["tick"] + melody[i - 1]["len"]) if i > 0 else tpb * 4
        if n["len"] >= tpb or rest_before >= tpb:
            main.append(n)
    layers = {1: kettle + strong_bass, 2: main, 3: melody, 4: counter, 5: []}
    tune_pitches = sorted(n["m"] for n in melody + counter)
    cuts = [tune_pitches[int(len(tune_pitches) * q)] for q in (0.25, 0.5, 0.75)]
    low_pitches = sorted(n["m"] for n in bass + kettle) or [40]
    low_cut = low_pitches[len(low_pitches) // 2]
    def lane(n):
        if n in kettle or n in bass:
            return 0 if n["m"] < low_cut else 1 # the low voices take the left lanes, low and less low
        return sum(1 for c in cuts if n["m"] >= c) # the tune's shape: higher notes further right
    out = {"track": track, "bpm": round(bpm, 3), "loop_ms": round(loop_ms, 1), "tol_ms": TOL_MS, "levels": {}, "checked": {}}
    heard = lambda n: (float(np.min(np.abs(onsets - n["ms"]))) if len(onsets) else 1e9) <= TOL_MS
    beat_ish = lambda n: min(n["tick"] % tpb, tpb - n["tick"] % tpb) <= tpb // 16
    chosen: list = [] # [ms, lane, note]
    dropped = 0
    for level in range(1, 6):
        # each level keeps the last one's notes and adds its own layer's, the loudest first, where they leave room
        for n in sorted(layers[level], key=lambda n: -n["vel"]):
            if not heard(n):
                dropped += 1
                continue
            near = min((abs(c[0] - n["ms"]) for c in chosen), default=1e9)
            if near >= GAP_MS[level]:
                chosen.append([n["ms"], lane(n), n])
        if level == 5: # two layers at one moment: the low voice's note under a note of the tune, in its own lane
            for c in list(chosen):
                for b2 in bass + kettle:
                    if abs(b2["ms"] - c[0]) < 12.0 and lane(b2) != c[1] and heard(b2) and not any(abs(x[0] - c[0]) < 1.0 and x[1] == lane(b2) for x in chosen):
                        chosen.append([c[0], lane(b2), b2])
                        break
        chosen.sort(key=lambda c: (c[0], c[1]))
        moments = {}
        for c in chosen:
            moments.setdefault(round(c[0], 1), c[2])
        on = sum(1 for n in moments.values() if beat_ish(n))
        worst = max((float(np.min(np.abs(onsets - c[2]["ms"]))) for c in chosen), default=0.0)
        out["levels"][str(level)] = [[round(c[0], 1), int(c[1])] for c in chosen]
        out["checked"][str(level)] = {"kept": len(chosen), "dropped_unheard": dropped, "worst_ms": round(worst, 1),
            "on_beat": on, "off_beat": len(moments) - on, "chords": len(chosen) - len(moments)}
    return out


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    print("mido %s, librosa %s, numpy %s" % (mido.version_info, librosa.__version__, np.__version__))
    for track in TRACKS:
        c = chart(track)
        with open(os.path.join(OUT, track + ".json"), "w") as f:
            json.dump(c, f, separators=(",", ":"))
        print("%s: %.1f BPM, loop %.0f ms" % (track, c["bpm"], c["loop_ms"]))
        for k, v in c["checked"].items():
            print("  L%s: %d notes (%d on a beat, %d off it, %d chord notes), %d unheard dropped, worst %.1f ms" % (k, v["kept"], v["on_beat"], v["off_beat"], v["chords"], v["dropped_unheard"], v["worst_ms"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
