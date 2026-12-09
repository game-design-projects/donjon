## Breakers (the tide's third): a wave rushes up the box from one wall a line at a time, as far as a foam line, and pulls back the
## way it came, each line lit twice. How far it reaches is what its squares show; there is a gap in it where one line is left dry,
## and beyond the foam is dry too. Get to the gap or past the foam, and don't walk back into what the wave has left.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_MS := 620.0
const STEP_MS := 130.0 # a line of the rush
const TURN_MS := 260.0 # at the foam, before it pulls back
const HIT_STEPS := 1.8
const REST_MS := 350.0
const NEAR_GAP := 0.25 # how often the dry line may be right beside yours


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var side := rng.int_range(0, 3) # the wall it comes from: left, right, top, bottom
	var from_wall: int = [run.soul.x, Dodge.COLS - 1 - run.soul.x, run.soul.y, Dodge.ROWS - 1 - run.soul.y][side]
	var depth := clampi(from_wall + 2 + rng.int_range(0, 1), 3, 5) # it reaches well past you
	var across: int = run.soul.y if side < 2 else run.soul.x
	var gap := rng.int_range(0, 6)
	if not rng.chance(NEAR_GAP):
		while absi(gap - across) < 2: # the dry line is not beside you
			gap = rng.int_range(0, 6)
	var needed := mini(maxi(depth - from_wall, 0), absi(gap - across)) if from_wall < depth else 0 # steps to the dry line or past the foam
	var lead := Kit.warn(run, LEAD_MS, maxi(needed, 1))
	var step := Kit.ms(run, STEP_MS, 75.0)
	var turn := Kit.ms(run, TURN_MS, 160.0)
	for i in depth:
		var cells := []
		for j in 7:
			if j != gap:
				cells.append(_cell(side, i, j))
		var out := t + lead + i * step
		var back := t + lead + (depth - 1) * step + turn + (depth - 1 - i) * step
		Kit.land(run, t, out, cells, step * HIT_STEPS, "wave")
		Kit.land(run, t, back, cells, step * HIT_STEPS, "wave")
	run.mem.next = t + lead + (2 * depth - 2) * step + turn + step * HIT_STEPS + Kit.ms(run, REST_MS, 300.0)


## The square `i` lines in from `side`, `j` along it.
static func _cell(side: int, i: int, j: int) -> int:
	match side:
		0:
			return Dodge.index(i, j)
		1:
			return Dodge.index(Dodge.COLS - 1 - i, j)
		2:
			return Dodge.index(j, i)
	return Dodge.index(j, Dodge.ROWS - 1 - i)
