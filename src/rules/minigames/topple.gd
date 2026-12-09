## Topple (the golem's third): it falls over. A shadow grows out from its feet at one wall, a square at a time, two squares wide,
## to show how long it is; when the shadow has stopped growing the whole body comes down at once. Get out of the shadow sideways, or
## run to its far end, which comes down last.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const GROW_MS := 130.0 # a square of the shadow
const LENGTH := 5
const HOLD_MS := 520.0 # after the shadow's whole, before it lands
const HIT_MS := 340.0
const REST_MS := 300.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var side := rng.int_range(0, 3) # the wall its feet are at: left, right, top, bottom
	var across: int = run.soul.y if side < 2 else run.soul.x
	var lane := clampi(across - rng.int_range(0, 1), 0, Dodge.COLS - 2)
	var grow := Kit.ms(run, GROW_MS, 80.0)
	var land := t + (LENGTH - 1) * grow + Kit.warn(run, HOLD_MS, 2)
	for i in LENGTH:
		for w in 2:
			var c := _cell(side, i, lane + w)
			var extra := {}
			if i == 0 and w == 0:
				extra = {"at": c, "mark": "fist", "mark_warn": true}
			Kit.later(run, t + i * grow, land, [c], HIT_MS, "rock", extra)
	Kit.flush(run, t)
	run.mem.next = land + HIT_MS + Kit.ms(run, REST_MS, 280.0)


## The square `i` along from the wall `side`, `j` across.
static func _cell(side: int, i: int, j: int) -> int:
	match side:
		0:
			return Dodge.index(i, j)
		1:
			return Dodge.index(Dodge.COLS - 1 - i, j)
		2:
			return Dodge.index(j, i)
	return Dodge.index(j, Dodge.ROWS - 1 - i)
