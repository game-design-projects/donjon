## Gumballs (the gumdrop's trump): gumballs drop down the columns, half of them down yours, and where one lands it stays as a
## block for a while, so the bottom of the box fills up and the room left is above, where they fall. Only the next squares of a
## falling ball show. A ball never lands on you as a block (it splats) and no pile walls you in.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const EVERY_MS := 520.0
const FALL_MS := 140.0 # a square
const SHOWS_MS := 640.0 # how far ahead a falling ball shows: four or five squares of its fall
const LEAD_MS := 520.0 # the top of its column shows this long before it drops in
const STAYS_MS := 2600.0 # a block melts after this long
const MAX_HIGH := 3 # a pile is never taller
const MAX_BLOCKS := 7
const AIMED := 0.5
const HELD := 0.55 # of the balls down your column, how many hold the squares beside you wet until the last moment
const GAP_MS := Vector2(40.0, 100.0)


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "blocks": [], "falls": []}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	_melt(run, t)
	_settle(run, t)
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS, 300.0)
	var col: int = run.soul.x if rng.chance(AIMED) else rng.int_range(0, Dodge.COLS - 1)
	var top := _top(run, col)
	if top < 1:
		return
	var fall := Kit.ms(run, FALL_MS, 80.0)
	var lead := Kit.warn(run, LEAD_MS, 1)
	var shows := maxf(SHOWS_MS, Kit.REACT_MS)
	var start := t + lead
	for r in top:
		var k := Dodge.index(col, r)
		var hit := start + r * fall
		Kit.land(run, t, hit, [k], fall * 1.4, "goo", {"at": k, "mark": "ball", "shows": maxf(shows, hit - t) if r == 0 else shows})
	if col == run.soul.x and run.soul.y < top and rng.chance(HELD):
		var gap := Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real())
		var cells := []
		for r in top:
			cells.append(Dodge.index(col, r))
		Kit.hold(run, t, cells, start + run.soul.y * fall - gap, "goo", 160.0)
	run.mem.falls.append({"col": col, "row": top - 1, "at": start + (top - 1) * fall + fall})


## How many free squares a ball dropped down column `col` falls through before it comes to rest: down to the first block, or
## the floor. 0 when the column's pile is at its height or there are blocks enough.
static func _top(run, col: int) -> int:
	if run.mem.blocks.size() >= MAX_BLOCKS:
		return 0
	var top := Dodge.ROWS
	for r in Dodge.ROWS:
		if run.blocked.has(Dodge.index(col, r)):
			top = r
			break
	return top if Dodge.ROWS - top < MAX_HIGH else 0


## A ball that has come to rest becomes a block, unless you are on its square or a block there would shut you in.
static func _settle(run, t: float) -> void:
	var left := []
	for f in run.mem.falls:
		if t < f.at:
			left.append(f)
			continue
		var at := Vector2i(f.col, f.row)
		var k := Dodge.index(at.x, at.y)
		if at == run.soul or run.blocked.has(k):
			continue
		run.blocked[k] = true
		if _room(run) < 8:
			run.blocked.erase(k)
			continue
		run.mem.blocks.append({"col": f.col, "k": k, "until": t + STAYS_MS})
	run.mem.falls = left


static func _melt(run, t: float) -> void:
	var keep := []
	for b in run.mem.blocks:
		if t >= b.until:
			run.blocked.erase(b.k)
		else:
			keep.append(b)
	run.mem.blocks = keep


## How many open squares the soul can walk to.
static func _room(run) -> int:
	var seen := {run.soul: true}
	var queue := [run.soul]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in Kit.DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return seen.size()
