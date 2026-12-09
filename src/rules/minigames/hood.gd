## Hood (the cobra's second): it rears at an edge of the box, lined up with you, and spits a cone down the box: one square
## across at its mouth, then wider every other row, each row shown a few rows ahead. The cone is widest far from the cobra,
## so slip out of it sideways early, or step back behind a row once it has passed.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROW_MS := 290.0 # between one row of the cone and the next
const SHOWS := 3
const OVERLAP := 3 # rows of one cone still to land when the next starts
const SIDES := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)] # the way the cone runs: down from the top, up, and across


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var row := Kit.ms(run, ROW_MS, 240.0)
	var shows := maxf(SHOWS * row, Kit.warn(run, 0.0, 4))
	var soul: Vector2i = run.soul
	var sides := []
	for d in SIDES: # the cobra is on the edge behind `d`; at least two squares of cone before you
		var depth := soul.y if d.y == 1 else (Dodge.ROWS - 1 - soul.y if d.y == -1 else (soul.x if d.x == 1 else Dodge.COLS - 1 - soul.x))
		if depth >= 2:
			sides.append(d)
	var dir: Vector2i = rng.pick(sides)
	var along := soul.x if dir.y != 0 else soul.y # lined up with you, or a square off
	along = clampi(along + rng.int_range(-1, 1), 0, (Dodge.COLS if dir.y != 0 else Dodge.ROWS) - 1)
	var apex := Vector2i(along, 0 if dir.y == 1 else Dodge.ROWS - 1) if dir.y != 0 else Vector2i(0 if dir.x == 1 else Dodge.COLS - 1, along)
	var length := Dodge.ROWS if dir.y != 0 else Dodge.COLS
	var first := t + shows
	for i in length:
		var half := (i + 1) / 2
		var cells := []
		for w in range(-half, half + 1):
			var c := apex + dir * i + (Vector2i(w, 0) if dir.y != 0 else Vector2i(0, w))
			if Dodge.in_box(c.x, c.y):
				cells.append(Dodge.index(c.x, c.y))
		var hit := first + i * row
		Kit.later(run, hit - shows, hit, cells, row, "venom")
	run.add_hazard(t, [], 0.0, shows + length * row, "venom", {"at": Dodge.index(apex.x, apex.y), "mark": "head", "mark_warn": true, "dir": dir})
	Kit.flush(run, t)
	run.mem.next = first + (length - OVERLAP) * row
	print_verbose("hood: a cone from %s heading %s" % [apex, dir])
