## Mirrors (the gazer's second): three mirrors stand in the box, each a slash one way or the other. A beam is shot in from the
## edge and turns at every mirror it meets; its whole path shows as a thin line before it fires, and the mirrors turn between
## shots, so the path is read afresh each time. Fierce, two beams at once.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const MIRRORS := 3
const GAP_MS := 250.0 # after a shot, before the mirrors turn
const WARN_MS := 640.0
const HIT_MS := 260.0
const AIMED := 0.85 # how often a beam passes over the square you stand on
const LONGEST := 26 # squares a beam may take
const FIERCE := 1.3
const MOST_LIT := 28
const TRAP := 0.45 # how often a beam over you shuts the squares beside you first
const SHUT_GAP_MS := 60.0


static func begin(run, rng: Rng) -> void:
	var at := []
	while at.size() < MIRRORS:
		var c := Vector2i(rng.int_range(1, Dodge.COLS - 2), rng.int_range(1, Dodge.ROWS - 2))
		if not at.any(func(o): return Kit.reach(o, c) < 2):
			at.append(c)
	run.mem = {"at": at, "slash": [rng.chance(0.5), rng.chance(0.5), rng.chance(0.5)], "next": run.t0 + 200.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var mem: Dictionary = run.mem
	var warn := Kit.warn(run, WARN_MS, 1)
	for i in MIRRORS: # they turn between shots
		if rng.chance(0.5):
			mem.slash[i] = not mem.slash[i]
	var shots := []
	var lit := {}
	for s in (2 if Kit.speed(run) >= FIERCE else 1):
		var path := _shoot(run, rng, s == 0)
		if path.is_empty():
			continue
		var after := lit.duplicate()
		for c in path:
			after[c] = true
		if after.size() > MOST_LIT:
			continue
		lit = after
		shots.append(path)
	var hold := warn + Kit.ms(run, HIT_MS, 200.0) + 150.0
	for i in MIRRORS:
		var c: Vector2i = mem.at[i]
		run.add_hazard(t, [], 0.0, hold, "mirror", {"at": Dodge.index(c.x, c.y), "mark": "mirror", "mark_warn": true, "dir": Vector2i(1, -1) if mem.slash[i] else Vector2i(1, 1)})
	for path in shots:
		if path.has(Dodge.index(run.soul.x, run.soul.y)) and rng.chance(TRAP):
			Kit.shut(run, t, t + warn, run.soul, path, SHUT_GAP_MS, "beam") # the beam is on you: the squares beside you wait till a moment before
		for seg in _segments(path):
			Kit.land(run, t, t + warn, seg.cells, Kit.ms(run, HIT_MS, 200.0), "beam", {"line": true, "dir": seg.dir})
	mem.next = t + hold + Kit.ms(run, GAP_MS, 250.0)


## The squares a beam shot in from the edge takes, with the mirrors as they stand now; [] when none was found.
static func _shoot(run, rng: Rng, aimed: bool) -> Array:
	var starts := []
	for i in Dodge.COLS:
		starts.append([Vector2i(i, 0), Vector2i(0, 1)])
		starts.append([Vector2i(i, Dodge.ROWS - 1), Vector2i(0, -1)])
	for i in Dodge.ROWS:
		starts.append([Vector2i(0, i), Vector2i(1, 0)])
		starts.append([Vector2i(Dodge.COLS - 1, i), Vector2i(-1, 0)])
	rng.shuffle(starts)
	var here := Dodge.index(run.soul.x, run.soul.y)
	var want := aimed and rng.chance(AIMED)
	var other := []
	for s in starts:
		var path := _trace(run, s[0], s[1])
		if path.size() < 5:
			continue
		if want and not path.has(here):
			other.append(path)
			continue
		return path
	return other[0] if not other.is_empty() else []


## The path of a beam from `from` going `dir`: the squares in order, turning at each mirror.
static func _trace(run, from: Vector2i, dir: Vector2i) -> Array:
	var path := []
	var c := from
	var d := dir
	while Dodge.in_box(c.x, c.y) and path.size() < LONGEST:
		path.append(Dodge.index(c.x, c.y))
		var m: int = run.mem.at.find(c)
		if m >= 0:
			d = Vector2i(-d.y, -d.x) if run.mem.slash[m] else Vector2i(d.y, d.x)
		c += d
	return path


## A path cut into its straight runs, each {cells, dir}, so a thin line can be drawn along it.
static func _segments(path: Array) -> Array:
	var out := []
	var cur := {"cells": [path[0]], "dir": Vector2i(1, 0)}
	for i in range(1, path.size()):
		var step := Kit.cell(path[i]) - Kit.cell(path[i - 1])
		if cur.cells.size() == 1:
			cur.dir = step
		if step != cur.dir:
			out.append(cur)
			cur = {"cells": [], "dir": step}
		cur.cells.append(path[i])
	out.append(cur)
	return out
