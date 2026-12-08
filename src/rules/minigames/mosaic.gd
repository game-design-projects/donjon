## Mosaic (the pebbles' trump, docs/MONSTER_GAMES.md): a pattern of pebbles of a few shapes laid in a grid, repeating by a rule
## (stripes, diagonals), with a few of its places left empty. The empty places are filled one at a time, in reading order, the
## one to fill marked. A tray of the shapes stands above your row and you walk along under it (left and right); up sends the
## shape over you up into the marked place. The right shape: something done right, and the next place is marked; every place
## filled: the mosaic shines and another is laid. The wrong one pops back out (a hit). A mosaic not finished in time crumbles (a
## hit); the third hit ends it. A higher level has a bigger grid, more shapes, rules that are harder to see and less time.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")
const Shapes = preload("res://src/view/mini_shapes.gd")

const LASTS_MS := 9000.0
const TRAY_ROW := 5
const KINDS := [3, 3, 3, 4, 4] # shapes in the pattern, by level
const SIZE := [Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 4)] # columns and rows, by level
const HOLES := [2, 2, 3, 3, 3]
## The rules (a, b) of the pattern: the shape at column c, row r is (a * c + b * r + o) mod KINDS, by level.
const RULES := [
	[Vector2i(1, 0), Vector2i(0, 1)],
	[Vector2i(1, 1), Vector2i(1, 2)],
	[Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 0), Vector2i(0, 1)],
	[Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 1), Vector2i(1, 3)],
	[Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 1), Vector2i(1, 3), Vector2i(3, 1)],
]
const LIMIT_MS := [6800.0, 6800.0, 7600.0, 7600.0, 7600.0] # a mosaic's time, by level, divided by tempo()
const LIMIT_LEAST_MS := 3800.0
const REST_MS := 650.0
const LOST_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 6)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "cells": [], "holes": [], "cur": 0, "k": 3, "w": 3, "h": 3, "shapes": [], "phase": "rest", "rest_until": run.t0 + 250.0,
		"from": run.t0, "by": run.t0, "done_at": -1e9, "bad_at": -1e9, "crumbled_at": -1e9, "shot": {}, "lost": 0, "placed_at": -1e9}


static func limit_ms(run) -> float:
	return maxf(LIMIT_LEAST_MS, LIMIT_MS[run.level - 1] / run.tempo())


## Where the tray's shape `i` stands (a column), of `k` of them: three at 1, 3, 5, four at 0, 2, 4, 6.
static func tray_col(i: int, k: int) -> int:
	return 1 + 2 * i if k == 3 else 2 * i


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var k: int = KINDS[run.level - 1]
	var size: Vector2i = SIZE[run.level - 1]
	var rule: Vector2i = mem.rng.pick(RULES[run.level - 1])
	var offset: int = mem.rng.int_range(0, k - 1)
	var cells := []
	for r in size.y:
		for c in size.x:
			cells.append((rule.x * c + rule.y * r + offset) % k)
	# one empty place in each of some rows (so each has a row to read it from), in reading order
	var rows := []
	for r in size.y:
		rows.append(r)
	mem.rng.shuffle(rows)
	var holes := []
	for i in HOLES[run.level - 1]:
		holes.append(rows[i] * size.x + mem.rng.int_range(0, size.x - 1))
	holes.sort()
	var kinds := []
	for s in Shapes.COUNT:
		kinds.append(s)
	mem.rng.shuffle(kinds)
	mem.k = k
	mem.w = size.x
	mem.h = size.y
	mem.cells = cells
	mem.holes = holes
	mem.cur = 0
	mem.shapes = kinds.slice(0, k)
	mem.phase = "play"
	mem.from = t
	mem.by = t + limit_ms(run)


## The shape that goes in the marked place.
static func answer(mem: Dictionary) -> int:
	return int(mem.cells[mem.holes[mem.cur]])


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
		if mem.lost >= LOST_MOST:
			run.finish(t)
	match mem.phase:
		"rest":
			if t >= mem.rest_until:
				if t + limit_ms(run) * 0.5 > run.end_t:
					mem.phase = "done"
					return
				_lay(run, t)
		"play":
			if t >= mem.by:
				mem.crumbled_at = t
				mem.lost += 1
				mem.phase = "rest"
				mem.rest_until = t + REST_MS
				run.hurt(t, events)
				if mem.lost >= LOST_MOST:
					run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("phase"):
		return true
	if d.y < 0:
		if mem.phase != "play":
			return true
		var pick := -1
		for i in int(mem.k):
			if tray_col(i, mem.k) == run.soul.x:
				pick = i
		if pick < 0:
			run.tell({"type": "sound", "name": "bump"})
			return true
		mem.shot = {"type": pick, "at": t, "hole": mem.holes[mem.cur], "good": pick == answer(mem)}
		if pick == answer(mem):
			mem.placed_at = t
			mem.cur += 1
			run.win(null, 3, "good")
			if mem.cur >= mem.holes.size():
				mem.done_at = t
				mem.phase = "rest"
				mem.rest_until = t + REST_MS
		else:
			mem.bad_at = t
			mem.lost += 1
			mem.owed = true
		return true
	if d.x != 0:
		run.move(d.x, 0, t)
	return true
