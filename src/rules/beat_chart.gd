## Charts for B5F's attacks (docs/ATTACKS.md, "B5F"): an attack there is a fixed chart, the same whatever you do, like the notes of a
## rhythm game, and it forces the soul along a route one square a beat. A chart is a `chain`: a route of squares and the moment
## each one is to be left. Every beat what is lit leaves exactly one way on from the square you stand on (the next square of the
## route), and nothing else near you is dark, so you step on the beat: one square to the beat.
##   "hole"  everything is lit but a pocket of two squares (where you are, and the next); dark squares far off can't be reached in time
##   "plus"  the four squares round the one you stand on are lit, and the one you stand on, all but the next of the route
## A beat's squares are drawn only once the beat before has landed (each beat's `shows`), so the box is never all lit: the mark
## on the next square of the route (the guide) is what is read ahead, and each beat's `read` says how far (DodgeRun._bite leaves
## a chart's beats as they are).
## The squares you step into were not lit for the beat before, so a step is never made under fire, and its window is the beat
## plus a little (the hazard lands HIT_MS and the moment you may step is the one before it lands: never narrower than WINDOW_MS at
## the fastest beat, tools/attacks_test.gd's Perfect window of 80 ms either side).
## The beats are given at the hate route's speed (HATE_SPEED, a hero on B5F) and stretch for a slower dodge, so a calmer run plays the
## same chart slower and wider.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")

const HATE_SPEED := 1.512 # intensity 1.05 times the hate route's pace on B5F (1.44)
const FAST_MS := 120.0 # the fastest beat, at the hate route's speed: 8.3 steps a second, each with a window of 2 beats less HIT_MS, 200 ms
const HIT_MS := 40.0 # how long a beat's squares are lit: a few frames, so no frame can miss it
const READ_LEAST_MS := 300.0 # the least a step is marked before its beat (DodgeRun.SHOWN_LEAST: one step from safety)
const BOX := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const PLUS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## A time in the chart, given at the hate route's speed, at this dodge's: longer on a slower one, never shorter. A champion pressing
## hard goes past that speed (DodgeRun.SPEED_MOST), and a beat under FAST_MS would leave a step no window.
static func scaled(run, hate_ms: float) -> float:
	return hate_ms * maxf(1.0, HATE_SPEED / Kit.speed(run))


## Lays a whole chain at once: `path` the squares (each next to the one before), `first_ms` when the first beat lands and `gaps`
## the beats between (hate-ms; one fewer than the squares), both from the dodge's start. `style` is "hole" or "plus", or one of each beat. `extra`
## goes to every hazard (a mark, say). Returns when the last beat lands.
static func chain(run, t: float, path: Array, first_ms: float, gaps: Array, style = "hole", kind := "bolt", extra := {}, guide := "") -> float:
	var times := []
	var d: float = run.t0 + scaled(run, first_ms)
	for b in path.size():
		times.append(d)
		if b < gaps.size():
			d += scaled(run, float(gaps[b]))
	var reads := [times[0] - t] # how long before each beat what it asks (the square to step into) is on the screen: its guide's lead
	for b in range(1, path.size()):
		reads.append(_lead(run, float(gaps[b - 1])))
		if guide != "": # a mark on the square to step into before the beat, shown a couple of beats ahead
			var from: Vector2i = _at(path, b - 1)[0]
			var to: Vector2i = _at(path, b)[0]
			Kit.land(run, t, times[b], [], HIT_MS, "guide", {"at": Dodge.index(to.x, to.y), "mark": guide, "mark_warn": true, "dir": to - from if to != from else Vector2i(1, 0), "shows": reads[b]})
	for b in path.size():
		var cells := _lit(path, b, style if style is String else str(style[mini(b, style.size() - 1)]))
		if not cells.is_empty():
			# a beat is drawn from the one before it landing, no sooner: a hole beat lights all but two squares, so two of them
			# drawn at once leave one square dark and three leave none (the whole box white, nowhere to go). The guides say where
			# to go in good time; the beat says when.
			var beat_extra := extra.duplicate()
			beat_extra.shows = times[b] - (times[b - 1] if b > 0 else t)
			beat_extra.read = reads[b]
			Kit.land(run, t, times[b], cells, HIT_MS, kind, beat_extra)
	print_verbose("beat_chart: %d beats from %d ms to %d ms, %s, guide '%s'" % [path.size(), roundi(times[0] - run.t0), roundi(times[-1] - run.t0), kind, guide])
	return times[-1]


## How far ahead the square a beat asks for is marked: a couple of beats at this dodge's speed, never under READ_LEAST_MS.
static func _lead(run, gap_hate_ms: float) -> float:
	return maxf(scaled(run, gap_hate_ms) * 2.5, READ_LEAST_MS)


## What lands on beat `b`. A position of the route is a square or a list of squares (a lane, a wedge, a block).
static func _lit(path: Array, b: int, style: String) -> Array:
	var cells := []
	if style == "box" and b >= 2 and _at(path, b)[0] - _at(path, b - 1)[0] != _at(path, b - 1)[0] - _at(path, b - 2)[0]:
		style = "plus" # a turn: the square to step into was lit a beat ago by the wide one, so only the four round you
	if style == "plus" or style == "box":
		if b == 0:
			return cells
		var near := {}
		for c in _at(path, b - 1):
			for d in (BOX if style == "box" else PLUS):
				var n: Vector2i = c + d
				if Dodge.in_box(n.x, n.y):
					near[Dodge.index(n.x, n.y)] = true
		for c in _at(path, b):
			near.erase(Dodge.index(c.x, c.y))
		return near.keys()
	if b >= path.size() - 1:
		return cells
	var keep := {}
	for c in _at(path, b) + _at(path, b + 1):
		keep[Dodge.index(c.x, c.y)] = true
	for k in Dodge.COLS * Dodge.ROWS:
		if not keep.has(k):
			cells.append(k)
	return cells


static func _at(path: Array, b: int) -> Array:
	var p = path[b]
	return p if p is Array else [p]


## A rhythm: [[beats, gap, style], ...] as the gaps and the styles of a chain (hate-ms; the first beat has no gap before it).
static func rhythm(parts: Array) -> Dictionary:
	var gaps := []
	var styles := []
	for part in parts:
		for i in int(part[0]):
			gaps.append(float(part[1]))
			styles.append(str(part[2]))
	styles.append(styles[-1])
	return {"gaps": gaps, "styles": styles}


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


## Lays the standard chart of a B5F attack along `route`. `spec` is "first;n,gap,style;n,gap,style;...": the first beat's time (hate-ms),
## then runs of `n` beats `gap` apart (hate-ms) in a style, as `rhythm` takes them (the route needs one square more than the beats).
static func play(run, t: float, route: Array, spec: String, kind := "bolt", guide := "") -> float:
	var segs := spec.split(";")
	var parts := []
	for seg in segs.slice(1):
		var f := seg.split(",")
		parts.append([int(f[0]), float(f[1]), f[2]])
	var r := rhythm(parts)
	return chain(run, t, route.slice(0, r.styles.size()), float(segs[0]), r.gaps, r.styles, kind, {}, guide)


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
