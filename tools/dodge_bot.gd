## A player who knows how every attack works, for the tests (tools/attacks_test.gd): every `decide` ms it plans its steps over
## the next PLAN_SLOTS decisions, standing still allowed, and takes the first. It sees a hazard `latency` ms after the hazard is
## drawn (a moving thing is drawn only `shows` before it lands, a trap only for its `flash`, which it then remembers), so a
## larger latency is a slower hand. It presses the key that goes where it means to (DodgeRun.press_for, so a mirrored or turned
## box is read as a person reads it). It keeps nothing between calls: the same run at the same time gets the same answer.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")

const PLAN_SLOTS := 8
const STEPS := [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The way it means to go now (Vector2i.ZERO to stay), before turning it into a key.
static func want(run, t: float, latency: float, decide: float, slots := PLAN_SLOTS, remembers := true) -> Vector2i:
	var danger: Array = []
	for s in slots:
		danger.append(_slot(run, t + s * decide, decide, latency, t, remembers))
	# best[s][k]: the least harm from slot s to the end of the plan, standing on k in slot s
	var best: Array = []
	best.resize(slots)
	var last := {}
	for k in Dodge.COLS * Dodge.ROWS:
		if not run.blocked.has(k):
			last[k] = float(danger[slots - 1].get(k, 0.0))
	best[slots - 1] = last
	for s in range(slots - 2, -1, -1):
		var here := {}
		for k in last:
			var cheapest := INF
			for n in _around(k):
				if best[s + 1].has(n):
					cheapest = minf(cheapest, float(best[s + 1][n]))
			if cheapest < INF:
				here[k] = float(danger[s].get(k, 0.0)) * (1.0 + 0.05 * (slots - s)) + cheapest # sooner harm weighs more
		best[s] = here
	var pick := Vector2i.ZERO
	var least := INF
	for d in STEPS:
		var c: Vector2i = run.soul + d
		if not Dodge.in_box(c.x, c.y):
			continue
		var k := Dodge.index(c.x, c.y)
		if not best[0].has(k):
			continue
		var cost := float(best[0][k]) + (0.0 if d == Vector2i.ZERO else 0.001)
		if cost < least:
			least = cost
			pick = d
	return pick


## The key to press for it, as a step (dc, dr), or ZERO. `slots`: how many decisions ahead it plans (a novice, 2: it only
## reacts to what is about to land on it and next to it). `remembers`: false forgets a trap once it is hidden.
static func key(run, t: float, latency: float, decide: float, slots := PLAN_SLOTS, remembers := true) -> Vector2i:
	var d := want(run, t, latency, decide, slots, remembers)
	return Vector2i.ZERO if d == Vector2i.ZERO else run.press_for(d)


## What it knows would hurt in the slot [from, from + width): {square: weight}.
static func _slot(run, from: float, width: float, latency: float, now: float, remembers := true) -> Dictionary:
	var out := {}
	var to := minf(from + width, run.end_t)
	if from >= run.end_t:
		return out
	for h in run.hazards:
		if DodgeRun.CATCHES.has(h.kind) or h.get("demo", false) or now < drawn_from(h) + latency:
			continue
		if not remembers and h.has("flash") and now > h.warn + float(h.flash) + latency and now < h.hit:
			continue # hidden again, and forgotten
		if h.hit - width < to and h.end > from: # a decision early: it steps off as soon as it can, not at the last moment
			for k in h.cells:
				out[int(k)] = float(out.get(int(k), 0.0)) + 1.0
	return out


static func _around(k: int) -> Array:
	var c: int = k % Dodge.COLS
	var r: int = k / Dodge.COLS
	var out := [k]
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if Dodge.in_box(c + d.x, r + d.y):
			out.append(Dodge.index(c + d.x, r + d.y))
	return out


## When a hazard first shows on the screen: what it asks of you, for a chart's beat (its `read`, the guide on the next square).
static func drawn_from(h: Dictionary) -> float:
	if h.has("read"):
		return maxf(h.warn, h.hit - float(h.read))
	return maxf(h.warn, h.hit - float(h.shows)) if h.has("shows") else h.warn
