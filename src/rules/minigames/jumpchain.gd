## Jump chain (the captain's game, docs/MONSTER_GAMES.md): the captain's pawns stand about the box. Press toward a pawn next to you
## and you jump over it into the empty square beyond, and it is taken. Jump them all, one after another: something done right,
## and he lines up more. Each jump has to come soon after the last: stop too long and the chain is broken (a hit); jump yourself
## into a corner none can be jumped from, with pawns left, and it is broken too. A broken chain is begun again from the start;
## the third ends it. A higher level has more pawns and less time to think.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const PAWNS := [3, 3, 4, 5, 6]
const ROCKS := [1, 1, 2, 2, 3]
const FIRST_MS := [3600.0, 3600.0, 3600.0, 3500.0, 3400.0] # to the first jump, by level, divided by tempo()
const NEXT_MS := [2600.0, 2400.0, 2300.0, 2100.0, 1900.0] # from a jump to the next, by level, divided by tempo()
const FIRST_LEAST_MS := 2200.0
const NEXT_LEAST_MS := 1300.0
const DONE_MS := 450.0
const BREAKS := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	print_verbose("jumpchain: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "pawns": [], "all": [], "start": Vector2i.ZERO, "from": run.t0, "jumps": 0, "breaks": 0,
		"jump": [Vector2i.ZERO, Vector2i.ZERO], "jump_at": -1e9, "dead_at": -1e9, "done_at": -1e9, "pending": false, "owed": false, "charged": false}
	_lay(run, run.t0)


static func limit_ms(run) -> float:
	if run.mem.jumps == 0:
		return maxf(FIRST_LEAST_MS, FIRST_MS[run.level - 1] / run.tempo())
	return maxf(NEXT_LEAST_MS, NEXT_MS[run.level - 1] / run.tempo())


## The jump from `pos` toward `d` over `pawns` (squares): the square it lands on, or (-1, -1) when there is none.
static func landing(run, pos: Vector2i, d: Vector2i, pawns: Array) -> Vector2i:
	var mid: Vector2i = pos + d
	var to: Vector2i = pos + d * 2
	if not pawns.has(Dodge.index(mid.x, mid.y)) or not Dodge.in_box(to.x, to.y):
		return Vector2i(-1, -1)
	if run.blocked.has(Dodge.index(to.x, to.y)) or pawns.has(Dodge.index(to.x, to.y)):
		return Vector2i(-1, -1)
	return to


## Where it can all end from here: {"win": some chain takes every pawn, "dead": some chain ends with pawns left}.
static func explore(run, pos: Vector2i, pawns: Array) -> Dictionary:
	if pawns.is_empty():
		return {"win": true, "dead": false}
	var out := {"win": false, "dead": false}
	var any := false
	for d in DIRS:
		var to := landing(run, pos, d, pawns)
		if to.x < 0:
			continue
		any = true
		var rest: Array = pawns.duplicate()
		rest.erase(Dodge.index((pos + d).x, (pos + d).y))
		var sub := explore(run, to, rest)
		out.win = out.win or sub.win
		out.dead = out.dead or sub.dead
	if not any:
		out.dead = true
	return out


## A new line-up: a chain of jumps made by walking it, and rocks that are not on it; kept only if some jumping gets stuck.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = PAWNS[run.level - 1]
	for tries in 300:
		run.blocked = {}
		var pos := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		var start := pos
		var visited := [pos]
		var pawns := []
		var ok := true
		for j in n:
			var dirs: Array = mem.rng.shuffle(DIRS.duplicate())
			var moved := false
			for d in dirs:
				var mid: Vector2i = pos + d
				var to: Vector2i = pos + d * 2
				if not Dodge.in_box(to.x, to.y):
					continue
				if pawns.has(Dodge.index(mid.x, mid.y)) or visited.has(mid) or pawns.has(Dodge.index(to.x, to.y)):
					continue
				pawns.append(Dodge.index(mid.x, mid.y))
				pos = to
				visited.append(pos)
				moved = true
				break
			if not moved:
				ok = false
				break
		if not ok:
			continue
		for i in ROCKS[run.level - 1]:
			var r := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if not visited.has(r) and not pawns.has(Dodge.index(r.x, r.y)):
				run.blocked[Dodge.index(r.x, r.y)] = true
		var seen := explore(run, start, pawns)
		if not seen.win or (not seen.dead and tries < 250):
			continue
		mem.start = start
		mem.all = pawns
		print_verbose("jumpchain: %d pawns from %s" % [pawns.size(), start])
		_again(run, t)
		mem.pending = false
		return


## The line-up as it began, you on your square, the clock restarted.
static func _again(run, t: float) -> void:
	var mem: Dictionary = run.mem
	mem.pawns = mem.all.duplicate()
	run.soul = mem.start
	mem.from = t
	mem.jumps = 0


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_lay(run, t)
		return
	if t - float(mem.from) >= limit_ms(run):
		_broken(run, t, events)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs and mem.breaks == 0:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func _broken(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.dead_at = t
	mem.breaks += 1
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a jump into a corner lands its hit with the next update
	_again(run, t)
	if mem.breaks >= BREAKS:
		run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.all.is_empty() or mem.pending:
		return true
	var to := landing(run, run.soul, d, mem.pawns)
	if to.x < 0:
		run.tell({"type": "sound", "name": "bump"})
		return true
	var over: Vector2i = run.soul + d
	mem.pawns.erase(Dodge.index(over.x, over.y))
	mem.jump = [run.soul, to]
	mem.jump_at = t
	mem.jumps += 1
	mem.from = t
	run.soul = to
	run.tell({"type": "sound", "name": "hit"})
	if mem.pawns.is_empty():
		mem.pending = true
		mem.done_at = t
		run.win(null, 4, "good")
	elif DIRS.all(func(e): return landing(run, to, e, mem.pawns).x < 0):
		_broken(run, t)
	return true
