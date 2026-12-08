## Align (the golem's game, docs/MONSTER_GAMES.md): the stone mechanism on its chest is a set of rings one inside another, each
## with a gem set somewhere round it. Up and down pick a ring (out and in); left and right turn it a notch, anticlockwise or
## clockwise. When every gem stands at the top, in line, the mechanism clicks (something done right) and the golem scrambles it
## again. From level 3 the rings are geared: turning one turns the one inside it the other way, and at level 5 the one outside
## it too. A mechanism not set before its time is up jams (a hit); the third ends it.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const RINGS := [2, 2, 3, 3, 4]
const NOTCHES := 6
const GEARED := [0, 0, 1, 1, 2] # 0: rings turn alone; 1: also the next ring in, the other way; 2: and the next ring out too
const MOVES := [[2, 4], [3, 5], [4, 6], [5, 7], [5, 8]] # the fewest and most turns that put it right, by level
const ROUND_MS := [3600.0, 4000.0, 4400.0, 5000.0, 5600.0] # to set it, by level, divided by tempo()
const ROUND_LEAST_MS := 2400.0
const DONE_MS := 400.0
const JAMS := 3

static var _tables := {} # the rings and gearing -> {state: the fewest turns from it to set}


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	print_verbose("align: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "gems": [], "prev": [], "moved": [], "sel": 0, "dist": {}, "from": run.t0, "jams": 0,
		"jam_at": -1e9, "done_at": -1e9, "pending": false, "turn_at": -1e9}
	_scramble(run, run.t0)


static func round_ms(run) -> float:
	return maxf(ROUND_LEAST_MS, ROUND_MS[run.level - 1] / run.tempo())


## The mechanism after turning ring `r` a notch `dir` (+1 clockwise): the gears turn their rings too.
static func turn(gems: Array, r: int, dir: int, geared: int) -> Array:
	var out: Array = gems.duplicate()
	out[r] = posmod(int(out[r]) + dir, NOTCHES)
	if geared >= 1 and r + 1 < out.size():
		out[r + 1] = posmod(int(out[r + 1]) - dir, NOTCHES)
	if geared >= 2 and r - 1 >= 0:
		out[r - 1] = posmod(int(out[r - 1]) - dir, NOTCHES)
	return out


## For every way the gems may stand, the fewest turns that set it (a search outward from set, turns being reversible).
static func table(rings: int, geared: int) -> Dictionary:
	var id := "%d|%d" % [rings, geared]
	if _tables.has(id):
		return _tables[id]
	var solved := []
	for r in rings:
		solved.append(0)
	var dist := {str(solved): 0}
	var queue := [solved]
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		for r in rings:
			for dir in [-1, 1]:
				var n := turn(s, r, dir, geared)
				if not dist.has(str(n)):
					dist[str(n)] = dist[str(s)] + 1
					queue.append(n)
	_tables[id] = dist
	return dist


static func _scramble(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rings: int = RINGS[run.level - 1]
	var geared: int = GEARED[run.level - 1]
	mem.dist = table(rings, geared)
	var span: Array = MOVES[run.level - 1]
	for tries in 200:
		var gems := []
		for r in rings:
			gems.append(0)
		for k in mem.rng.int_range(span[0], span[1] + 2):
			gems = turn(gems, mem.rng.int_range(0, rings - 1), 1 if mem.rng.chance(0.5) else -1, geared)
		var d: int = mem.dist[str(gems)]
		if d >= span[0] and d <= span[1]:
			print_verbose("align: gems %s, %d turns to set" % [str(gems), d])
			mem.gems = gems
			mem.prev = gems.duplicate()
			mem.moved = []
			for r in rings:
				mem.moved.append(-1e9)
			mem.sel = mem.rng.int_range(0, rings - 1)
			mem.from = t
			mem.pending = false
			return


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_scramble(run, t)
		return
	if t - float(mem.from) >= round_ms(run):
		mem.jam_at = t
		mem.jams += 1
		run.hurt(t, events)
		_scramble(run, t)
		if mem.jams >= JAMS:
			run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.gems.is_empty() or mem.pending:
		return true
	if d.y != 0:
		var to: int = clampi(int(mem.sel) + d.y, 0, mem.gems.size() - 1)
		if to == mem.sel:
			run.tell({"type": "sound", "name": "bump"})
		else:
			mem.sel = to
			run.tell({"type": "sound", "name": "tick"})
		return true
	mem.prev = mem.gems.duplicate()
	mem.gems = turn(mem.gems, int(mem.sel), d.x, GEARED[run.level - 1])
	for r in mem.gems.size():
		if mem.gems[r] != mem.prev[r]:
			mem.moved[r] = t
	run.tell({"type": "sound", "name": "tick"})
	if mem.gems.all(func(g): return g == 0):
		mem.pending = true
		mem.done_at = t
		run.win(null, 4, "good")
	return true
