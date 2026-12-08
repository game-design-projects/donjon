## Grand tour (the duelist's trump, docs/MONSTER_GAMES.md): you move as a queen: an arrow slides you as far as the box goes, and two
## arrows pressed together (an up and a left, within a moment) slide you along the diagonal. Flags stand on the squares: touch every
## one (passing over it counts) in no more moves than the board allows, which is the fewest it can be done in and a spare one at the
## lower levels. All touched: something done right, and another board is laid. Out of moves, or out of time: a hit. 3 flags at level 1, 5
## at level 5.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const FLAGS := [3, 3, 4, 4, 5]
const LEAST_MOVES := [2, 2, 3, 3, 3] # the fewest a board may be done in, by level, and the most
const MOST_MOVES := [3, 3, 4, 4, 5]
const SPARE := [1, 1, 1, 0, 0] # moves allowed over the fewest
const ROUND_MS := [6500.0, 6200.0, 5800.0, 5400.0, 5000.0] # a board's time, by level, divided by tempo()
const CHORD_MS := 150.0 # a second arrow this soon after the first makes a diagonal
const NEXT_MS := 600.0 # between a board and the next
const DIRS8 := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
static var _memo := {}


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "flags": [], "got": [], "moves": 0, "budget": 0, "fewest": 0, "pending": Vector2i.ZERO,
		"pending_at": -1e9, "phase": "play", "from": run.t0, "ended_at": -1e9, "result": "", "trail": [], "moved_at": -1e9, "from_cell": Vector2i.ZERO,
		"got_at": -1e9, "missed_at": -1e9}
	_lay(run, run.t0)


## Where a slide from `at` along `d` ends, and the squares it passes (the end's included); the same square when it cannot go.
static func slide(at: Vector2i, d: Vector2i) -> Array:
	var c: Vector2i = at
	var passed := []
	while Dodge.in_box(c.x + d.x, c.y + d.y):
		c += d
		passed.append(c)
	return [c, passed]


## The fewest slides that touch every flag from `at` having touched `got` (a bit mask), and the first of them, as [moves, direction].
static func solve(flags: Array, at: Vector2i, got: int) -> Array:
	var all: int = (1 << flags.size()) - 1
	if got == all:
		return [0, Vector2i.ZERO]
	var id := "%s|%d|%d" % [str(flags), Dodge.index(at.x, at.y), got]
	if _memo.has(id):
		return _memo[id]
	var seen := {Dodge.index(at.x, at.y) * 64 + got: true}
	var queue := [[at, got, 0, Vector2i.ZERO]]
	var found := [-1, Vector2i.ZERO]
	while not queue.is_empty() and found[0] < 0:
		var s: Array = queue.pop_front()
		for d in DIRS8:
			var sl: Array = slide(s[0], d)
			if sl[0] == s[0]:
				continue
			var mask: int = s[1]
			for c in sl[1]:
				var i: int = flags.find(c)
				if i >= 0:
					mask |= 1 << i
			var first: Vector2i = s[3] if s[2] > 0 else d
			if mask == all:
				found = [s[2] + 1, first]
				break
			var k: int = Dodge.index(sl[0].x, sl[0].y) * 64 + mask
			if not seen.has(k):
				seen[k] = true
				queue.append([sl[0], mask, s[2] + 1, first])
	_memo[id] = found
	return found


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = FLAGS[run.level - 1]
	for tries in 200:
		var cells := []
		while cells.size() < n + 1:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if not cells.has(c):
				cells.append(c)
		var at: Vector2i = cells.pop_back()
		var fewest: int = solve(cells, at, 0)[0]
		if fewest < LEAST_MOVES[run.level - 1] or fewest > MOST_MOVES[run.level - 1]:
			continue
		mem.flags = cells
		mem.fewest = fewest
		mem.budget = fewest + SPARE[run.level - 1]
		mem.got = []
		mem.moves = 0
		mem.pending = Vector2i.ZERO
		mem.trail = [at]
		mem.phase = "play"
		mem.from = t
		mem.from_cell = at
		run.soul = at
		return
	push_error("grandtour: no board found")


static func mask_of(run) -> int:
	var mask := 0
	for i in run.mem.flags.size():
		if run.mem.got.has(run.mem.flags[i]):
			mask |= 1 << i
	return mask


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.phase == "gap":
		if t - float(mem.ended_at) >= NEXT_MS:
			_lay(run, t)
		return
	if mem.pending != Vector2i.ZERO and t - float(mem.pending_at) >= CHORD_MS:
		var d: Vector2i = mem.pending
		mem.pending = Vector2i.ZERO
		_go(run, d, t, events)
	if mem.phase == "play" and t - float(mem.from) >= ROUND_MS[run.level - 1] / run.tempo():
		_fail(run, t, events)


static func _fail(run, t: float, events) -> void:
	var mem: Dictionary = run.mem
	mem.phase = "gap"
	mem.ended_at = t
	mem.result = "missed"
	mem.missed_at = t
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true


## A slide along `d` now: the flags it passes are touched; all of them touched is done, and a slide too many is a miss.
static func _go(run, d: Vector2i, t: float, events) -> void:
	var mem: Dictionary = run.mem
	if mem.phase != "play":
		return
	var sl: Array = slide(run.soul, d)
	if sl[0] == run.soul:
		run.tell({"type": "sound", "name": "bump"})
		return
	mem.from_cell = run.soul
	mem.moved_at = t
	run.soul = sl[0]
	mem.trail.append(sl[0])
	mem.moves += 1
	for c in sl[1]:
		if mem.flags.has(c) and not mem.got.has(c):
			mem.got.append(c)
			mem.got_at = t
	if mem.got.size() >= mem.flags.size():
		mem.phase = "gap"
		mem.ended_at = t
		mem.result = "done"
		run.win(events, 2, "good")
	elif mem.moves >= mem.budget:
		_fail(run, t, events)
	else:
		run.tell({"type": "sound", "name": "tick"})


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return true
	var p: Vector2i = mem.pending
	if p != Vector2i.ZERO and p.x * d.x + p.y * d.y == 0 and d != p:
		mem.pending = Vector2i.ZERO
		_go(run, p + d, t, null)
		return true
	if p != Vector2i.ZERO:
		mem.pending = Vector2i.ZERO
		_go(run, p, t, null)
		if mem.phase != "play":
			return true
	mem.pending = d
	mem.pending_at = t
	return true
