## Charm (the snake's game, docs/MONSTER_GAMES.md): the snake rises from a basket and sways, its head drifting from side to side
## over the box. You walk the floor with a flute: keep under its head and the charm fills; it sleeps when the charm is full
## (something done right), and wakes again for another go. Away from it the charm drains, and empty, it strikes (a hit, and the
## charm starts again, nearly full); the third strike ends it. A higher level sways quicker and turns more often, and drains the charm faster.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROW := 6
const LASTS_MS := 8000.0
const SWAY := [1.3, 1.6, 1.9, 2.2, 2.5] # how fast the head drifts, squares a second, by level, times tempo()
const TURN_MS := [1500.0, 1300.0, 1100.0, 950.0, 800.0] # it changes its mind about where to go this often, by level
const FILL_MS := 1300.0 # under it this long fills the charm
const DRAIN_MS := [1500.0, 1350.0, 1200.0, 1050.0, 950.0] # away from it this long empties it, by level
const NEAR := 0.6 # squares: under it means this near its head, across
const SLEEP_MS := 700.0
const STRIKES := 3 # the third strike ends it


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, ROW)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "x": 3.0, "goal": 3.0, "turn_at": run.t0, "charm": 0.5, "last": run.t0,
		"slept_at": -1e9, "struck_at": -1e9}


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var dt: float = t - float(mem.last)
	mem.last = t
	if t - float(mem.slept_at) < SLEEP_MS:
		return
	if t >= mem.turn_at:
		mem.turn_at = t + TURN_MS[run.level - 1] / run.tempo()
		mem.goal = mem.rng.real() * (Dodge.COLS - 1)
	var speed: float = SWAY[run.level - 1] * run.tempo()
	mem.x = move_toward(float(mem.x), float(mem.goal), speed * dt / 1000.0)
	if absf(float(run.soul.x) - float(mem.x)) <= NEAR:
		mem.charm = minf(1.0, float(mem.charm) + dt / FILL_MS)
		if mem.charm >= 1.0:
			mem.slept_at = t
			mem.charm = 0.3
			run.win(events, 1, "good")
	else:
		mem.charm = maxf(0.0, float(mem.charm) - dt / DRAIN_MS[run.level - 1])
		if mem.charm <= 0.0:
			mem.struck_at = t
			mem.charm = 0.8
			mem.strikes = int(mem.get("strikes", 0)) + 1
			run.hurt(t, events)
			if mem.strikes >= STRIKES:
				run.finish(t) # it has had enough of you


static func key(run, d: Vector2i, t: float) -> bool:
	if d.x != 0:
		run.move(d.x, 0, t)
	return true
