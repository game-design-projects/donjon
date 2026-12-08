## Ricochet (the bandit's game, docs/MONSTER_GAMES.md): you walk the bottom row with a knife. Up throws it up and to the right,
## down throws it up and to the left; it flies a square at a time on the slant and bounces off the box's sides, and a crate
## stops it. Hit the coin purse up there (something done right) and another hangs somewhere else; from level 2 the crates
## stand where a straight throw would go, so the throw that lands is a bank off a side. A throw that misses, from level 3,
## brings a knife back at you (a hit). The time ends with fewer purses than asked: a hit. A higher level asks more, and
## the knife flies quicker.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROW := 6
const LASTS_MS := 8500.0
const NEEDS := [2, 2, 3, 3, 3]
const CRATES := [0, 2, 3, 3, 4]
const STEP_MS := [80.0, 75.0, 70.0, 60.0, 55.0] # a square of the knife's flight, by level
const MISS_HURTS_FROM := 3
const REST_MS := 350.0 # after a throw lands, before the next can go


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = NEEDS[run.level - 1]
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, ROW)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "purse": Vector2i(-1, -1), "crates": {}, "knife": [], "thrown_at": -1e9,
		"lands": INF, "hit": false, "hit_at": -1e9, "missed_at": -1e9, "charged": false}
	_hang(run)


## A new purse and crates, laid so that at least one throw hits it.
static func _hang(run) -> void:
	var mem: Dictionary = run.mem
	for tries in 60:
		var purse := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 3))
		var crates := {}
		for i in CRATES[run.level - 1]:
			crates[Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(1, 4))] = true
		crates.erase(purse)
		var hits := 0
		for c in Dodge.COLS:
			for way in [1, -1]:
				if path(Vector2i(c, ROW), way, crates).back() == purse:
					hits += 1
		if hits > 0:
			mem.purse = purse
			mem.crates = crates
			return
	mem.purse = Vector2i(3, 2)
	mem.crates = {}


## The squares a knife thrown from `from` on the slant `way` (1 right, -1 left) flies over, in order: it ends on a crate (not
## entering it), off the top, or on the purse.
static func path(from: Vector2i, way: int, crates: Dictionary, purse := Vector2i(-1, -1)) -> Array:
	var out := []
	var c := from
	var dx := way
	for i in 30:
		var nx := c.x + dx
		if nx < 0 or nx >= Dodge.COLS:
			dx = -dx
			nx = c.x + dx
		var n := Vector2i(nx, c.y - 1)
		if n.y < 0 or crates.has(n):
			break
		out.append(n)
		c = n
	return out


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if t >= mem.lands:
		mem.lands = INF
		if mem.hit:
			mem.hit_at = t
			run.win(events, 3, "good")
			_hang(run)
		else:
			mem.missed_at = t
			if run.level >= MISS_HURTS_FROM:
				run.hurt(t, events)
			else:
				events.append({"type": "sound", "name": "bump"})
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


## Left and right walk; up throws to the right, down to the left.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("purse"):
		return true
	if d.x != 0:
		run.move(d.x, 0, t)
		return true
	if mem.lands < INF or t - float(mem.thrown_at) < REST_MS:
		return true
	var way: int = 1 if d.y < 0 else -1
	var flight := path(run.soul, way, mem.crates)
	var at := flight.find(mem.purse)
	if at >= 0:
		flight = flight.slice(0, at + 1)
	mem.knife = flight
	mem.thrown_at = t
	mem.step = STEP_MS[run.level - 1]
	mem.lands = t + maxf(1, flight.size()) * float(mem.step)
	mem.hit = at >= 0
	run.tell({"type": "sound", "name": "slash"})
	return true
