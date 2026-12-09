## What the attack scripts in rules/minigames/ share (the ones written for the four attacks a kind has, docs/ATTACKS.md): how fast
## this dodge runs, hazards that land at an exact moment, a queue of hazards to add later, and the shapes in the box. Nothing
## here rolls a die or keeps state of its own: an attack keeps its state in `run.mem`.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")

const STEP_MS := 200.0 # how fast a person taps an arrow: what a warning must leave time for, a step at a time
const REACT_MS := 340.0 # the least warning anything gets on a square someone might stand on
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## How fast this dodge runs: its intensity (how hard the foe presses, and a champion's or an elite's more) times its pace (the
## floor's, slower for a friend or a struggling player). Times in an attack are divided by it.
static func speed(run) -> float:
	return maxf(0.2, float(run.intensity) * float(run.pace))


## A time in ms at this dodge's speed, never under `least`.
static func ms(run, base: float, least := 0.0) -> float:
	return maxf(least, base / speed(run))


## A warning in ms at this dodge's speed, never under the time to take `steps` steps and react (REACT_MS at the least).
static func warn(run, base: float, steps := 1) -> float:
	return maxf(maxf(REACT_MS, steps * STEP_MS + 120.0), base / speed(run))


## Adds a hazard that starts warning now (`t`) and lands at exactly `hit` (clock ms), hurting for `hit_ms`. add_hazard stretches
## a warning for the pace and the bandit's charm; this undoes that, so a chain of hazards keeps its rhythm (bounce.gd does the
## same). `extra` is the picture's (dodge_run.gd).
static func land(run, t: float, hit: float, cells: Array, hit_ms: float, kind: String, extra := {}) -> void:
	var w := maxf(0.0, hit - t)
	if kind != "stomp":
		w *= run.pace
		if run.bandit_charm:
			w /= run.WARN_BANDIT_SCALE
	run.add_hazard(t, cells, w, hit_ms, kind, extra)


## Puts a hazard in `run.mem.queue` to be added (with `land`) when the clock reaches `at`; `flush` adds those that are due.
## Something that must warn from a moment still to come (a stone falling once the one before it has) is queued.
static func later(run, at: float, hit: float, cells: Array, hit_ms: float, kind: String, extra := {}) -> void:
	if not run.mem.has("queue"):
		run.mem.queue = []
	run.mem.queue.append({"at": at, "hit": hit, "cells": cells, "hit_ms": hit_ms, "kind": kind, "extra": extra})


static func flush(run, t: float) -> void:
	if not run.mem.has("queue"):
		return
	var left := []
	for q in run.mem.queue:
		if t >= q.at:
			land(run, t, q.hit, q.cells, q.hit_ms, q.kind, q.extra)
		else:
			left.append(q)
	run.mem.queue = left


## The cells of a list of Vector2i that lie in the box, as indices.
static func cells_of(points: Array) -> Array:
	var out := []
	for p in points:
		if Dodge.in_box(p.x, p.y):
			out.append(Dodge.index(p.x, p.y))
	return out


## A square of side 2r+1 round `c`, in the box.
static func square(c: Vector2i, r: int) -> Array:
	var pts := []
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			pts.append(c + Vector2i(dx, dy))
	return cells_of(pts)


## `c` and its four neighbours, in the box.
static func plus(c: Vector2i) -> Array:
	return cells_of([c, c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)])


## The cells from `from` along `dir` to the edge of the box, `from` first.
static func ray(from: Vector2i, dir: Vector2i) -> Array:
	var out := []
	var c := from
	while Dodge.in_box(c.x, c.y):
		out.append(c)
		c += dir
	return out


static func cell(k: int) -> Vector2i:
	return Vector2i(k % Dodge.COLS, k / Dodge.COLS)


## One step from `from` toward `to`, along the axis with the farther to go (the columns when it is even).
static func toward(from: Vector2i, to: Vector2i) -> Vector2i:
	var d := to - from
	if d == Vector2i.ZERO:
		return from
	if absi(d.x) >= absi(d.y):
		return from + Vector2i(signi(d.x), 0)
	return from + Vector2i(0, signi(d.y))


