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
const MOST_STEPS := 4 # it stops after this many even if it hasn't reached you
const LEAST_STEPS := 2
const START_DISTANCE := 4 # squares of earth between its first mound and you
const GAP_MS := Vector2(40.0, 105.0) # how long before a burst the squares two steps from you clear (Kit.hold)


static func begin(run, rng: Rng) -> void:
	var starts := []
	for c in Dodge.COLS:
		for r in Dodge.ROWS:
			var p := Vector2i(c, r)
			if absi(p.x - run.soul.x) + absi(p.y - run.soul.y) == START_DISTANCE and Kit.reach(p, run.soul) >= 3:
				starts.append(p)
	if starts.is_empty():
		starts = [Vector2i(0, 0)]
	run.mem = {"at": rng.pick(starts), "next": run.t0 + 100.0 + 280.0 * rng.real(), "steps": 0, "goal": START_DISTANCE}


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
	var cells := Kit.square(at, 1)
	Kit.hold(run, t, cells, t + burst - Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real()), "rock", 160.0)
	Kit.land(run, t, t + burst, cells, HIT_MS, "rock", {"at": Dodge.index(at.x, at.y), "mark": "head", "mark_warn": true, "dir": Vector2i(0, -1)})
	run.mem.steps = 0
	run.mem.goal = rng.int_range(LEAST_STEPS, MOST_STEPS)
	run.mem.next = t + burst + HIT_MS + Kit.ms(run, REST_MS, 150.0) * (0.5 + 1.0 * rng.real())
