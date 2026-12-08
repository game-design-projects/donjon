## Sleepwalk (the hypnocoil's game, docs/MONSTER_GAMES.md): you are walking in your sleep to your bed across a floor with holes in
## it, and every step you press happens a moment later: the footprints of the steps still to come show where you are going,
## and a ghost of you stands where they end. Nothing can be taken back. Stepping into a hole is a hit and you wake at the start
## (the third ends it). The bed: something done right, and the floor is laid out again. A higher level has more holes, a longer
## way and a longer wait for each step.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const HOLES := [2, 3, 3, 4, 5]
const ROCKS := [2, 2, 3, 3, 4]
const WAY := [[5, 8], [5, 9], [6, 10], [7, 11], [8, 12]] # the fewest and most steps of the shortest way, by level
const DELAY_MS := [650.0, 700.0, 750.0, 800.0, 850.0] # from a press to its step, by level, scaled by the pace
const MOST_PENDING := 8 # steps waiting at once
const DONE_MS := 400.0
const FALLS := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	print_verbose("sleepwalk: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "queue": [], "goal": Vector2i.ZERO, "start": Vector2i.ZERO, "holes": {}, "falls": 0,
		"fall_at": -1e9, "fell": Vector2i(-1, -1), "done_at": -1e9, "step_at": -1e9, "pending": false, "charged": false, "layout": 0}
	_lay(run)


## How long a press waits for its step.
static func delay_ms(run) -> float:
	return DELAY_MS[run.level - 1] * sqrt(run.tempo())


static func _lay(run) -> void:
	var mem: Dictionary = run.mem
	for tries in 120:
		run.blocked = {}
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
			mem.queue = []
			run.soul = start
			mem.pending = false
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


## Where you will be when the steps still waiting have been taken (a step into a rock or off the box is not one).
static func projected(run) -> Vector2i:
	var at: Vector2i = run.soul
	for q in run.mem.queue:
		var to: Vector2i = at + q.d
		if Dodge.in_box(to.x, to.y) and not run.blocked.has(Dodge.index(to.x, to.y)):
			at = to
	return at


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_lay(run)
		return
	while not mem.queue.is_empty() and t >= float(mem.queue[0].due):
		var q: Dictionary = mem.queue.pop_front()
		_step(run, q.d, t, events)
		if mem.pending or mem.queue.is_empty():
			break
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs and mem.falls == 0:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func _step(run, d: Vector2i, t: float, events: Array) -> void:
	var mem: Dictionary = run.mem
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		events.append({"type": "sound", "name": "bump"})
		return
	mem.step_at = t
	if mem.holes.has(Dodge.index(to.x, to.y)):
		mem.fall_at = t
		mem.fell = to
		mem.falls += 1
		mem.queue = []
		run.soul = mem.start
		run.hurt(t, events)
		if mem.falls >= FALLS:
			run.finish(t)
		return
	run.soul = to
	events.append({"type": "sound", "name": "tick"})
	if to == mem.goal:
		mem.pending = true
		mem.done_at = t
		mem.queue = []
		run.win(events, 4, "good")


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.holes.is_empty() or mem.pending:
		return true
	if mem.queue.size() >= MOST_PENDING:
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.queue.append({"d": d, "due": t + delay_ms(run), "at": t})
	return true
