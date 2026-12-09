## Boarding (the captain's trump): grappling hooks land one after another and a rope is drawn tight across the box from each, three
## along one way and two along the other, the first through where you stand. Each rope shows only a moment before the crew
## charges down it from the hook end, and the charges follow in the order the hooks landed. Keep off the ropes, and mind where two
## cross.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROPES := 5
const SHOWN_MS := 480.0 # a rope shows this long before its charge
const CHARGE_GAP_MS := 380.0 # from one charge to the next
const STEP_MS := 70.0 # a square of a charge
const HIT_MS := 150.0
const REST_MS := 0.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var rows_first := rng.chance(0.5) # the first rope runs through where you stand
	var ropes := [{"rows": rows_first, "line": run.soul.y if rows_first else run.soul.x}, {"rows": not rows_first, "line": run.soul.x if rows_first else run.soul.y}]
	for i in range(2, ROPES): # the second through your square too, the rest beside those: the step off one can land on the next
		var rows := rows_first if i % 2 == 0 else not rows_first
		var near: int = (run.soul.y if rows else run.soul.x) + (1 if rng.chance(0.5) else -1) * (1 + i / 4)
		var line := clampi(near, 0, 6)
		while ropes.any(func(r): return r.rows == rows and r.line == line):
			line = rng.int_range(0, 6)
		ropes.append({"rows": rows, "line": line})
	var shown := Kit.warn(run, SHOWN_MS, 2)
	var gap := Kit.ms(run, CHARGE_GAP_MS, 300.0)
	var step := Kit.ms(run, STEP_MS, 45.0)
	for i in ROPES:
		var rope: Dictionary = ropes[i]
		var cells: Array = Dodge.row_cells(rope.line) if rope.rows else Dodge.col_cells(rope.line)
		var dir := Vector2i(1, 0) if rope.rows else Vector2i(0, 1)
		if rng.chance(0.5):
			cells.reverse()
			dir = -dir
		var charge := t + shown + i * gap
		for j in cells.size():
			var extra := {"at": cells[j], "mark": "head", "line": true, "dir": dir}
			if j == 0:
				extra.mark = "hand" # the hook, where it landed
				extra.mark_warn = true
			Kit.later(run, charge - shown, charge + j * step, [cells[j]], HIT_MS, "bolt", extra)
	Kit.flush(run, t)
	run.mem.next = t + shown + (ROPES - 1) * gap + Kit.ms(run, REST_MS, 150.0)
