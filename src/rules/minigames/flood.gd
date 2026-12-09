## Goo flood (the slime's trump): goo rises from one side of the box a row a step, four rows deep, holds a moment, then drains all
## at once as it starts rising from the other side. Each row shows a step before it floods. Drops fall on you in the dry part, so
## you can't wait it out in one square; the squares round you are wet until the last moment before one falls.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 460.0 # a row a step
const DEPTH := 4 # how many rows it rises
const HOLD := 1 # steps it holds at its height
const DROP_MS := 3200.0
const DROP_GAP_MS := Vector2(70.0, 120.0) # how long before a drop lands the squares round you clear (Kit.squeeze)
const DROP_HIT_MS := 260.0
const SIDES := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)] # where it rises from: below, above, the right, the left


static func begin(run, rng: Rng) -> void:
	var first: int = rng.int_range(0, 3)
	run.mem = {"queue": [], "wave_t": run.t0 + 100.0 + 400.0 * rng.real(), "side": first, "next_drop": run.t0 + 900.0 + 700.0 * rng.real()}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 300.0)
	if t >= run.mem.wave_t:
		_wave(run, run.mem.wave_t, step)
		run.mem.wave_t += step * (DEPTH + HOLD)
		run.mem.side = _opposite(run.mem.side) if rng.chance(0.6) else (run.mem.side + 2) % 4
	Kit.flush(run, t)
	if t >= run.mem.next_drop:
		run.mem.next_drop = t + Kit.ms(run, DROP_MS, 900.0) * (0.75 + 0.5 * rng.real())
		var k := Dodge.index(run.soul.x, run.soul.y)
		var gap := Kit.squeeze_gap(run, DROP_GAP_MS.x + (DROP_GAP_MS.y - DROP_GAP_MS.x) * rng.real())
		var hit := Kit.squeeze_at(t, gap)
		var clear := not Kit.busy(run, k, t, hit + DROP_HIT_MS)
		for d in Kit.DIRS:
			var n: Vector2i = run.soul + d
			if Dodge.in_box(n.x, n.y) and Kit.busy(run, Dodge.index(n.x, n.y), t, hit + DROP_HIT_MS):
				clear = false # the flood is on a square you'd step to: let it be, the drop is for the dry part
		if clear:
			Kit.squeeze(run, t, hit, [k], DROP_HIT_MS, "goo", gap, 160.0, {"at": k})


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
