## Charts for B5F's attacks (docs/ATTACKS.md, "B5F"): an attack there is a fixed chart, the same whatever you do, like the notes of a
## rhythm game, and it forces the soul along a route one square a beat. A chart is a `chain`: a route of squares and the moment
## each one is to be left. Every beat what is lit leaves exactly one way on from the square you stand on (the next square of the
## route), and nothing else near you is dark, so you step on the beat: one square to the beat.
##   "hole"  everything is lit but a pocket of two squares (where you are, and the next); dark squares far off can't be reached in time
##   "plus"  the four squares round the one you stand on are lit, and the one you stand on, all but the next of the route
## The squares you step into were not lit for the beat before, so a step is never made under fire, and its window is the beat
## plus a little (the hazard lands HIT_MS and the moment you may step is the one before it lands: never narrower than WINDOW_MS at
## the fastest beat, tools/attacks_test.gd's Perfect window of 80 ms either side).
## The beats are given at the hate route's speed (HATE_SPEED, a hero on B5F) and stretch for a slower dodge, so a calmer run plays the
## same chart slower and wider.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")

const HATE_SPEED := 1.512 # intensity 1.05 times the hate route's pace on B5F (1.44)
const FAST_MS := 143.0 # the fastest beat, at the hate route's speed: a step's window is this and a little more, never under 160 ms
const HIT_MS := 40.0 # how long a beat's squares are lit: a few frames, so no frame can miss it
const TICK_MS := 16.0 # the frame the bots decide on (tools/attacks_test.gd): the first fast beat is put 15 ms into one
const PLUS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## A time in the chart, given at the hate route's speed, at this dodge's.
static func scaled(run, hate_ms: float) -> float:
	return hate_ms * HATE_SPEED / Kit.speed(run)


## Lays a whole chain at once: `path` the squares (each next to the one before), `first_ms` when the first beat lands and `gaps`
## the beats between (hate-ms; one fewer than the squares), both from the dodge's start. `style` is "hole" or "plus". `extra`
## goes to every hazard (a mark, say). Returns when the last beat lands.
static func chain(run, t: float, path: Array, first_ms: float, gaps: Array, style := "hole", kind := "bolt", extra := {}) -> float:
	var times := []
	var d: float = run.t0 + scaled(run, first_ms)
	for b in path.size():
		if b < gaps.size() and scaled(run, float(gaps[b])) < 160.0 and (b == 0 or scaled(run, float(gaps[b - 1])) >= 160.0):
			d += fposmod(TICK_MS - 1.0 - fposmod(d - run.t0, TICK_MS), TICK_MS) # the beat before a fast run: put 15 ms into a frame
		times.append(d)
		if b < gaps.size():
			d += scaled(run, float(gaps[b]))
	for b in path.size():
		var cells := _lit(path, b, style)
		if not cells.is_empty():
			Kit.land(run, t, times[b], cells, HIT_MS, kind, extra)
	return times[-1]


## What lands on beat `b`.
static func _lit(path: Array, b: int, style: String) -> Array:
	var cells := []
	if style == "plus":
		if b == 0:
			return cells
		var from: Vector2i = path[b - 1]
		for d in PLUS:
			var c: Vector2i = from + d
			if Dodge.in_box(c.x, c.y) and c != path[b]:
				cells.append(Dodge.index(c.x, c.y))
		return cells
	if b >= path.size() - 1:
		return cells
	var keep := [Dodge.index(path[b].x, path[b].y), Dodge.index(path[b + 1].x, path[b + 1].y)]
	for k in Dodge.COLS * Dodge.ROWS:
		if not keep.has(k):
			cells.append(k)
	return cells


## A walk from `a` to `b`: along the columns first, then the rows (the squares between, `a` first, `b` last).
static func walk(a: Vector2i, b: Vector2i) -> Array:
	var out := [a]
	var c := a
	while c.x != b.x:
		c += Vector2i(signi(b.x - c.x), 0)
		out.append(c)
	while c.y != b.y:
		c += Vector2i(0, signi(b.y - c.y))
		out.append(c)
	return out


## Gaps: `slow` beats of `slow_ms`, then `fast` beats of FAST_MS, then `slow` again of `slow_ms` if `after` > 0.
static func gaps(slow: int, slow_ms: float, fast: int, after := 0) -> Array:
	var out := []
	for i in slow:
		out.append(slow_ms)
	for i in fast:
		out.append(FAST_MS)
	for i in after:
		out.append(slow_ms)
	return out
