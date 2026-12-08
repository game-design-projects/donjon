## Safe square (the duelist's game, docs/MONSTER_GAMES.md): queens stand on the board. Their lines aren't drawn: work out which squares
## they reach (a queen goes along rows, columns and diagonals, as far as the next piece), and stand on one that none does. Stand
## still there for a moment, or be there when the time is up, and you are safe (something done right); on a square a queen reaches
## when the time is up, and she takes you (a hit). Then the lines show, and another board is laid. More queens and less time at a higher
## level; the third miss ends it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const QUEENS := [3, 3, 4, 4, 5]
const MOST_SAFE := [10, 7, 5, 4, 3] # the most safe squares a board leaves, by level
const DECIDE_MS := 3400.0 # to work it out and get there, divided by tempo()
const SETTLE_MS := 450.0 # still on a safe square this long: it is settled
const REVEAL_MS := 650.0 # the lines show this long
const STEP_MS := 130.0 # what a board is made fair for: a hand's step
const MISSES := 3 # the third miss ends it
const DIRS := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "queens": [], "reach": {}, "safe": {}, "phase": "decide", "from": run.t0,
		"moved_at": run.t0, "ended_at": -1e9, "result": "", "misses": 0}
	_lay(run, run.t0)


static func decide_ms(run) -> float:
	return DECIDE_MS / run.tempo()


## The squares the queens reach (a queen stops at the first piece in a line, and that piece's square is hers too).
static func reach_of(queens: Array) -> Dictionary:
	var out := {}
	for q in queens:
		for d in DIRS:
			var c: Vector2i = q + d
			while Dodge.in_box(c.x, c.y):
				out[c] = true
				if queens.has(c):
					break
				c += d
	return out


## A board: queens, you on a square they reach, and a few safe squares that can be got to in time.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = QUEENS[run.level - 1]
	for tries in 300:
		var queens := []
		while queens.size() < n:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if not queens.has(c):
				queens.append(c)
		var reach := reach_of(queens)
		var safe := {}
		for k in Dodge.COLS * Dodge.ROWS:
			var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
			if not reach.has(c) and not queens.has(c):
				safe[c] = true
		if safe.is_empty() or safe.size() > MOST_SAFE[run.level - 1]:
			continue
		var walls := {}
		for q in queens:
			walls[q] = true
		var starts := reach.keys().filter(func(c): return not queens.has(c))
		if starts.is_empty():
			continue
		var from: Vector2i = starts[mem.rng.int_range(0, starts.size() - 1)]
		var d: int = MiniGrid.steps(from, safe, walls)
		if d < 1 or d * STEP_MS > 0.55 * decide_ms(run):
			continue
		mem.queens = queens
		mem.reach = reach
		mem.safe = safe
		mem.phase = "decide"
		mem.from = t
		mem.moved_at = t
		run.soul = from
		run.blocked = {}
		for q in queens:
			run.blocked[MiniGrid.idx(q)] = true
		return
	push_error("safesquare: no fair board found")


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.phase == "reveal":
		if t - float(mem.ended_at) >= REVEAL_MS:
			_lay(run, t)
		return
	var safe_here: bool = mem.safe.has(run.soul)
	if safe_here and t - float(mem.moved_at) >= SETTLE_MS:
		_end(run, t, true, events)
	elif t - float(mem.from) >= decide_ms(run):
		_end(run, t, safe_here, events)


static func _end(run, t: float, safe: bool, events: Array) -> void:
	var mem: Dictionary = run.mem
	mem.phase = "reveal"
	mem.ended_at = t
	mem.result = "safe" if safe else "taken"
	if safe:
		run.win(events, 3, "good")
	else:
		mem.misses += 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t, REVEAL_MS)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "decide":
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or mem.queens.has(to):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	mem.moved_at = t
	return true
