## Beachcomb (the tide's game, docs/MONSTER_GAMES.md): the sea comes in from the right and goes out again, over and over, and
## shells lie on the sand it leaves. You start on the dry strip at the left. Step onto a shell to pick it up; take what you
## carry back onto the strip and it is kept (something done right, a shell at a time). The sea takes what you carry and throws
## you back on the strip if it reaches your square (a hit), and you may not wade into it. A higher level has the sea out for
## less time, shells further down the beach and more kept than that to ask for.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const SHELLS := [4, 4, 5, 5, 6] # lying on the beach at a time, by level
const FARTHEST := [4, 4, 5, 6, 6] # the furthest column one lies in, by level
const NEEDS := [2, 2, 3, 3, 3]
const PERIOD_MS := [6400.0, 6200.0, 6000.0, 5800.0, 5600.0] # one tide in and out, by level, divided by tempo()
const PERIOD_LEAST_MS := 3200.0
const MID := 4.0 # the sea's edge starts half way out, and swings this far each way
const SWING := 3.0


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = NEEDS[run.level - 1]
	run.lasts(LASTS_MS)
	print_verbose("beachcomb: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.soul = Vector2i(0, 3)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "shells": [], "carry": 0, "cycle": 0, "swept_at": -1e9, "swept": Vector2i(-1, -1),
		"kept_at": -1e9, "owed": false, "charged": false, "picked": []}
	_scatter(run)


static func period_ms(run) -> float:
	return maxf(PERIOD_LEAST_MS, PERIOD_MS[run.level - 1] / run.tempo())


## Where the sea's edge is, in columns from the left: squares from there to the right are under water.
static func front(run, t: float) -> float:
	return MID + SWING * sin(TAU * (t - run.t0) / period_ms(run))


static func wet(run, c: int, t: float) -> bool:
	return c >= 1 and float(c) >= front(run, t)


## How long until column `c` is under water: 0 if it is, INF when it won't be soon.
static func wet_in(run, c: int, t: float) -> float:
	var dt := 0.0
	while dt <= 3200.0:
		if wet(run, c, t + dt):
			return dt
		dt += 40.0
	return INF


static func _scatter(run) -> void:
	var mem: Dictionary = run.mem
	var shells: Array = mem.shells
	var tries := 0
	while shells.size() < SHELLS[run.level - 1] and tries < 200:
		tries += 1
		var c := Vector2i(mem.rng.int_range(1, FARTHEST[run.level - 1]), mem.rng.int_range(0, 6))
		if not shells.has(c) and c != run.soul:
			shells.append(c)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	var cycle: int = int(floor((t - run.t0) / period_ms(run) + 0.25))
	if cycle != mem.cycle: # the sea is all the way in: the next tide leaves new shells
		mem.cycle = cycle
		_scatter(run)
	if wet(run, run.soul.x, t):
		_sweep(run, t, events)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func _sweep(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.swept_at = t
	mem.swept = run.soul
	mem.carry = 0
	run.soul = Vector2i(0, run.soul.y)
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a key's wade lands with the next update


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("shells"):
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	if wet(run, to.x, t):
		_sweep(run, t)
		return true
	var i: int = mem.shells.find(to)
	if i >= 0:
		mem.shells.remove_at(i)
		mem.carry += 1
		run.tell({"type": "sound", "name": "tick"})
	elif to.x == 0 and mem.carry > 0:
		mem.kept_at = t
		for k in mem.carry:
			run.win(null, 5, "good")
		mem.carry = 0
	return true
