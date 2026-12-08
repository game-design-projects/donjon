## Stepping stones (the pebbles' game, docs/MONSTER_GAMES.md): a river of stones, five rows of seven, between a near bank (the foot
## of the box) and a far bank (the top). Some of the stones hold, a way across; the rest sink. The ones that hold are shown
## for a moment, then all the stones look alike. Cross on them: step off a stone that holds onto one that sinks and you fall in
## (a hit) and are back on the near bank, that stone marked sunk for this crossing. The far bank: something done right, and
## another river with another way across is shown. The third fall ends it. A higher level has a longer way, bending more, shown
## for less time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const BENDS := [1, 1, 2, 3, 4] # the way's sideways steps, at the most, by level
const SHOW_MS := [1600.0, 1550.0, 1500.0, 1450.0, 1400.0] # the way shown, by level, divided by tempo()
const SHOW_LEAST_MS := 1100.0
const OVER_MS := 450.0
const FALLEN_MOST := 3
const NEAR := 6 # the near bank's row
const FAR := 0


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "path": [], "set": {}, "sunk": {}, "walked": {}, "show_until": run.t0, "show_from": run.t0, "fallen": 0,
		"fell_at": -1e9, "fell": Vector2i(-1, -1), "over_at": -1e9, "start": 3}
	_lay(run, run.t0)


static func show_ms(run) -> float:
	return maxf(SHOW_LEAST_MS, SHOW_MS[run.level - 1] / run.tempo())


## A new way across: up from a stone in row 5 to one in row 1, a sideways step or two on the way where it bends.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var c: int = mem.rng.int_range(1, 5)
	var path := [Vector2i(c, 5)]
	var bends: int = BENDS[run.level - 1]
	for r in range(5, 0, -1):
		if bends > 0 and mem.rng.chance(0.5):
			var dir: int = 1 if mem.rng.chance(0.5) else -1
			if c + dir < 0 or c + dir > 6:
				dir = -dir
			var n: int = mem.rng.int_range(1, 2 if run.level >= 5 else 1)
			for k in n:
				if c + dir >= 0 and c + dir <= 6 and bends > 0:
					c += dir
					bends -= 1
					path.append(Vector2i(c, r))
		if r > 1:
			path.append(Vector2i(c, r - 1))
	mem.path = path
	mem.set = {}
	for p in path:
		mem.set[p] = true
	mem.sunk = {}
	mem.walked = {}
	mem.start = path[0].x
	mem.show_from = t
	mem.show_until = t + show_ms(run)
	run.soul = Vector2i(mem.start, NEAR)


static func shown(mem: Dictionary, t: float) -> bool:
	return t < float(mem.show_until)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
		if mem.fallen >= FALLEN_MOST:
			run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("path") or shown(mem, t):
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		return true
	if to.y == FAR and run.soul.y == 1:
		mem.over_at = t
		run.win(null, 2, "good")
		_lay(run, t + OVER_MS)
		return true
	if to.y == FAR:
		run.tell({"type": "sound", "name": "bump"}) # the far bank is only reached from the last stone
		return true
	if to.y > FAR and to.y < NEAR and not mem.set.has(to):
		mem.sunk[to] = true
		mem.fell = to
		mem.fell_at = t
		mem.fallen += 1
		mem.owed = true
		run.soul = Vector2i(mem.start, NEAR)
		run.tell({"type": "sound", "name": "bump"})
		return true
	if mem.set.has(to):
		mem.walked[to] = true
	run.move(d.x, d.y, t)
	return true
