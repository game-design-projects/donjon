## Pack (the crusher's game, docs/MONSTER_GAMES.md): a wall of rock fills the two bottom rows of the box but for a gap shaped like a
## block; the block (four squares joined) hangs above and falls a square at a time. Slide it (left, right) and turn it (up turns
## it a quarter) so that it drops into the gap and fills it exactly. It fills it: something done right, and the next block hangs.
## It lands on the wall or half in the gap: a hit (the press crushes it). The third miss ends it. A higher level has blocks of more
## shapes, turned further and set further from the gap, and falling quicker.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8600.0
const SHAPES := [
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)], # L
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)], # T
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)], # J
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], # O
]
const KINDS := [2, 2, 3, 4, 4] # how many of the shapes come, by level (the first ones)
const MOST_ACTIONS := [3, 4, 4, 5, 5] # the most presses the right way takes, by level
const STEP_MS := [330.0, 300.0, 270.0, 245.0, 225.0] # a square's fall, by level, divided by tempo()
const STEP_LEAST_MS := 150.0
const SPAWN_ROW := 1
const WALL_ROW := 5 # the wall's first row; the gap is in it
const REVEAL_MS := 450.0
const FIRST_MS := 250.0
const MISSES := 3
static var _memo := {}


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + FIRST_MS, "cells": [], "x": 0, "y": 0, "gap": [], "gx": 0, "target": [],
		"fall_at": 0.0, "locked_at": -1e9, "good": false, "misses": 0, "round": 0, "lid": 0}


static func step_ms(run) -> float:
	return maxf(STEP_LEAST_MS, STEP_MS[run.level - 1] / run.tempo())


## A quarter turn clockwise, with the top left of its box at (0, 0).
static func turned(cells: Array) -> Array:
	var out := []
	var lo := Vector2i(1 << 20, 1 << 20)
	for c in cells:
		var n := Vector2i(-c.y, c.x)
		out.append(n)
		lo = Vector2i(mini(lo.x, n.x), mini(lo.y, n.y))
	return out.map(func(c): return c - lo)


## Whether a block can fall into a gap of this shape: no cell of it has a hollow above it that the block would have to pass through.
static func droppable(cells: Array) -> bool:
	for x in width(cells):
		var top := 99
		for c in cells:
			if c.x == x:
				top = mini(top, c.y)
		if top == 99 or top > 0:
			return false
	return true


static func width(cells: Array) -> int:
	var w := 0
	for c in cells:
		w = maxi(w, c.x + 1)
	return w


static func height(cells: Array) -> int:
	var h := 0
	for c in cells:
		h = maxi(h, c.y + 1)
	return h


static func same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for c in a:
		if not b.has(c):
			return false
	return true


## Whether `cells` with its box's top left at (x, y) is clear of the wall (the wall is rows WALL_ROW and below but for the gap) and in the box.
static func clear(mem: Dictionary, cells: Array, x: int, y: int) -> bool:
	for c in cells:
		var p: Vector2i = c + Vector2i(x, y)
		if p.x < 0 or p.x >= Dodge.COLS or p.y < 0 or p.y >= Dodge.ROWS:
			return false
		if p.y >= WALL_ROW and not mem.gap.has(p):
			return false
	return true


## The turn's result: the quarter-turned block and where its box's left edge goes (pushed back in if it would stick out).
static func turn_to(cells: Array, x: int) -> Array:
	var t := turned(cells)
	return [t, mini(x, Dodge.COLS - width(t))]


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	for tries in 60:
		var base: Array = SHAPES[rng.int_range(0, KINDS[run.level - 1] - 1)]
		var flat := []
		var o: Array = base
		for k in 4:
			if height(o) == 2 and droppable(o) and not flat.any(func(f): return same(f, o)):
				flat.append(o)
			o = turned(o)
		if flat.is_empty():
			continue
		var target: Array = flat[rng.int_range(0, flat.size() - 1)]
		var gx: int = rng.int_range(0, Dodge.COLS - width(target))
		var cells := target
		var turns: int = rng.int_range(1, 3)
		for k in turns:
			cells = turned(cells)
		var sx: int = rng.int_range(0, Dodge.COLS - width(cells))
		var gap := {}
		for c in target:
			gap[c + Vector2i(gx, WALL_ROW)] = true
		mem.gap = gap
		mem.cells = cells
		mem.x = sx
		mem.target = target
		mem.gx = gx
		var way: Array = plan(mem)
		if way.is_empty() or way.size() > MOST_ACTIONS[run.level - 1]:
			continue
		break
	mem.y = SPAWN_ROW
	mem.fall_at = t + step_ms(run)
	mem.round = int(mem.round) + 1
	mem.lid = hash([mem.target, mem.gx, mem.cells, mem.x])
	mem.phase = "fall"


## The shortest list of presses ("left", "right", "up") that puts the block, as it hangs now, over the gap turned right; [] when it is there already or can't be.
static func plan(mem: Dictionary) -> Array:
	var start: Array = [mem.cells, int(mem.x)]
	var queue := [[mem.cells, int(mem.x), []]]
	var seen := {str([mem.cells, int(mem.x)]): true}
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		if same(s[0], mem.target) and s[1] == mem.gx:
			return s[2]
		var nexts := []
		if s[1] > 0:
			nexts.append([s[0], s[1] - 1, "left"])
		if s[1] + width(s[0]) < Dodge.COLS:
			nexts.append([s[0], s[1] + 1, "right"])
		var tt := turn_to(s[0], s[1])
		nexts.append([tt[0], tt[1], "up"])
		for n in nexts:
			var k := str([n[0], n[1]])
			if seen.has(k):
				continue
			seen[k] = true
			queue.append([n[0], n[1], s[2] + [n[2]]])
	return []


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	match mem.phase:
		"rest":
			if t < mem.next:
				return
			if t + step_ms(run) * 5.0 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"fall":
			while mem.phase == "fall" and t >= mem.fall_at:
				if clear(mem, mem.cells, mem.x, int(mem.y) + 1):
					mem.y = int(mem.y) + 1
					mem.fall_at = float(mem.fall_at) + step_ms(run)
				else:
					mem.locked_at = t
					mem.phase = "reveal"
					var fit := true
					for c in mem.cells:
						fit = fit and mem.gap.has(c + Vector2i(mem.x, mem.y))
					mem.good = fit
					if fit:
						run.win(events, 2, "good")
					else:
						mem.misses = int(mem.misses) + 1
						run.hurt(t, events)
						if mem.misses >= MISSES:
							run.finish(t)
		"reveal":
			if t >= float(mem.locked_at) + REVEAL_MS:
				mem.phase = "rest"
				mem.next = t


## Left and right slide it; up turns it a quarter; down lets it fall a square at once.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "fall":
		return true
	if d.x != 0:
		var nx: int = int(mem.x) + d.x
		if clear(mem, mem.cells, nx, mem.y):
			mem.x = nx
			run.tell({"type": "sound", "name": "tick"})
		else:
			run.tell({"type": "sound", "name": "bump"})
	elif d.y < 0:
		var r := turn_to(mem.cells, mem.x)
		if clear(mem, r[0], r[1], mem.y):
			mem.cells = r[0]
			mem.x = r[1]
			run.tell({"type": "sound", "name": "tick"})
		else:
			run.tell({"type": "sound", "name": "bump"})
	elif d.y > 0 and clear(mem, mem.cells, mem.x, int(mem.y) + 1):
		mem.y = int(mem.y) + 1
	return true
