## Midpoint (the twinhead's trump, docs/MONSTER_GAMES.md): its two heads move about the box, and nothing marks the spot half way
## between them: that is where you must stand (within a square or so). Stay on it and a lantern between them fills; full, they
## are charmed to sleep a moment (something done right) and wake to go on. Off it, the lantern runs dry, and dry, they bite (a
## hit, and it starts again nearly full); the third bite ends it. A higher level has them roam quicker, closer together or further
## apart, and asks you to stand closer to the middle.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8600.0
const SPEED := [0.9, 1.05, 1.2, 1.4, 1.6] # how fast the middle drifts, squares a second, by level, times tempo()
const SPREAD_SPEED := 0.7 # how fast the heads open and close, squares a second, times tempo()
const NEAR := [1.05, 0.98, 0.9, 0.8, 0.72] # on the middle: this near it (squares), by level
const FILL_MS := 1150.0
const DRAIN_MS := [1500.0, 1350.0, 1200.0, 1050.0, 950.0] # off it this long empties the lantern, by level
const SLEEP_MS := 650.0
const STRIKES := 3


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 3)
	var r := Rng.new(rng.int_range(1, 1 << 30))
	run.mem = {"rng": r, "m": Vector2(3.0, 3.0), "goal": Vector2(3.0, 3.0), "s": Vector2(1.5, 0.0), "s_goal": Vector2(1.5, 0.0), "charm": 0.5, "last": run.t0,
		"slept_at": -1e9, "struck_at": -1e9, "strikes": 0}
	run.mem.m = Vector2(3.0, 3.0) + Vector2(r.pick([Vector2(1.4, 0.0), Vector2(-1.4, 0.0), Vector2(0.0, 1.4), Vector2(0.0, -1.4)]))
	_aim(run)


## How close counts as on the middle: a slower pace asks for less, a faster one for more.
static func near(run) -> float:
	return NEAR[run.level - 1] * clampf(1.0 / run.tempo(), 0.85, 1.3)


static func _aim(run) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	for tries in 20:
		var g := Vector2(rng.real() * 5.0 + 0.5, rng.real() * 5.0 + 0.5)
		if g.distance_to(Vector2(3.0, 3.0)) >= 1.8 and g.distance_to(mem.m) >= 1.5:
			mem.goal = g
			break
	var len: float = 0.9 + rng.real() * 1.6
	var ang: float = rng.real() * TAU
	mem.s_goal = Vector2(cos(ang), sin(ang)) * len


## The heads: the middle with the spread clamped so that both stay in the box.
static func heads(mem: Dictionary) -> Array:
	var m: Vector2 = mem.m
	var s: Vector2 = mem.s
	var ax: float = minf(m.x, 6.0 - m.x)
	var ay: float = minf(m.y, 6.0 - m.y)
	s = Vector2(clampf(s.x, -ax, ax), clampf(s.y, -ay, ay))
	return [m + s, m - s]


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var dt: float = t - float(mem.last)
	mem.last = t
	if t - float(mem.slept_at) < SLEEP_MS:
		return
	var step: float = SPEED[run.level - 1] * run.tempo() * dt / 1000.0
	mem.m = mem.m.move_toward(mem.goal, step)
	mem.s = mem.s.move_toward(mem.s_goal, SPREAD_SPEED * run.tempo() * dt / 1000.0)
	if mem.m.distance_to(mem.goal) < 0.05:
		_aim(run)
	elif mem.s.distance_to(mem.s_goal) < 0.05:
		mem.s_goal = Vector2(cos(mem.rng.real() * TAU), sin(mem.rng.real() * TAU)) * (0.9 + mem.rng.real() * 1.6)
	var here := Vector2(run.soul)
	if here.distance_to(mem.m) <= near(run):
		mem.charm = minf(1.0, float(mem.charm) + dt / FILL_MS)
		if mem.charm >= 1.0:
			mem.slept_at = t
			mem.charm = 0.3
			run.win(events, 2, "good")
	else:
		mem.charm = maxf(0.0, float(mem.charm) - dt * run.tempo() / DRAIN_MS[run.level - 1])
		if mem.charm <= 0.0:
			mem.struck_at = t
			mem.charm = 0.7
			mem.strikes = int(mem.strikes) + 1
			run.hurt(t, events)
			if mem.strikes >= STRIKES:
				run.finish(t)
