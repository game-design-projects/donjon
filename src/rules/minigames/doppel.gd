## Doppelganger (the hypnocoil's trump): your double stands across the box and does what you do the other way: you step right, it
## steps left. Where it will be shows a moment before it gets there, and its square and the four round it hurt. Goo drops on you to
## make you move, and each move you make moves it. Dodge the goo without stepping into your double.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const WARN_MS := 540.0 # how long before it gets there its next square shows
const DROP_MS := 1300.0
const DROP_WARN_MS := 780.0
const DROP_HIT_MS := 250.0
const STAYS_MS := 60000.0


static func begin(run, rng: Rng) -> void:
	var corners := [Vector2i(0, 0), Vector2i(6, 0), Vector2i(0, 6), Vector2i(6, 6)].filter(func(c): return Kit.reach(c, run.soul) >= 3)
	var at: Vector2i = rng.pick(corners)
	run.mem = {"at": at, "now": run.t0, "last": null, "drop": run.t0 + 500.0}
	_plant(run, run.t0, at)


## The double comes to `at`: its squares warn from `now` and hurt until it moves on.
static func _plant(run, now: float, at: Vector2i) -> void:
	var before: int = run.hazards.size()
	var was: bool = run._spawning
	run._spawning = true # a step before the first harmless wave has ended is part of it
	var warn := Kit.warn(run, WARN_MS, 2)
	Kit.land(run, now, now + warn, Kit.plus(at), STAYS_MS, "bolt", {"at": Dodge.index(at.x, at.y), "mark": "eye", "mark_warn": true})
	run._spawning = was
	var old = run.mem.last
	if old != null:
		old.end = maxf(old.hit + 1.0, now + warn)
	run.mem.last = run.hazards[-1] if run.hazards.size() > before else old


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	run.mem.now = t
	if t < run.mem.drop:
		return
	run.mem.drop = t + Kit.ms(run, DROP_MS, 800.0)
	var left := clampi(run.soul.x - rng.int_range(0, 1), 0, Dodge.COLS - 2)
	var top := clampi(run.soul.y - rng.int_range(0, 1), 0, Dodge.ROWS - 2)
	var cells := []
	for dr in 2:
		for dc in 2:
			cells.append(Dodge.index(left + dc, top + dr))
	Kit.land(run, t, t + Kit.warn(run, DROP_WARN_MS, 2), cells, DROP_HIT_MS, "goo", {"at": Dodge.index(left, top)})


static func key(run, d: Vector2i, t: float) -> bool:
	var c: Vector2i = run.soul + d
	if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)):
		return true
	if t >= 0.0:
		run._close_call(Dodge.index(run.soul.x, run.soul.y), Dodge.index(c.x, c.y), t)
	run.soul = c
	var to: Vector2i = run.mem.at - d
	to = Vector2i(clampi(to.x, 0, Dodge.COLS - 1), clampi(to.y, 0, Dodge.ROWS - 1))
	if to != run.mem.at:
		run.mem.at = to
		_plant(run, t if t >= 0.0 else float(run.mem.now), to)
	return true
