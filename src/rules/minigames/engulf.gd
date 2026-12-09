## Engulf (the slime's second): its whole body, three squares by three, creeps after you a square at a time, the square it will
## take next shown before it gets there. It is slow, so you walk round it; standing still, it swallows you. When it is fierce it
## may step on the diagonal. Now and then it flicks an arm out across you, and the squares you would step to are wet until the
## last moment before it comes.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 640.0 # how long it takes over a square, at speed 1
const WARN_MS := 720.0 # how long before it gets there its next body shows
const FIERCE := 1.3 # from this speed it cuts corners
const ARM_EVERY_MS := 1500.0 # from one arm to the next
const ARM_GAP_MS := Vector2(45.0, 95.0) # how long before it lands the squares to step to clear
const ARM_HIT_MS := 240.0


static func begin(run, rng: Rng) -> void:
	var corners := [Vector2i(1, 1), Vector2i(5, 1), Vector2i(1, 5), Vector2i(5, 5)]
	corners = corners.filter(func(c): return Kit.reach(c, run.soul) >= 3)
	var at: Vector2i = rng.pick(corners) if not corners.is_empty() else Vector2i(1, 1)
	run.mem = {"at": at, "due": run.t0 + Kit.warn(run, WARN_MS, 3), "arm": run.t0 + 900.0}
	print_verbose("engulf: starts at %s" % at)


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t >= run.mem.arm:
		run.mem.arm = t + Kit.ms(run, ARM_EVERY_MS, 700.0) * (0.8 + 0.5 * rng.real())
		_arm(run, t, rng)
	var warn := Kit.warn(run, WARN_MS, 3) # out of a 3x3 is two steps from its middle, three from a corner it is pressed into
	var step := Kit.ms(run, STEP_MS, 260.0)
	while run.mem.due - warn <= t:
		var at: Vector2i = run.mem.at
		var next := _step(at, run.soul, Kit.speed(run) >= FIERCE)
		run.mem.at = next
		Kit.land(run, t, run.mem.due, Kit.square(next, 1), step, "goo", {"at": Dodge.index(next.x, next.y), "mark": "ball", "body": true})
		run.mem.due += step


## Its next middle: a square toward you (a diagonal one when it is fierce), never off the box's inner squares.
static func _step(at: Vector2i, soul: Vector2i, fierce: bool) -> Vector2i:
	var to := Vector2i(clampi(soul.x, 1, Dodge.COLS - 2), clampi(soul.y, 1, Dodge.ROWS - 2))
	if fierce:
		return at + Vector2i(signi(to.x - at.x), signi(to.y - at.y))
	return Kit.toward(at, to)


## An arm across your square, three squares long, along a row or a column.
static func _arm(run, t: float, rng: Rng) -> void:
	var dir: Vector2i = Vector2i(1, 0) if rng.chance(0.5) else Vector2i(0, 1)
	var cells := Kit.cells_of([run.soul - dir, run.soul, run.soul + dir])
	var gap := Kit.squeeze_gap(run, ARM_GAP_MS.x + (ARM_GAP_MS.y - ARM_GAP_MS.x) * rng.real())
	Kit.squeeze(run, t, Kit.squeeze_at(t, gap), cells, ARM_HIT_MS, "goo", gap, 160.0, {"at": Dodge.index(run.soul.x, run.soul.y), "mark": "ball"})
