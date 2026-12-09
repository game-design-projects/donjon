## Bubbles (the spitter's third): bubbles rise from the bottom of the box, one square at a time, swaying, and drift toward the
## column you stand in. Where one stops it pops: a ring of light shows round it, then the bubble and the four squares
## diagonally beside it burst. Watch where they rise and don't be under one when it stops.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const RISE_MS := 330.0 # a square up
const EVERY_MS := 470.0 # from one bubble to the next
const POP_WARN_MS := 520.0
const HIT_MS := 260.0
const DRIFT := 0.5 # each rise, the chance it drifts a column toward you
const SWAY := 0.25 # else the chance it sways a column either way
const MOST := 5 # bubbles at a time


static func begin(run, rng: Rng) -> void:
	run.mem = {"bubbles": [], "next": run.t0 + 100.0 + rng.int_range(0, 400)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	var rise := Kit.ms(run, RISE_MS, 220.0)
	if t >= m.next and m.bubbles.size() < MOST:
		m.next = t + Kit.ms(run, EVERY_MS, 520.0) * (0.8 + 0.4 * rng.real())
		var col := clampi(run.soul.x + rng.int_range(-2, 2), 0, Dodge.COLS - 1)
		m.bubbles.append({"at": Vector2i(col, Dodge.ROWS - 1), "due": t, "stop": clampi(run.soul.y + rng.int_range(-1, 1), 1, 4)})
	var keep := []
	for b in m.bubbles:
		if t < b.due:
			keep.append(b)
			continue
		var at: Vector2i = b.at
		if at.y <= b.stop and _pop(run, t, at):
			continue # it popped
		if at.y > b.stop:
			var col := at.x
			if rng.chance(DRIFT) and run.soul.x != at.x:
				col += signi(run.soul.x - at.x)
			elif rng.chance(SWAY):
				col = clampi(col + (1 if rng.chance(0.5) else -1), 0, Dodge.COLS - 1)
			b.at = Vector2i(col, at.y - 1)
		at = b.at
		Kit.land(run, t, t, [], rise, "mark", {"at": Dodge.index(at.x, at.y), "mark": "ball", "mark_warn": true})
		b.due = t + rise
		keep.append(b)
	m.bubbles = keep


## Pops the bubble on `at` unless another thing is landing in its squares around then, when it waits a rise longer.
static func _pop(run, t: float, at: Vector2i) -> bool:
	var warn := Kit.warn(run, POP_WARN_MS, 1)
	var cells := Kit.cells_of([at, at + Vector2i(1, 1), at + Vector2i(-1, 1), at + Vector2i(1, -1), at + Vector2i(-1, -1)])
	for k in cells:
		if Kit.busy(run, k, t + warn - 300.0, t + warn + HIT_MS + 300.0):
			return false
	Kit.land(run, t, t + warn, cells, HIT_MS, "goo", {"at": Dodge.index(at.x, at.y), "mark": "ball", "mark_warn": true})
	return true
