## Stamp (the crusher's third): a stamp turns over you, a plank through a point beside you that turns an eighth of a turn at a
## time: flat, slanted, upright. The turning ghosts hurt nobody. Then it slams, a plank three squares wide, in the next
## position round, so work out where it will come down and be out of it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before the slam (Kit.squeeze_gap)
const SQUEEZE_MS := 350.0
const LEAD_MS := 450.0
const TURN_MS := 400.0 # an eighth of a turn
const GHOSTS := 1
const SLAM_WARN_MS := 800.0
const HIT_MS := 320.0
const REST_MS := 500.0
## the plank's four positions, an eighth of a turn apart
const ANGLES := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1)]


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var pivot := Vector2i(clampi(run.soul.x + rng.int_range(-1, 1), 1, Dodge.COLS - 2), clampi(run.soul.y + rng.int_range(-1, 1), 1, Dodge.ROWS - 2))
	var turn := Kit.ms(run, TURN_MS, 300.0)
	var lead := Kit.warn(run, LEAD_MS, 1)
	var first: int = rng.int_range(0, 3)
	var slam_warn := Kit.warn(run, SLAM_WARN_MS, 3)
	var slam := t + lead + GHOSTS * turn
	slam = maxf(slam, t + slam_warn)
	var shows := maxf(turn * 0.55, 360.0)
	for i in GHOSTS:
		var cells := _plank(pivot, ANGLES[(first + i) % 4], 0)
		var k := Dodge.index(pivot.x, pivot.y)
		Kit.land(run, t, t + lead + i * turn, cells, turn * 0.55, "wall", {"demo": true, "shows": shows, "at": k, "mark": "gear", "mark_warn": true})
	var along: Vector2i = ANGLES[(first + GHOSTS) % 4]
	var core := _plank(pivot, along, 0)
	var edges := _plank(pivot, along, 1).filter(func(k): return not core.has(k))
	Kit.land(run, t, slam, core, HIT_MS, "wall", {"shows": slam_warn})
	Kit.land(run, t, slam, edges, HIT_MS, "wall")
	if Kit.speed(run) >= HOT:
		Kit.hold(run, t, edges, slam - Kit.squeeze_gap(run, SQUEEZE_MS), "wall", 160.0) # the plank's edges show only a moment before: the middle line is no guide to how wide it is
	run.mem.next = slam + HIT_MS + Kit.ms(run, REST_MS, 300.0)
	print_verbose("stamp: pivot %s, turning from %s, slams in %.0f ms" % [pivot, ANGLES[first], slam - t])


## The squares of a plank through `pivot` along `along`, `wide` squares each side of its line (across the box's other axis).
static func _plank(pivot: Vector2i, along: Vector2i, wide: int) -> Array:
	var seen := {}
	for k in range(-Dodge.COLS, Dodge.COLS + 1):
		for w in range(-wide, wide + 1):
			var c: Vector2i = pivot + along * k + (Vector2i(0, w) if along.y == 0 else Vector2i(w, 0))
			if Dodge.in_box(c.x, c.y):
				seen[Dodge.index(c.x, c.y)] = true
	return seen.keys()
