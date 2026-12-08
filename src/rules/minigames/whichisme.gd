## Which is me (the hypnocoil's trump, docs/MONSTER_GAMES.md): several of you stand about the box, all the same, all drifting a
## square this way or that now and then; only one of them moves with your keys. Press and see which one goes: that is you. Lead
## yourself to the door (something done right) and the hypnocoil sets you all down again somewhere else. Nobody else can stand
## where another is, or in the door; and if the door is not reached in time, the hypnocoil takes you for someone else (a hit);
## the third ends it. A higher level has more of you, further from the door, drifting quicker.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const FIGURES := [3, 3, 4, 4, 5]
const ROCKS := [0, 1, 2, 2, 3]
const FAR := [[4, 6], [5, 7], [6, 8], [7, 9], [8, 11]] # the fewest and most steps from you to the door, by level
const DRIFT_MS := [900.0, 850.0, 800.0, 750.0, 700.0] # between a figure's drifts, by level, divided by tempo()
const DRIFT_LEAST_MS := 400.0
const ROUND_MS := [3800.0, 3700.0, 3600.0, 3500.0, 3400.0] # to reach the door, by level, divided by tempo()
const ROUND_LEAST_MS := 2200.0
const DONE_MS := 400.0
const MISSES := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	print_verbose("whichisme: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "figs": [], "me": 0, "door": Vector2i.ZERO, "next": [], "from": [], "moved": [], "misses": 0,
		"miss_at": -1e9, "done_at": -1e9, "round_from": run.t0, "pending": false}
	_lay(run, run.t0)


static func drift_ms(run) -> float:
	return maxf(DRIFT_LEAST_MS, DRIFT_MS[run.level - 1] / run.tempo())


static func round_ms(run) -> float:
	return maxf(ROUND_LEAST_MS, ROUND_MS[run.level - 1] / run.tempo())


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	for tries in 120:
		run.blocked = {}
		for i in ROCKS[run.level - 1]:
			var r := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			run.blocked[Dodge.index(r.x, r.y)] = true
		var figs := []
		while figs.size() < FIGURES[run.level - 1]:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if not figs.has(c) and not run.blocked.has(Dodge.index(c.x, c.y)):
				figs.append(c)
		var me: int = mem.rng.int_range(0, figs.size() - 1)
		var door := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if figs.has(door) or run.blocked.has(Dodge.index(door.x, door.y)):
			continue
		var way := distance(run, figs[me], door, [])
		if way < FAR[run.level - 1][0] or way > FAR[run.level - 1][1]:
			continue
		mem.figs = figs
		mem.me = me
		mem.door = door
		mem.next = []
		mem.from = []
		mem.moved = []
		for i in figs.size():
			mem.next.append(t + mem.rng.real() * drift_ms(run) + 300.0)
			mem.from.append(figs[i])
			mem.moved.append(-1e9)
		mem.round_from = t
		mem.pending = false
		return


## The fewest steps from `a` to `b` round the rocks and `others`, or -1.
static func distance(run, a: Vector2i, b: Vector2i, others: Array) -> int:
	var seen := {a: 0}
	var queue := [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == b:
			return seen[c]
		for d in DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not others.has(n) and not seen.has(n):
				seen[n] = seen[c] + 1
				queue.append(n)
	return -1


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_lay(run, t)
		return
	for i in mem.figs.size():
		if t >= float(mem.next[i]):
			mem.next[i] = t + drift_ms(run) * (0.6 + 0.8 * mem.rng.real())
			_drift(run, i, t, events)
			if mem.pending:
				return
	if t - float(mem.round_from) >= round_ms(run):
		mem.miss_at = t
		mem.misses += 1
		run.hurt(t, events)
		_lay(run, t)
		if mem.misses >= MISSES:
			run.finish(t)


static func _free(run, c: Vector2i, i: int) -> bool:
	var mem: Dictionary = run.mem
	return Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y)) and not mem.figs.has(c) and (i == mem.me or c != mem.door)


static func _drift(run, i: int, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	var d: Vector2i = DIRS[mem.rng.int_range(0, 3)]
	var to: Vector2i = mem.figs[i] + d
	if _free(run, to, i):
		_move(run, i, to, t)


static func _move(run, i: int, to: Vector2i, t: float) -> void:
	var mem: Dictionary = run.mem
	mem.from[i] = mem.figs[i]
	mem.figs[i] = to
	mem.moved[i] = t
	if i == mem.me and to == mem.door:
		mem.pending = true
		mem.done_at = t
		run.win(null, 4, "good")


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.figs.is_empty() or mem.pending:
		return true
	var to: Vector2i = mem.figs[mem.me] + d
	if _free(run, to, mem.me):
		_move(run, mem.me, to, t)
	else:
		run.tell({"type": "sound", "name": "bump"})
	return true
