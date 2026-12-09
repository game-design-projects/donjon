## Arrow rain (the lookout's third): a curtain of arrows sweeps across the box a column at a time, and every column has a hole,
## one square where it doesn't fall. The holes zigzag, high in one column and low in the next, so you have to cross the box up
## and down as the curtain comes. Then it sweeps back, or comes down the rows instead.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const COLUMN_MS := 440.0
const COLUMN_LEAST_MS := 400.0
const WARN_MS := 600.0
const GAP_MS := 420.0 # between one sweep's last column and the next sweep's first


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "columns": rng.chance(0.5), "forward": rng.chance(0.5)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var columns: bool = run.mem.columns
	var step := Kit.ms(run, COLUMN_MS, COLUMN_LEAST_MS)
	var shows := Kit.warn(run, WARN_MS, 2)
	var forward: bool = run.mem.forward
	var first: float = t + shows
	# the holes: each is a jump up or down from the one before, back and forth; none lets you off where you stand
	var holes := []
	var column: int = run.soul.x if columns else run.soul.y
	var row: int = run.soul.y if columns else run.soul.x
	for attempt in 8:
		holes = []
		var hole := rng.int_range(0, Dodge.ROWS - 1)
		var way := 1 if rng.chance(0.5) else -1
		for i in Dodge.COLS:
			holes.append(hole)
			var jump: int = [1, 2, 2][rng.int_range(0, 2)]
			if hole + way * jump < 0 or hole + way * jump > Dodge.ROWS - 1:
				way = -way
			hole = clampi(hole + way * jump, 0, Dodge.ROWS - 1)
			way = -way
		if holes[column] != row:
			break
	for i in Dodge.COLS:
		var n := i if forward else Dodge.COLS - 1 - i
		var cells: Array = Dodge.col_cells(n) if columns else Dodge.row_cells(n)
		cells.erase(Dodge.index(n, holes[n]) if columns else Dodge.index(holes[n], n))
		Kit.land(run, t, first + i * step, cells, step, "bolt", {"at": cells[0], "mark": "arrow", "dir": Vector2i(0, 1) if columns else Vector2i(1, 0), "mark_warn": true, "shows": shows})
	run.mem.columns = not columns if rng.chance(0.5) else columns
	run.mem.forward = not forward
	run.mem.next = first + (Dodge.COLS - 1) * step + Kit.ms(run, GAP_MS, 300.0) - shows # the next sweep shows as this one ends
