## Sidewinder (the adder's second): a snake crawls across the box, a band two squares thick with a body two columns long,
## and as it goes it bends up and down. The squares it is about to cover show a moment ahead. Ride its bends: get out of its
## way on the side it is bending away from. After it, another one comes back, or down the rows.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 340.0 # a column of its crawl
const STEP_LEAST_MS := 250.0
const SHOWS_MS := 680.0
const BODY := 2 # columns of it lit at once
const BEND := 0.45 # each column, the chance it turns the other way
const GAP_MS := 300.0


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0 + rng.int_range(0, 500), "columns": rng.chance(0.5), "forward": rng.chance(0.5)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var columns: bool = run.mem.columns # it crawls along the columns (left to right or back), else along the rows
	var forward: bool = run.mem.forward
	var step := Kit.ms(run, STEP_MS, STEP_LEAST_MS)
	var shows := Kit.warn(run, SHOWS_MS, 1)
	var first := t + shows
	# its middle in each lane across: it passes by you (within a square of you where you stand along it) and bends away
	var across: int = run.soul.y if columns else run.soul.x
	var along: int = run.soul.x if columns else run.soul.y
	var mid := clampi(across + rng.int_range(-1, 0), 0, Dodge.ROWS - 2)
	var way := 1 if rng.chance(0.5) else -1
	var path := {along: mid}
	var m := mid
	var w := way
	for i in range(along + 1, Dodge.COLS):
		if rng.chance(BEND) or m + w < 0 or m + w > Dodge.ROWS - 2:
			w = -w
		m = clampi(m + w, 0, Dodge.ROWS - 2)
		path[i] = m
	m = mid
	w = -way
	for i in range(along - 1, -1, -1):
		if rng.chance(BEND) or m + w < 0 or m + w > Dodge.ROWS - 2:
			w = -w
		m = clampi(m + w, 0, Dodge.ROWS - 2)
		path[i] = m
	for i in Dodge.COLS:
		var n := i if forward else Dodge.COLS - 1 - i
		var mid_n: int = path[n]
		var cells := []
		for d in [0, 1]:
			cells.append(Dodge.index(n, mid_n + d) if columns else Dodge.index(mid_n + d, n))
		var head := Dodge.index(n, mid_n) if columns else Dodge.index(mid_n, n)
		var dir := Vector2i(1 if forward else -1, 0) if columns else Vector2i(0, 1 if forward else -1)
		Kit.land(run, t, first + i * step, cells, BODY * step, "venom", {"at": head, "mark": "head", "dir": dir, "shows": shows})
	run.mem.columns = not columns if rng.chance(0.4) else columns
	run.mem.forward = not forward
	run.mem.next = first + (Dodge.COLS - 1) * step + BODY * step + Kit.ms(run, GAP_MS, 200.0) - shows
