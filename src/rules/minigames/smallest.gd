## Smallest first (the ooze's trump, docs/MONSTER_GAMES.md): bubbles of different sizes float over the box, each on a square. Walk
## onto one to pop it: the smallest left pops cleanly; any other splashes (a hit), and you go on with the rest. All popped with
## no splash: something done right, and another handful floats up. Too slow: a hit, and the bubbles burst. More bubbles and less time
## at a higher level.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8000.0
const BUBBLES := [3, 3, 4, 4, 5]
const EACH_MS := [1500.0, 1350.0, 1250.0, 1100.0, 1000.0] # to pop one, by level, divided by tempo()
const NEXT_MS := 600.0 # between one handful and the next
const STEP_MS := 130.0 # what a layout is made fair for: a hand's step
const SMALL := 0.13 # the smallest bubble's radius, in squares, and the largest's
const LARGE := 0.46


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "bubbles": {}, "order": [], "popped": [], "splashed": false, "round_from": run.t0,
		"round_ms": 4000.0, "phase": "play", "ended_at": -1e9, "pop_at": -1e9, "pop_cell": Vector2i(-1, -1), "splash_at": -1e9}
	_lay(run, run.t0)


static func round_ms(run) -> float:
	return BUBBLES[run.level - 1] * EACH_MS[run.level - 1] / run.tempo()


## The radius, in squares, of the bubble that is the `rank`th smallest of `n`.
static func radius(rank: int, n: int) -> float:
	return lerpf(SMALL, LARGE, float(rank) / maxf(1.0, n - 1.0))


## A handful of bubbles on squares, laid so the smallest first can be popped one after another without touching another, and in
## the time.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = BUBBLES[run.level - 1]
	for tries in 80:
		var cells := []
		while cells.size() < n + 1:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if not cells.has(c):
				cells.append(c)
		var soul: Vector2i = cells.pop_back()
		var ranks := []
		for i in n:
			ranks.append(i)
		mem.rng.shuffle(ranks)
		var order := [] # the cells, smallest first
		order.resize(n)
		var bubbles := {}
		for i in n:
			bubbles[cells[i]] = ranks[i]
			order[ranks[i]] = cells[i]
		var at: Vector2i = soul
		var total := 0
		var ok := true
		for k in n:
			var walls := bubbles.duplicate()
			for j in k:
				walls.erase(order[j])
			walls.erase(order[k])
			var d: int = MiniGrid.steps(at, {order[k]: true}, walls)
			if d < 0:
				ok = false
				break
			total += d
			at = order[k]
		if not ok or total * STEP_MS > 0.6 * BUBBLES[run.level - 1] * EACH_MS[run.level - 1]:
			continue
		mem.bubbles = bubbles
		mem.order = order
		mem.popped = []
		mem.splashed = false
		mem.phase = "play"
		mem.round_from = t
		mem.round_ms = round_ms(run)
		run.soul = soul
		return
	push_error("smallest: no fair layout found")


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.phase == "gap":
		if t - float(mem.ended_at) >= NEXT_MS:
			_lay(run, t)
		return
	if t - float(mem.round_from) >= float(mem.round_ms):
		mem.phase = "gap"
		mem.ended_at = t
		mem.timed_out = true
		mem.splash_at = t
		mem.bubbles = {}
		run.hurt(t, events)


## The smallest bubble left: its square.
static func smallest_cell(run) -> Vector2i:
	for c in run.mem.order:
		if not run.mem.popped.has(c):
			return c
	return Vector2i(-1, -1)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	if mem.bubbles.has(to) and not mem.popped.has(to):
		var right: bool = to == smallest_cell(run)
		mem.popped.append(to)
		mem.pop_at = t
		mem.pop_cell = to
		if right:
			run.tell({"type": "sound", "name": "tick"})
		else:
			mem.splashed = true
			mem.splash_at = t
			mem.owed = true # the hit lands with the next update
		if mem.popped.size() >= mem.order.size():
			mem.phase = "gap"
			mem.ended_at = t
			mem.timed_out = false
			if not mem.splashed:
				run.win(null, 2, "good")
	return true
