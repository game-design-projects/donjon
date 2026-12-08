## Burrows (the adder's game, docs/MONSTER_GAMES.md): nine snake holes in three rows of three, a square apart (you walk the lanes
## between), some open and some shut. Step onto a burrow to stamp it: it and the ones beside it (above, below, left and right)
## flip, open to shut and shut to open. Shut them all: something done right, and another set is dug. A set not shut in time and
## the snakes strike (a hit); the third time ends it. Each set can be shut by stamping just the right burrows, each once. A
## higher level has more to stamp, and less time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const STAMPS := [2, 2, 3, 3, 4] # burrows the set needs stamped, by level
const BASE_MS := [1200.0, 1200.0, 1300.0, 1400.0, 1400.0] # time for a set: this and PER_MS for each stamp, by level, divided by tempo()
const PER_MS := [1000.0, 1000.0, 1000.0, 950.0, 900.0]
const LEAST_MS := 2400.0
const REST_MS := 500.0
const STRUCK_MOST := 3

static var _solve := {} # board (nine bits) -> the burrows to stamp (nine bits)


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 6)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "board": 0, "from": run.t0, "by": run.t0, "pending": false, "rest_until": run.t0 + 150.0, "done_at": -1e9,
		"struck_at": -1e9, "struck": 0, "stamped": {}}
	run.mem.pending = true # the first set is dug in a moment


## The burrow at square `c`, as a bit 0 to 8 (row by row), or -1.
static func burrow_at(c: Vector2i) -> int:
	if c.x % 2 == 1 and c.y % 2 == 1 and c.x <= 5 and c.y <= 5:
		return (c.y / 2) * 3 + c.x / 2
	return -1


static func square_of(b: int) -> Vector2i:
	return Vector2i((b % 3) * 2 + 1, (b / 3) * 2 + 1)


## The burrows a stamp on `b` flips, as bits.
static func flips(b: int) -> int:
	var bits := 1 << b
	var c: int = b % 3
	var r: int = b / 3
	if c > 0:
		bits |= 1 << (b - 1)
	if c < 2:
		bits |= 1 << (b + 1)
	if r > 0:
		bits |= 1 << (b - 3)
	if r < 2:
		bits |= 1 << (b + 3)
	return bits


## Which burrows to stamp to shut `board`, as bits (every board has exactly one way).
static func solution(board: int) -> int:
	if _solve.is_empty():
		for set in 512:
			var out := 0
			for b in 9:
				if set & (1 << b):
					out ^= flips(b)
			_solve[out] = set
	return _solve.get(board, 0)


static func limit_ms(run) -> float:
	return maxf(LEAST_MS, (BASE_MS[run.level - 1] + STAMPS[run.level - 1] * PER_MS[run.level - 1]) / run.tempo())


static func _dig(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var set := 0
	var picked := 0
	while picked < STAMPS[run.level - 1]:
		var b: int = mem.rng.int_range(0, 8)
		if not set & (1 << b):
			set |= 1 << b
			picked += 1
	var board := 0
	for b in 9:
		if set & (1 << b):
			board ^= flips(b)
	mem.board = board
	mem.from = t
	mem.by = t + limit_ms(run)
	mem.pending = false


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.pending:
		if t >= mem.rest_until:
			if t + limit_ms(run) * 0.5 > run.end_t:
				return
			_dig(run, t)
		return
	if t >= mem.by:
		mem.struck_at = t
		mem.struck += 1
		mem.pending = true
		mem.rest_until = t + REST_MS
		run.hurt(t, events)
		if mem.struck >= STRUCK_MOST:
			run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	var was: Vector2i = run.soul
	run.move(d.x, d.y, t)
	if run.soul == was or not mem.has("board") or mem.pending:
		return true
	var b := burrow_at(run.soul)
	if b >= 0:
		mem.board ^= flips(b)
		mem.stamped[b] = t
		run.tell({"type": "sound", "name": "tick"})
		if mem.board == 0:
			mem.done_at = t
			mem.pending = true
			mem.rest_until = t + REST_MS
			run.win(null, 2, "good")
	return true
