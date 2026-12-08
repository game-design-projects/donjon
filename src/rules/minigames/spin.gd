## Spin (the hypnocoil's game, docs/MONSTER_GAMES.md): reach the goal across a floor with holes in it, but the keys turn: every
## few steps they swing a quarter turn round, so that the key that took you up now takes you right, then down, then left. The
## dial in the corner of the box shows where the up key goes right now, and a pip for each step left before it turns again.
## Into a hole is a hit and back to the start; so is running out of time, and the third ends it. The goal: something done right,
## and the floor is laid out again. A higher level has more holes, a longer way, less time, and turns that come sooner.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const DIAL := Vector2i(6, 0) # the corner of the box where the dial is built into the rock
const HOLES := [2, 3, 3, 4, 5]
const ROCKS := [2, 2, 3, 3, 4]
const WAY := [[5, 8], [5, 9], [6, 10], [7, 11], [8, 12]] # the fewest and most steps of the shortest way, by level
const EVERY := [3, 3, 2, 2, 1] # steps from one turn of the keys to the next, by level
const ROUND_MS := [7000.0, 6600.0, 5500.0, 4600.0, 3800.0] # to reach the goal, by level, divided by tempo()
const ROUND_LEAST_MS := 2300.0
const DONE_MS := 400.0
const FALLS := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	print_verbose("spin: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "rot": 0, "phase": 0, "turned_at": -1e9, "from": run.t0, "goal": Vector2i.ZERO, "start": Vector2i.ZERO,
		"holes": {}, "falls": 0, "fall_at": -1e9, "fell": Vector2i(-1, -1), "done_at": -1e9, "pending": false, "owed": false, "charged": false, "layout": 0}
	_lay(run, run.t0)


## Where pressing `d` goes with the keys turned `rot` quarters clockwise.
static func turned(d: Vector2i, rot: int) -> Vector2i:
	var out := d
	for i in posmod(rot, 4):
		out = Vector2i(-out.y, out.x)
	return out


static func round_ms(run) -> float:
	return maxf(ROUND_LEAST_MS, ROUND_MS[run.level - 1] / run.tempo())


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	for tries in 120:
		run.blocked = {Dodge.index(DIAL.x, DIAL.y): true}
		mem.holes = {}
		for i in ROCKS[run.level - 1]:
			var r := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			run.blocked[Dodge.index(r.x, r.y)] = true
		var start := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		var goal := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if run.blocked.has(Dodge.index(start.x, start.y)) or run.blocked.has(Dodge.index(goal.x, goal.y)) or start == goal:
			continue
		while mem.holes.size() < HOLES[run.level - 1]:
			var h := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if h != start and h != goal and not run.blocked.has(Dodge.index(h.x, h.y)):
				mem.holes[Dodge.index(h.x, h.y)] = true
		var way := distance(run, start, goal)
		if way >= WAY[run.level - 1][0] and way <= WAY[run.level - 1][1]:
			mem.start = start
			mem.goal = goal
			mem.layout = hash(str([run.blocked.keys(), mem.holes.keys(), start, goal]))
			run.soul = start
			mem.pending = false
			mem.from = t
			mem.rot = 0
			mem.phase = 0
			return


## The fewest steps from `a` to `b` round the rocks and holes, or -1.
static func distance(run, a: Vector2i, b: Vector2i) -> int:
	var seen := {a: 0}
	var queue := [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == b:
			return seen[c]
		for d in DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not run.mem.holes.has(Dodge.index(n.x, n.y)) and not seen.has(n):
				seen[n] = seen[c] + 1
				queue.append(n)
	return -1


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_lay(run, t)
		return
	if t - float(mem.from) >= round_ms(run):
		mem.fall_at = t
		mem.fell = Vector2i(-1, -1)
		mem.falls += 1
		mem.from = t
		mem.rot = 0
		mem.phase = 0
		run.soul = mem.start
		run.hurt(t, events)
		if mem.falls >= FALLS:
			run.finish(t)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs and mem.falls == 0:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.holes.is_empty() or mem.pending:
		return true
	var to: Vector2i = run.soul + turned(d, int(mem.rot))
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		run.tell({"type": "sound", "name": "bump"})
		return true
	if mem.holes.has(Dodge.index(to.x, to.y)):
		mem.fall_at = t
		mem.fell = to
		mem.falls += 1
		mem.owed = true # the hit lands with the next update
		mem.from = t
		mem.rot = 0
		mem.phase = 0
		run.soul = mem.start
		if mem.falls >= FALLS:
			run.finish(t)
		return true
	run.soul = to
	mem.phase += 1
	if mem.phase >= EVERY[run.level - 1]:
		mem.phase = 0
		mem.rot = (int(mem.rot) + 1) % 4
		mem.turned_at = t
		run.tell({"type": "sound", "name": "tick"})
	if to == mem.goal:
		mem.pending = true
		mem.done_at = t
		run.win(null, 4, "good")
	return true