## Chebyshev distance: how many king's steps.
static func reach(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Whether any hazard that hurts (not a catch, not a demonstration aside) covers square `k` at some moment in [from, to).
static func busy(run, k: int, from: float, to: float) -> bool:
	for h in run.hazards:
		if h.kind in run.CATCHES:
			continue
		if h.cells.has(k) and h.hit < to and h.end > from:
			return true
	return false


## A narrow moment: lights the squares beside `from` that `taken` does not take, from their own warning until `gap` ms before `hit`
## (when `taken` lands), so the one way off is shut until almost too late. Nothing is lit if there is not room for the warning and
## a moment of it. Returns whether it did.
static func shut(run, t: float, hit: float, from: Vector2i, taken: Array, gap: float, kind: String) -> bool:
	var exits := []
	for d in DIRS:
		var n: Vector2i = from + d
		if Dodge.in_box(n.x, n.y) and not taken.has(Dodge.index(n.x, n.y)) and not run.blocked.has(Dodge.index(n.x, n.y)):
			exits.append(Dodge.index(n.x, n.y))
	var lit_from := t + warn(run, 0.0, 1)
	var lit_to := hit - gap
	if exits.is_empty() or lit_to - lit_from < 120.0:
		return false
	land(run, t, lit_from, exits, lit_to - lit_from, kind)
	return true


## A squeeze's gap at this dodge's speed: `base` ms at B1F's neutral pace, and the faster the dodge (the hate route's heat, a deeper
## floor) the narrower the moment to step, the slower (a friend's run) the wider, so the same squeeze is hit more as the heat
## rises. A hand that sees it sooner is not helped by a wider gap: it is hit when it decides in the last `120 - gap` ms.
static func squeeze_gap(run, base: float) -> float:
	return clampf(base * pow(0.72 / speed(run), 2.5), 15.0, 160.0)


## When a squeeze begun at `t` with this `gap` lands: its held squares are warned REACT_MS and lit for `hold_ms`, then it comes.
static func squeeze_at(t: float, gap: float, hold_ms := 160.0) -> float:
	return t + REACT_MS + 20.0 + hold_ms + gap


## A squeeze on whoever stands on one of `cells`: it lands at `hit` as `land` does, but the squares one step from your square that
## it leaves clear are lit by something of their own (`hold_ms` long) until `gap` ms before it lands, so the one moment to step is
## the last `gap` ms (of the ~100 ms it is drawn for at B1F's pace): a hand that sees it late or presses a beat late is hit, a
## sharp one steps in time most of the time. The clear squares are still a step away when it is drawn, so it stays fair
## (tools/kinds_test.gd). It does nothing special if you aren't on its squares or have no clear square to step to.
static func squeeze(run, t: float, hit: float, cells: Array, hit_ms: float, kind: String, gap: float, hold_ms := 160.0, extra := {}) -> void:
	if cells.has(Dodge.index(run.soul.x, run.soul.y)):
		# left out when whatever else lands round the same time leaves no square within two steps (it would be drawn too late)
		var crowd := cells + _landing(run, hit - STEP_MS, hit + hit_ms + STEP_MS)
		if _steps_to_clear(run, crowd) > 2:
			print_verbose("squeeze: left out at %d, no clear square within two steps" % int(hit))
			return
	land(run, t, hit, cells, hit_ms, kind, extra)
	hold(run, t, cells, hit - gap, kind, hold_ms)


## The squares anything already on its way (a hazard, or one queued by `later`) lights at some moment in [from, to).
static func _landing(run, from: float, to: float) -> Array:
	var out := []
	for h in run.hazards:
		if not h.kind in run.CATCHES and h.hit < to and h.end > from:
			out.append_array(h.cells.keys())
	for q in run.mem.get("queue", []):
		if q.hit < to and q.hit + q.hit_ms > from:
			out.append_array(q.cells)
	return out


## How many steps from the soul to the nearest square that is not in `cells`, or 99.
static func _steps_to_clear(run, cells: Array) -> int:
	var seen := {run.soul: 0}
	var queue := [run.soul]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in DIRS:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or seen.has(n) or run.blocked.has(Dodge.index(n.x, n.y)):
				continue
			seen[n] = seen[c] + 1
			if not cells.has(Dodge.index(n.x, n.y)):
				return seen[n]
			queue.append(n)
	return 99


## Lights the squares nearest to where you stand that `cells` leave clear (one step away, or two), for `hold_ms` up to `until`,
## when you are standing on `cells`: what a squeeze holds back. It needs REACT_MS to be shown first, or it is left out.
static func hold(run, t: float, cells: Array, until: float, kind: String, hold_ms := 160.0) -> void:
	if not cells.has(Dodge.index(run.soul.x, run.soul.y)):
		return
	var exits := _nearest_clear(run, cells)
	if exits.is_empty() or until - hold_ms - t < REACT_MS:
		return # nowhere near, or no room for it to be shown and gone before the hit
	print_verbose("squeeze: %d square(s) held until %d" % [exits.size(), int(until)])
	land(run, t, until - hold_ms, exits, hold_ms, kind, {})


## The squares not in `cells` the fewest steps from the soul, when that is one step or two (none when it is further: it is
## drawn long enough ahead that a squeeze would only make it unfair).
static func _nearest_clear(run, cells: Array) -> Array:
	var seen := {run.soul: 0}
	var queue := [run.soul]
	var found := []
	var found_at := 0
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if found_at > 0 and seen[c] >= found_at:
			continue
		for d in DIRS:
			var n: Vector2i = c + d
			var k := Dodge.index(n.x, n.y) if Dodge.in_box(n.x, n.y) else -1
			if k < 0 or seen.has(n) or run.blocked.has(k):
				continue
			seen[n] = seen[c] + 1
			if not cells.has(k):
				found_at = seen[n]
				found.append(k)
			else:
				queue.append(n)
	return found if found_at <= 2 else []
