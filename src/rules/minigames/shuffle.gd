## Shuffle (a mini-game, docs/MONSTER_GAMES.md): a 3x3 picture with one gap, its tiles out of place, and beside it the picture whole.
## You are the gap: step to a neighbouring tile and it slides into the square you left. Every tile back where the picture
## has it: something done right, and the next picture is shuffled. A picture not put right in time is a hit (and a fresh one
## comes); the third ends it. A higher level shuffles further from the picture and gives a little more time for it.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const BOARD := Vector2i(0, 2) # the shuffled picture's top-left square in the box; the whole picture stands 4 columns to its right
const SHOWN := 4
const FAR := [2, 3, 5, 7, 9] # slides from the picture, by level (the fewest it can be put right in)
const TIME_MS := [3600.0, 3800.0, 4200.0, 4500.0, 4800.0] # to put it right, by level, divided by tempo()
const TIME_LEAST_MS := 2200.0
const SHINE_MS := 450.0 # the picture shines this long once it is whole, then the next is shuffled
const MISSES := 3 # pictures let go by that end it
const SOLVED := [1, 2, 3, 4, 5, 6, 7, 8, 0]
const DEEPEST := 12

static var _dist := {} # state text -> slides to the picture
static var _by := [] # slides -> the states that far from it, in the order they were found


static func begin(run, rng: Rng) -> void:
	_table()
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "tiles": SOLVED.duplicate(), "lay_at": run.t0, "solved_at": -1e9, "solved": false,
		"missed_at": -1e9, "misses": 0, "last": ""}
	_lay(run, run.t0)
	print_verbose("shuffle: level %d, %d slides from the picture, %.0f ms" % [run.level, FAR[run.level - 1], time_ms(run)])


static func time_ms(run) -> float:
	return maxf(TIME_LEAST_MS, TIME_MS[run.level - 1] / run.tempo())


## Every state within DEEPEST slides of the picture and how far, found once, from the picture outward.
static func _table() -> void:
	if not _dist.is_empty():
		return
	_by = []
	for i in DEEPEST + 1:
		_by.append([])
	var start := text_of(SOLVED)
	_dist[start] = 0
	_by[0].append(SOLVED.duplicate())
	var queue: Array = [SOLVED.duplicate()]
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		var d: int = _dist[text_of(s)]
		if d >= DEEPEST:
			continue
		for n in neighbours(s):
			var k := text_of(n)
			if not _dist.has(k):
				_dist[k] = d + 1
				_by[d + 1].append(n)
				queue.append(n)


static func text_of(tiles: Array) -> String:
	var out := ""
	for v in tiles:
		out += str(v)
	return out


## The states one slide from `tiles` (the gap steps one square).
static func neighbours(tiles: Array) -> Array:
	var out := []
	var g: int = tiles.find(0)
	var c: int = g % 3
	var r: int = g / 3
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var n: Vector2i = Vector2i(c, r) + d
		if n.x < 0 or n.y < 0 or n.x > 2 or n.y > 2:
			continue
		var next: Array = tiles.duplicate()
		next[g] = next[n.y * 3 + n.x]
		next[n.y * 3 + n.x] = 0
		out.append(next)
	return out


## Slides left to the picture from `tiles`, or -1 when it is further than the table goes.
static func left(tiles: Array) -> int:
	return int(_dist.get(text_of(tiles), -1))


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var pool: Array = _by[FAR[run.level - 1]]
	var pick: Array = pool[mem.rng.int_range(0, pool.size() - 1)]
	if text_of(pick) == mem.last:
		pick = pool[(pool.find(pick) + 1) % pool.size()]
	mem.tiles = pick.duplicate()
	mem.last = text_of(pick)
	mem.lay_at = t
	mem.solved = false
	_seat(run)


## Your square is the gap's.
static func _seat(run) -> void:
	var g: int = run.mem.tiles.find(0)
	run.soul = Vector2i(BOARD.x + g % 3, BOARD.y + g / 3)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.solved:
		if t - float(mem.solved_at) >= SHINE_MS:
			_lay(run, t)
		return
	if t - float(mem.lay_at) >= time_ms(run):
		mem.missed_at = t
		mem.misses += 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t)
			mem.solved = true # nothing more is laid
			mem.solved_at = 1e12
		else:
			_lay(run, t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("tiles") or mem.solved:
		return true
	var g: int = mem.tiles.find(0)
	var to := Vector2i(g % 3, g / 3) + d
	if to.x < 0 or to.y < 0 or to.x > 2 or to.y > 2:
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.tiles[g] = mem.tiles[to.y * 3 + to.x]
	mem.tiles[to.y * 3 + to.x] = 0
	mem.slid = {"tile": mem.tiles[g], "from": to, "to": Vector2i(g % 3, g / 3), "at": t}
	_seat(run)
	run.tell({"type": "sound", "name": "tick"})
	if mem.tiles == SOLVED:
		mem.solved = true
		mem.solved_at = t
		run.win(null, 3, "good")
	return true
