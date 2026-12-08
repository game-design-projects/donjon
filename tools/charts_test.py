#!/usr/bin/env python3
"""DRUMS' charts are the music's (data/charts/, tools/music/chart_from_midi.py): every chart note lies within 20 ms of a note of
the tune's MIDI and of an onset measured in the .ogg the game ships for it; each level holds the one below it; lanes are 0 to 3;
and every level of every chart has notes enough for a game. Needs mido, librosa and numpy:

    uv run --no-project --with mido==1.3.3 --with librosa==0.11.0 --with numpy python -I tools/charts_test.py
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "music"))
import chart_from_midi as C  # noqa: E402
import numpy as np  # noqa: E402

failed = 0


def check(ok, what):
    global failed
    print("charts_test: %s %s" % ("ok  " if ok else "FAIL", what))
    failed += 0 if ok else 1


for track, (stem, _roles) in C.TRACKS.items():
    path = os.path.join(C.OUT, track + ".json")
    check(os.path.exists(path), "%s has a chart" % track)
    if not os.path.exists(path):
        continue
    chart = json.load(open(path))
    notes, _bpm, _tpb = C.notes_of(os.path.join(C.SRC, stem + ".mid"))
    midi = np.array([n["ms"] for n in notes])
    onsets, loop_ms = C.onsets_of(os.path.join(C.SRC, stem + ".ogg"))
    shipped = os.path.join(os.path.dirname(HERE), "assets", "audio", track + ".ogg")
    same = open(shipped, "rb").read() == open(os.path.join(C.SRC, stem + ".ogg"), "rb").read()
    check(same, "%s: the render the chart is checked against is the file the game ships" % track)
    below = set()
    for level in range(1, 6):
        level_notes = chart["levels"][str(level)]
        times = np.array([n[0] for n in level_notes])
        to_midi = max(float(np.min(np.abs(midi - t))) for t in times)
        to_audio = max(float(np.min(np.abs(onsets - t))) for t in times)
        check(to_midi <= C.TOL_MS and to_audio <= C.TOL_MS, "%s L%d: all %d notes within %.0f ms of the MIDI (worst %.1f) and of the audio (worst %.1f)" % (track, level, len(times), C.TOL_MS, to_midi, to_audio))
        check(all(0 <= n[1] <= 3 for n in level_notes), "%s L%d: lanes 0 to 3" % (track, level))
        mine = {(n[0], n[1]) for n in level_notes}
        check(below <= mine, "%s L%d holds every note of L%d" % (track, level, level - 1))
        below = mine
        check(len(times) * 7000.0 / loop_ms >= 2.5, "%s L%d: %.1f notes in a 7 s game on average" % (track, level, len(times) * 7000.0 / loop_ms))
print("charts_test: %s" % ("all checks passed" if failed == 0 else "%d CHECK(S) FAILED" % failed))
sys.exit(1 if failed else 0)
