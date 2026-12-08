## Burrow (the snake's third): it goes under the floor, and a mound of earth moves toward you a square at a time. The mound
## itself is harmless. When it stops, the snake bursts up through the three squares by three round it: that stop is the moment
## to get away. Then it dives again where it came up.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 260.0 # a square underground
const BURST_MS := 720.0 # from its stop to the burst
const HIT_MS := 300.0
const REST_MS := 300.0 # after a burst, before it moves again
const MOST_STEPS := 6 # it stops after this many even if it hasn't reached you
const LEAST_STEPS := 2


static func begin(run, rng: Rng) -> void:
	var corners := [Vector2i(0, 0), Vector2i(6, 0), Vector2i(0, 6), Vector2i(6, 6)].filter(func(c): return Kit.reach(c, run.soul) >= 3)
	run.mem = {"at": rng.pick(corners), "next": run.t0 + 100.0, "steps": 0, "goal": rng.int_range(LEAST_STEPS + 1, MOST_STEPS)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var at: Vector2i = run.mem.at
	var step := Kit.ms(run, STEP_MS, 150.0)
	if at != run.soul and run.mem.steps < run.mem.goal:
		var to := Kit.toward(at, run.soul)
		run.mem.at = to
		run.mem.steps += 1
		run.add_hazard(t, [], 0.0, step, "mound", {"at": Dodge.index(to.x, to.y), "mark": "mound", "mark_warn": true})
		run.mem.next = t + step
		return
	# it stops, and bursts up round where it stopped
	var burst := Kit.warn(run, BURST_MS, 2)
	Kit.land(run, t, t + burst, Kit.square(at, 1), HIT_MS, "rock", {"at": Dodge.index(at.x, at.y), "mark": "head", "mark_warn": true, "dir": Vector2i(0, -1)})
	run.mem.steps = 0
	run.mem.goal = rng.int_range(LEAST_STEPS, MOST_STEPS)
	run.mem.next = t + burst + HIT_MS + Kit.ms(run, REST_MS, 150.0)
