## Barrage (the golem's trump): a fist comes down every beat, and it lands where you will be if you keep on going the way you are
## going: a few squares ahead of your last step. Stand still and it lands on you. So go one way and then another; the fist that is
## coming has always been aimed at a line you have since left.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 780.0
const BEAT_LEAST_MS := 520.0
const WARN_BEATS := 1.0
const HIT_MS := 260.0
const AHEAD := 3 # squares ahead of you it aims, when you are on the move
const MOVING_MS := 700.0 # you are on the move for this long after a step


static func begin(run, _rng: Rng) -> void:
	run.mem = {"last": run.soul, "way": Vector2i.ZERO, "moved": -1e9}


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	if run.soul != run.mem.last:
		var step: Vector2i = run.soul - run.mem.last
		run.mem.way = Vector2i(signi(step.x), signi(step.y))
		run.mem.moved = t
		run.mem.last = run.soul
	var beat := maxf(BEAT_MS / sqrt(Kit.speed(run)), BEAT_LEAST_MS)
	var b := floori((t - run.t0) / beat)
	if b <= run.beat:
		return
	run.beat = b
	run.pulse = t
	events.append({"type": "beat"})
	events.append({"type": "sound", "name": "tick"})
	var aim: Vector2i = run.soul
	if t - run.mem.moved < MOVING_MS:
		aim += run.mem.way * AHEAD
	elif b % 2 == 1:
		return # standing still it is aimed at you every other beat
	var centre := Vector2i(clampi(aim.x, 1, Dodge.COLS - 2), clampi(aim.y, 1, Dodge.ROWS - 2))
	Kit.land(run, t, t + maxf(beat * WARN_BEATS, Kit.warn(run, 0.0, 2)), Kit.square(centre, 1), HIT_MS, "stomp", {"at": Dodge.index(centre.x, centre.y), "mark": "fist", "mark_warn": true})
