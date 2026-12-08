## Frog (the adder's game, docs/MONSTER_GAMES.md): a frog sits somewhere in the box, and you chase it on foot. It hops away from
## you: when you come within two squares of it, it crouches, and if you have not reached it by the time it has made up its mind it
## hops to the square (up to a few away) furthest from you. Step onto it before it hops: caught, something done right, and
## another frog sits somewhere further off. A frog not caught in time is gone (a hit); the third gone ends it. A higher level has a
## frog that makes up its mind quicker, hops further and is sooner gone.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ALERT := 2 # squares (steps) from it at which it crouches
const REACT_MS := [560.0, 500.0, 450.0, 400.0, 370.0] # from crouching to hopping, by level, divided by tempo()
const REACT_LEAST_MS := 260.0
const HOP := [3, 3, 3, 4, 4] # how far a hop goes, in steps, by level
const COOL_MS := 280.0 # after a hop it sits still this long
const HOP_MS := 240.0 # a hop in the air
const GONE_MS := [3800.0, 3500.0, 3300.0, 3100.0, 2900.0] # one frog's time, by level, divided by tempo()
const GONE_LEAST_MS := 2000.0
const NEXT_MS := 700.0
const GONE_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 3)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "frog": Vector2i(-1, -1), "from": Vector2i(-1, -1), "hop_at": -1e9, "alert_at": -1.0, "cool_until": -1e9,
		"born": run.t0, "next": run.t0 + 250.0, "caught_at": -1e9, "caught": Vector2i(-1, -1), "gone_at": -1e9, "gone": Vector2i(-1, -1), "missed": 0}


static func react_ms(run) -> float:
	return maxf(REACT_LEAST_MS, REACT_MS[run.level - 1] / run.tempo())


static func gone_ms(run) -> float:
	return maxf(GONE_LEAST_MS, GONE_MS[run.level - 1] / run.tempo())


static func steps(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## A frog's place: a square four or more steps from you.
static func _sit(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var options := []
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		if steps(c, run.soul) >= 4:
			options.append(c)
	mem.frog = mem.rng.pick(options)
	mem.from = mem.frog
	mem.hop_at = -1e9
	mem.alert_at = -1.0
	mem.cool_until = t + 400.0
	mem.born = t


static func alerted(mem: Dictionary) -> bool:
	return float(mem.alert_at) >= 0.0


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.frog.x < 0:
		if t >= mem.next and t + gone_ms(run) * 0.5 < run.end_t:
			_sit(run, t)
		return
	if run.soul == mem.frog:
		mem.caught_at = t
		mem.caught = mem.frog
		mem.frog = Vector2i(-1, -1)
		mem.alert_at = -1.0
		mem.next = t + NEXT_MS
		run.win(events, 3, "good")
		return
	if t - float(mem.born) >= gone_ms(run):
		mem.gone_at = t
		mem.gone = mem.frog
		mem.frog = Vector2i(-1, -1)
		mem.alert_at = -1.0
		mem.next = t + NEXT_MS
		mem.missed += 1
		run.hurt(t, events)
		if mem.missed >= GONE_MOST:
			run.finish(t)
		return
	if t < mem.cool_until:
		return
	if steps(run.soul, mem.frog) <= ALERT:
		if not alerted(mem):
			mem.alert_at = t
		elif t - float(mem.alert_at) >= react_ms(run):
			_hop(run, t)
	else:
		mem.alert_at = -1.0


## The frog hops to the square within reach that is furthest from you (the same every time for the same board).
static func _hop(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var best := []
	var best_d := -1
	var reach: int = HOP[run.level - 1]
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			if absi(dx) + absi(dy) > reach or (dx == 0 and dy == 0):
				continue
			var c: Vector2i = mem.frog + Vector2i(dx, dy)
			if not Dodge.in_box(c.x, c.y) or c == run.soul:
				continue
			var d := steps(c, run.soul)
			if d > best_d:
				best_d = d
				best = [c]
			elif d == best_d:
				best.append(c)
	if best.is_empty():
		return
	mem.from = mem.frog
	mem.frog = mem.rng.pick(best)
	mem.hop_at = t
	mem.alert_at = -1.0
	mem.cool_until = t + COOL_MS + HOP_MS
