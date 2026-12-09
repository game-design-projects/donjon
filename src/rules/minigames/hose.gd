## Hose (the spitter's trump): a jet of goo sweeps across the box a lane at a time, rows one pass and columns the next, and each
## lane shows just before it is hit. Half way along, the jet breaks for a breath: that is when to cross it. Stay ahead of it
## and it pins you to the wall; step back across the lane that has just gone by, in the break, and it can't reach you.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LANE_MS := 330.0 # from one lane to the next
const LANE_LEAST_MS := 250.0
const BREAK_MS := 560.0 # the breath, on top of a lane's time
const BREAK_LEAST_MS := 440.0
const WARN_MS := 660.0
const REST_MS := 300.0 # after a pass, before the next


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "rows": rng.chance(0.5)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var rows: bool = run.mem.rows
	var lane := Kit.ms(run, LANE_MS, LANE_LEAST_MS)
	var rest := Kit.ms(run, BREAK_MS, BREAK_LEAST_MS)
	var warn := Kit.warn(run, WARN_MS, 1)
	var forward := rng.chance(0.5)
	var break_at := rng.int_range(2, 4) # the lane it waits before
	var hit := t + warn
	var last := hit
	for i in Dodge.ROWS:
		if i == break_at:
			hit += rest
		var n := i if forward else Dodge.ROWS - 1 - i
		var cells: Array = Dodge.row_cells(n) if rows else Dodge.col_cells(n)
		var first: int = cells[0] if forward else cells[-1] # the nozzle end, which alternates by lane
		Kit.land(run, t, hit, cells, lane, "goo", {"at": first, "mark": "drop", "mark_warn": true, "shows": warn})
		last = hit
		hit += lane
	run.mem.rows = not rows
	run.mem.next = last + lane + Kit.ms(run, REST_MS, 200.0) - warn # the next pass shows while this one ends
