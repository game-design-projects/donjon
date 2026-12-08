## Squeeze (the crusher's game, docs/MONSTER_GAMES.md): you are soft, and a wall comes at you with a window cut in it: tall and
## thin, or low and wide, or somewhere between. Squash or stretch yourself (left makes you taller and thinner, right lower and wider)
## to match the window by the time the wall reaches you. Through:
## something done right. Too fat or too thin: crushed, a hit. A wall comes after another. The third crush ends it. A higher
## level has more shapes between, and the walls come quicker one after another.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8400.0
const STOPS := 5 # how many shapes there are, from tall and thin (0) to low and wide (4)
const USED := [[0, 2, 4], [0, 1, 3, 4], [0, 1, 2, 3, 4], [0, 1, 2, 3, 4], [0, 1, 2, 3, 4]] # which shapes the walls have, by level
const FLY_MS := [1500.0, 1400.0, 1300.0, 1200.0, 1100.0] # a wall's flight, by level, divided by tempo()
const FLY_LEAST_MS := 750.0
const EVERY_MS := [1050.0, 1000.0, 950.0, 880.0, 820.0] # from one wall to the next, by level, divided by tempo()
const EVERY_LEAST_MS := 520.0
const FIRST_MS := 400.0
const START := 2 # the shape you are in at first
const PASS_MS := 450.0
const MISSES := 3


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 4
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "shape": START, "shape_at": -1e9, "walls": [], "made": 0, "passed": 0, "result": "", "result_at": -1e9,
		"misses": 0, "last": -1, "run_len": 0}
	_extend(run)


static func fly_ms(run) -> float:
	return maxf(FLY_LEAST_MS, FLY_MS[run.level - 1] / run.tempo())


static func every_ms(run) -> float:
	return maxf(EVERY_LEAST_MS, EVERY_MS[run.level - 1] / run.tempo())


## How wide and tall shape `i` is, in squares: it gets wider as it gets lower.
static func size_of(i: int) -> Vector2:
	return Vector2(0.9 + 0.55 * i, 3.0 - 0.55 * i)


static func _extend(run) -> void:
	var mem: Dictionary = run.mem
	var used: Array = USED[run.level - 1]
	while true:
		var launch: float = run.t0 + FIRST_MS + every_ms(run) * float(mem.made)
		if launch + fly_ms(run) > run.t0 + LASTS_MS:
			break
		var shape: int = used[mem.rng.int_range(0, used.size() - 1)]
		if shape == mem.last and mem.run_len >= 2:
			shape = used[(used.find(shape) + 1) % used.size()]
		mem.run_len = (int(mem.run_len) + 1) if shape == mem.last else 1
		mem.last = shape
		mem.walls.append({"shape": shape, "launch": launch, "arrive": launch + fly_ms(run)})
		mem.made = int(mem.made) + 1


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	while int(mem.passed) < mem.walls.size() and t >= float(mem.walls[mem.passed].arrive):
		var w: Dictionary = mem.walls[mem.passed]
		mem.passed = int(mem.passed) + 1
		mem.result_at = float(w.arrive)
		mem.result_shape = w.shape
		if int(mem.shape) == int(w.shape):
			mem.result = "through"
			run.win(events, 3, "good")
		else:
			mem.result = "crushed"
			mem.misses = int(mem.misses) + 1
			run.hurt(t, events)
			if mem.misses >= MISSES:
				run.finish(t)


## Left and right change your shape a step; up and down do nothing.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("shape") or d.x == 0:
		return true
	var to: int = clampi(int(mem.shape) + d.x, 0, STOPS - 1)
	if to != int(mem.shape):
		mem.shape = to
		mem.shape_at = t
		run.tell({"type": "sound", "name": "tick"})
	return true
