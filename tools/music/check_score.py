#!/usr/bin/env python3
"""Does an exported score (export_score.py) line up with the rendered tune? The .ogg is decoded, its onsets measured (spectral
flux, 5 ms hops), and the score's onsets slid against them: the best lag must be within --tol ms of zero, and at that lag
most of the score's loud onsets must find a measured onset within --tol ms. The rhythm game's charts trust the score only for
the tunes this passes.

  uv run --no-project --with numpy python -I tools/music/check_score.py --score /tmp/score/fight-rock.json --ogg assets/audio/music/fight-rock.ogg
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys

import numpy as np

SR = 22050
HOP = 110 # 5 ms


def onsets(path: str) -> tuple[np.ndarray, float]:
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype=np.float32)
    n = 1024
    frames = 1 + (len(x) - n) // HOP
    win = np.hanning(n)
    mags = np.empty((frames, n // 2 + 1), dtype=np.float32)
    for i in range(frames):
        mags[i] = np.abs(np.fft.rfft(x[i * HOP:i * HOP + n] * win))
    flux = np.maximum(0.0, np.diff(np.log1p(mags), axis=0)).sum(axis=1)
    flux = np.concatenate([[0.0], flux])
    flux = (flux - flux.mean()) / (flux.std() + 1e-9)
    return flux, len(x) / SR


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--score", required=True)
    ap.add_argument("--ogg", required=True)
    ap.add_argument("--tol", type=float, default=20.0)
    a = ap.parse_args()
    score = json.load(open(a.score))
    flux, length = onsets(a.ogg)
    hop_s = HOP / SR
    # the frame a sound at time t starts in: the window centred a half-window later
    centre = 512 / SR
    loud = [e for e in score["events"] if e["vel"] >= 0.4]
    train = np.zeros_like(flux)
    for e in loud:
        k = int(round((e["t"] + centre) / hop_s))
        if 0 <= k < len(train):
            train[k] += e["vel"]
    best_lag, best = 0, -1e9
    for lag in range(-40, 41): # ±200 ms
        v = float(np.dot(np.roll(train, lag), flux))
        if v > best:
            best, best_lag = v, lag
    lag_ms = best_lag * hop_s * 1000.0
    peaks = np.where((flux[1:-1] > flux[:-2]) & (flux[1:-1] >= flux[2:]) & (flux[1:-1] > 1.0))[0] + 1
    peak_t = peaks * hop_s - centre
    found = 0
    for e in loud:
        if len(peak_t) and np.min(np.abs(peak_t - e["t"] - lag_ms / 1000.0)) * 1000.0 <= a.tol:
            found += 1
    share = found / max(1, len(loud))
    ok = abs(lag_ms) <= a.tol and share >= 0.6 and abs(length - score["seconds"]) < 0.05
    print("%s: lag %+.1f ms, %d of %d loud onsets found within %.0f ms (%.0f%%), ogg %.2f s, score %.2f s: %s" % (score["tune"], lag_ms, found, len(loud), a.tol, share * 100, length, score["seconds"], "ok" if ok else "FAIL"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
