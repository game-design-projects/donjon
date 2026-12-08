## Swap three (the gumdrop's game, docs/MONSTER_GAMES.md): a tray of sweets, five by five, each of a shape (round, square,
## three-cornered; a fourth, a diamond, from level 3). You stand on one. An arrow pushes your sweet into the next one's place
## and theirs into yours, if that lines up three or more of a shape; they pop (something done right), the sweets above drop
## into the gap and new ones fall in from the top. A push that lines nothing up only walks you onto that sweet. Too long without
## a pop and the gumdrop loses patience (a hit); the third time ends it. The time ends
## with fewer pops than asked is not played well. A higher level asks more pops.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const N := 5
const LO := 1 # the tray's first column and row in the box
const LASTS_MS := 9000.0
const SHAPES := [3, 3, 4, 4, 4] # by level
const NEEDS := [2, 3, 3, 4, 4]
const POP_MS := 280.0 # popped sweets burst for this long (view)
const SETTLE_MS := 420.0 # after a pop the sweets drop and settle: keys meanwhile do nothing
const PRIZE_EVERY := 3 # every third pop is a prize
const STALE_MS := [3600.0, 3300.0, 3000.0, 2800.0, 2600.0] # this long without a pop and the gumdrop loses patience (a hit), by level, divided by tempo()
const STALE_LEAST_MS := 1900.0


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.taps = true
	run.needs = NEEDS[run.level - 1]
	run.lasts(LASTS_MS)
	run.soul = Vector2i(LO + N / 2, LO + N / 2)
	var mem := {"rng": Rng.new(rng.int_range(1, 1 << 30)), "tray": [], "popped": [], "popped_at": -1e9, "charged": false, "stale_from": run.t0, "stale_at": -1e9}
	run.mem = mem
	_fill(run)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if t - float(mem.stale_from) >= maxf(STALE_LEAST_MS, STALE_MS[run.level - 1] / run.tempo()):
		mem.stale_from = t
		mem.stale_at = t
		mem.stales = int(mem.get("stales", 0)) + 1
		run.hurt(t, events)
		if mem.stales >= 3:
			run.finish(t) # it has lost patience for good


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("tray") or t - float(mem.popped_at) < SETTLE_MS:
		return true
	var a: Vector2i = run.soul - Vector2i(LO, LO)
	var b: Vector2i = a + d
	if b.x < 0 or b.y < 0 or b.x >= N or b.y >= N:
		run.tell({"type": "sound", "name": "bump"})
		return true
	var tray: Array = mem.tray
	_swap(tray, a, b)
	var lines := matches(tray)
	if lines.is_empty():
		_swap(tray, a, b) # nothing lines up: you only walk onto it
		run.soul += d
		return true
	run.soul += d
	var popped := []
	while not lines.is_empty():
		for k in lines:
			popped.append(k)
			tray[k] = -1
		run.win(null, PRIZE_EVERY, "good")
		_drop(run)
		lines = matches(tray)
	mem.popped = popped
	mem.popped_at = t
	mem.stale_from = t
	if not has_move(tray):
		_fill(run) # nothing left to line up: a fresh tray
	return true


## Every square in a line of three or more of one shape, across or down.
static func matches(tray: Array) -> Array:
	var out := {}
	for r in N:
		for c in N:
			var v: int = tray[r * N + c]
			if v < 0:
				continue
			if c + 2 < N and tray[r * N + c + 1] == v and tray[r * N + c + 2] == v:
				for i in 3:
					out[r * N + c + i] = true
			if r + 2 < N and tray[(r + 1) * N + c] == v and tray[(r + 2) * N + c] == v:
				for i in 3:
					out[(r + i) * N + c] = true
	return out.keys()


## Whether any push lines something up: [square, way] of the first that does, or [].
static func a_move(tray: Array) -> Array:
	for k in N * N:
		var a := Vector2i(k % N, k / N)
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			var b: Vector2i = a + d
			if b.x >= N or b.y >= N:
				continue
			var t2 := tray.duplicate()
			_swap(t2, a, b)
			if not matches(t2).is_empty():
				return [a, d]
	return []


static func has_move(tray: Array) -> bool:
	return not a_move(tray).is_empty()


static func _swap(tray: Array, a: Vector2i, b: Vector2i) -> void:
	var x = tray[a.y * N + a.x]
	tray[a.y * N + a.x] = tray[b.y * N + b.x]
	tray[b.y * N + b.x] = x


## Popped squares fill from above, and new sweets fall in at the top.
static func _drop(run) -> void:
	var tray: Array = run.mem.tray
	for c in N:
		var col := []
		for r in range(N - 1, -1, -1):
			if tray[r * N + c] >= 0:
				col.append(tray[r * N + c])
		while col.size() < N:
			col.append(run.mem.rng.int_range(0, SHAPES[run.level - 1] - 1))
		for i in N:
			tray[(N - 1 - i) * N + c] = col[i]


## A fresh tray with nothing lined up and at least one push that lines something up.
static func _fill(run) -> void:
	var shapes: int = SHAPES[run.level - 1]
	for tries in 50:
		var tray := []
		for k in N * N:
			var v: int = run.mem.rng.int_range(0, shapes - 1)
			for guard in 6:
				var c: int = k % N
				var r: int = k / N
				var left: bool = c >= 2 and tray[k - 1] == v and tray[k - 2] == v
				var up: bool = r >= 2 and tray[k - N] == v and tray[k - 2 * N] == v
				if not left and not up:
					break
				v = (v + 1) % shapes
			tray.append(v)
		if matches(tray).is_empty() and has_move(tray):
			run.mem.tray = tray
			return
	run.mem.tray = [0, 1, 2, 0, 1, 1, 2, 0, 1, 2, 2, 0, 1, 2, 0, 0, 1, 2, 0, 1, 1, 0, 0, 2, 2] # never reached: a tray that has a move
