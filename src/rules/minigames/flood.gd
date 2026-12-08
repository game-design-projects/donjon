## Goo flood (the slime's trump): goo rises from one side of the box a row a step, four rows deep, holds a moment, then drains all
## at once as it starts rising from the other side. Each row shows a step before it floods. Drops fall on you in the dry part, so
## you can't wait it out in one square.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 460.0 # a row a step
const DEPTH := 4 # how many rows it rises
const HOLD := 1 # steps it holds at its height
const DROP_MS := 900.0
const DROP_WARN_MS := 760.0
const DROP_HIT_MS := 260.0
const SIDES := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)] # where it rises from: below, above, the right, the left


static func begin(run, rng: Rng) -> void:
	var first: int = rng.int_range(0, 3)
	run.mem = {"queue": [], "wave_t": run.t0 + 200.0, "side": first, "next_drop": run.t0 + 1200.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 300.0)
	if t >= run.mem.wave_t:
		_wave(run, run.mem.wave_t, step)
		run.mem.wave_t += step * (DEPTH + HOLD)
		run.mem.side = _opposite(run.mem.side) if rng.chance(0.6) else (run.mem.side + 2) % 4
	Kit.flush(run, t)
	if t >= run.mem.next_drop:
		run.mem.next_drop = t + Kit.ms(run, DROP_MS, 450.0)
		var k := Dodge.index(run.soul.x, run.soul.y)
		if not Kit.busy(run, k, t, t + Kit.warn(run, DROP_WARN_MS, 1) + DROP_HIT_MS):
			run.add_hazard(t, [k], DROP_WARN_MS / sqrt(Kit.speed(run)), DROP_HIT_MS, "goo", {"at": k})


## A wave from side `side`, starting at `start`: the outermost row floods a step later, the next a step after that, and all of
## them drain together once it has held.
static func _wave(run, start: float, step: float) -> void:
	var from: Vector2i = SIDES[run.mem.side]
	var drain := start + step * (DEPTH + HOLD)
	var warn := Kit.warn(run, 0.0, 1)
	for i in DEPTH:
		var line := _line(from, i)
		var hit := start + step * (i + 1)
		Kit.later(run, hit - maxf(step, warn), hit, line, drain - hit, "goo")


## The `i`th row (or column) in from side `from`.
static func _line(from: Vector2i, i: int) -> Array:
	if from.y == 1:
		return Dodge.row_cells(Dodge.ROWS - 1 - i)
	if from.y == -1:
		return Dodge.row_cells(i)
	if from.x == 1:
		return Dodge.col_cells(Dodge.COLS - 1 - i)
	return Dodge.col_cells(i)


static func _opposite(side: int) -> int:
	return [1, 0, 3, 2][side]
