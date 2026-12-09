## Braid (the twinhead's third): its two bodies weave down the box, one row at a time, one swaying left as the other sways right,
## so they cross and part again. Each shows a few rows ahead, two squares wide. Find the gap between them, and the way through
## where they cross. At the bottom they turn and weave back up.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 230.0 # a row
const SHOWS := 2.0
const SHOWS_MIN_MS := 420.0
const SWAY := 1.1 # radians a row
const AMP := 2.4 # squares each way of the middle
const WIDTH := 3 # squares a body takes


static func begin(run, rng: Rng) -> void:
	run.mem = {"n": 0, "due": run.t0 + Kit.warn(run, 700.0, 1), "phase": rng.real() * TAU}
	print_verbose("braid: a row every %.0f ms" % Kit.ms(run, STEP_MS, 170.0))


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 170.0)
	var shows := maxf(SHOWS * step, SHOWS_MIN_MS)
	var rows := Dodge.ROWS
	while run.mem.due - shows <= t:
		var n: int = run.mem.n
		var cycle := 2 * (rows - 1)
		var m := n % cycle
		var row := m if m < rows else cycle - m
		var dir := Vector2i(0, 1) if m < rows - 1 else Vector2i(0, -1)
		for side in [1.0, -1.0]:
			var mid: float = 3.0 + AMP * side * sin(n * SWAY + float(run.mem.phase))
			var left := clampi(roundi(mid - (WIDTH - 1) / 2.0), 0, Dodge.COLS - WIDTH)
			var cells := []
			for i in WIDTH:
				cells.append(Dodge.index(left + i, row))
			Kit.land(run, t, run.mem.due, cells, step * 1.3, "venom", {"at": cells[0], "mark": "head", "dir": dir, "shows": shows})
		run.mem.n += 1
		run.mem.due += step
