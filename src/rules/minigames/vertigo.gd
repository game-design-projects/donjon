## Vertigo (the hypnocoil's second): the keys turn a quarter every beat. The little arrow beside you is where UP goes just now;
## the rest follow round. A goo drop lands where you stand every so often, so you have to read the arrow before you step out.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 900.0
const DROP_BEATS := 1.4 # beats from one drop to the next
const DROP_WARN_MS := 780.0
const QUICK := 0.78 # every other drop comes quicker
const DROP_HIT_MS := 260.0
const UP := Vector2i(0, -1)


static func begin(run, _rng: Rng) -> void:
	run.mem = {"q": 0, "drop": run.t0 + 200.0, "n": 0}
	run.add_hazard(run.t0, [], 100000.0, 1000.0, "compass", {"at": Dodge.index(run.soul.x, run.soul.y), "mark": "compass", "mark_warn": true, "dir": UP})
	run.mem.compass = run.hazards[-1]


static func _beat(run) -> float:
	return Kit.ms(run, BEAT_MS, 560.0)


## A key turned `q` quarter turns round (clockwise on the screen).
static func _turned(d: Vector2i, q: int) -> Vector2i:
	var out := d
	for i in posmod(q, 4):
		out = Vector2i(-out.y, out.x)
	return out


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var b := floori((t - run.t0) / _beat(run))
	if b > run.beat:
		run.beat = b
		run.pulse = t
		events.append({"type": "beat"})
		events.append({"type": "sound", "name": "tick"})
	run.mem.q = posmod(maxi(b, 0), 4)
	var compass: Dictionary = run.mem.compass
	compass.at = Dodge.index(run.soul.x, run.soul.y)
	compass.dir = _turned(UP, run.mem.q)
	if t < run.mem.drop:
		return
	run.mem.drop = t + _beat(run) * DROP_BEATS
	var left := clampi(run.soul.x - rng.int_range(0, 1), 0, Dodge.COLS - 2)
	var top := clampi(run.soul.y - rng.int_range(0, 1), 0, Dodge.ROWS - 2)
	var cells := []
	for dr in 2:
		for dc in 2:
			cells.append(Dodge.index(left + dc, top + dr))
	run.mem.n += 1
	Kit.land(run, t, t + Kit.warn(run, DROP_WARN_MS * (QUICK if run.mem.n % 2 == 0 else 1.0), 2), cells, DROP_HIT_MS, "goo", {"at": Dodge.index(left, top)})


static func key(run, d: Vector2i, t: float) -> bool:
	var q: int = posmod(floori((t - run.t0) / _beat(run)), 4) if t >= 0.0 else run.mem.q
	var c: Vector2i = run.soul + _turned(d, q)
	if Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y)):
		if t >= 0.0:
			run._close_call(Dodge.index(run.soul.x, run.soul.y), Dodge.index(c.x, c.y), t)
		run.soul = c
	return true


## The key to press to go `want`: turned back the other way.
static func unmap(run, want: Vector2i) -> Vector2i:
	return _turned(want, -int(run.mem.q))
