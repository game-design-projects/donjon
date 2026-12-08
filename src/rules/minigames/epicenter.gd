## Epicenter (the quakestone's game, docs/MONSTER_GAMES.md): it stomps somewhere in the box and rings run out over the floor from
## that square, unseen. Four stones stand about the box's edge and each shakes when the ring reaches it: the nearer the stomp, the
## sooner. When the last has shaken you have a moment to stand where it began (a square, or the ones beside it): there, something
## done right; anywhere else, a hit, and the square is shown. The third miss ends it. A higher level has stones that are not in the
## corners, less time to get there and a narrower margin.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8600.0
const SPEED := [7.0, 7.0, 7.5, 7.5, 8.0] # squares a second the ring runs at, by level
const BASE_MS := 250.0 # before the first stone shakes
const RESPOND_MS := [1000.0, 950.0, 900.0, 850.0, 800.0] # after the last stone shakes, by level, divided by tempo()
const RESPOND_LEAST_MS := 650.0
const REVEAL_MS := 400.0
const SHAKE_MS := 350.0
const MISSES := 3
const START := Vector2i(3, 3)
const CORNERS := [Vector2i(0, 0), Vector2i(6, 0), Vector2i(6, 6), Vector2i(0, 6)]


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = START
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 200.0, "stones": [], "arr": [], "source": START, "judge_at": 0.0,
		"began": -1e9, "round": 0, "good": false, "result_at": -1e9, "misses": 0, "at": Vector2i.ZERO}


static func respond_ms(run) -> float:
	return maxf(RESPOND_LEAST_MS, RESPOND_MS[run.level - 1] / run.tempo())


## Whether `at` is close enough to `source` to count: the square and its eight neighbours at the first two levels, the four beside it after.
static func near(run, at: Vector2i, source: Vector2i) -> bool:
	var d: Vector2i = (at - source).abs()
	if run.level <= 2:
		return maxi(d.x, d.y) <= 1
	return d.x + d.y <= 1


## When the ring from `source` reaches each of `stones`, from the stomp (ms).
static func times(stones: Array, source: Vector2i, speed: float) -> Array:
	var out := []
	for s in stones:
		out.append(Vector2(s - source).length() / speed * 1000.0)
	return out


## The square that best fits the order and spacing of the shakes seen (their times, `arr`): what a person works out by eye.
static func locate(stones: Array, arr: Array, speed: float) -> Vector2i:
	var best := START
	var best_e := INF
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		var d: Array = times(stones, c, speed)
		var e := 0.0
		for i in stones.size():
			var diff: float = (float(arr[i]) - float(arr[0])) - (float(d[i]) - float(d[0]))
			e += diff * diff
		if e < best_e:
			best_e = e
			best = c
	return best


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	var speed: float = SPEED[run.level - 1]
	for tries in 60:
		var stones := []
		if run.level <= 2:
			stones = CORNERS.duplicate()
		else:
			stones = [Vector2i(rng.int_range(1, 5), 0), Vector2i(6, rng.int_range(1, 5)), Vector2i(rng.int_range(1, 5), 6), Vector2i(0, rng.int_range(1, 5))]
		var s := Vector2i(rng.int_range(1, 5), rng.int_range(1, 5))
		if maxi(absi(s.x - START.x), absi(s.y - START.y)) < 2 or stones.has(s):
			continue
		var d: Array = times(stones, s, speed)
		var guess := locate(stones, d, speed)
		if guess != s and not near(run, guess, s):
			continue
		mem.stones = stones
		mem.source = s
		var arr := []
		for x in d:
			arr.append(t + BASE_MS + float(x))
		mem.arr = arr
		break
	var last := 0.0
	for a in mem.arr:
		last = maxf(last, float(a))
	mem.began = t
	mem.judge_at = last + respond_ms(run)
	mem.round = int(mem.round) + 1
	mem.phase = "quake"
	run.soul = START


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	match mem.phase:
		"rest":
			if t < mem.next:
				return
			if t + 2200.0 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"quake":
			if t >= mem.judge_at:
				mem.at = run.soul
				mem.good = near(run, run.soul, mem.source)
				mem.result_at = t
				if mem.good:
					run.win(events, 2, "good")
				else:
					mem.misses = int(mem.misses) + 1
					run.hurt(t, events)
					if mem.misses >= MISSES:
						run.finish(t)
				mem.phase = "reveal"
		"reveal":
			if t >= float(mem.result_at) + REVEAL_MS:
				mem.phase = "rest"
				mem.next = t
