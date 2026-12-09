## Braid (the twinhead's third): its two bodies weave down the box, one row at a time, one swaying left as the other sways right,
## so they cross and part again. Each shows a few rows ahead, two squares wide. Find the gap between them, and the way through
## where they cross. At the bottom they turn and weave back up.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 165.0 # a row
const HOT := 1.2 # the speed from which the squares beside you clear only a moment before it lands (Kit.squeeze_gap: shorter the faster it runs)
const SQUEEZE_MS := 200.0
const SQUEEZE_EVERY := 2 # one row in this many is squeezed
const HOT_AHEAD_MS := 600.0
const SHOWS := 1.0
const SHOWS_MIN_MS := 300.0
const SWAY := 1.1 # radians a row
const AMP := 2.4 # squares each way of the middle
const WIDTH := 3
const AIMED := 1 # the weave is about your column
const TAIL := 0.8 # steps a row stays lit
const COUNTER := 1
const PAIRS := 2 # pairs of bodies, each the OFFSET rows further on
const OFFSET := 0 # squares a body takes


static func begin(run, rng: Rng) -> void:
	run.mem = {"n": 0, "due": run.t0 + Kit.warn(run, 700.0, 1), "phase": rng.real() * TAU}
	print_verbose("braid: a row every %.0f ms" % Kit.ms(run, STEP_MS, 110.0))


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 110.0)
	var shows := maxf(SHOWS * step, SHOWS_MIN_MS)
	var rows := Dodge.ROWS
	var ahead := HOT_AHEAD_MS if Kit.speed(run) >= HOT else 0.0 # on the hate route they are made earlier, to be squeezed
	while run.mem.due - shows - ahead <= t:
		for pair in PAIRS:
			var n: int = int(run.mem.n) + pair * OFFSET
			var cycle := 2 * (rows - 1)
			var m := n % cycle
			var row := m if m < rows else cycle - m
			var dir := Vector2i(0, 1) if m < rows - 1 else Vector2i(0, -1)
			if pair == 1 and COUNTER == 1: # the second pair weaves the other way, so they meet in the middle
				row = rows - 1 - row
				dir = -dir
			for side in [1.0, -1.0]:
				var mid: float = (float(run.soul.x) if AIMED == 1 else 3.0) + AMP * side * sin(n * SWAY + float(run.mem.phase))
				var left := clampi(roundi(mid - (WIDTH - 1) / 2.0), 0, Dodge.COLS - WIDTH)
				var cells := []
				for i in WIDTH:
					cells.append(Dodge.index(left + i, row))
				Kit.land(run, t, run.mem.due, cells, step * TAIL, "venom", {"at": cells[0], "mark": "head", "dir": dir, "shows": shows})
				if ahead > 0.0 and (n + pair) % SQUEEZE_EVERY == 0:
					Kit.hold(run, t, cells, run.mem.due - Kit.squeeze_gap(run, SQUEEZE_MS), "venom", 100.0)
		run.mem.n += 1
		run.mem.due += step
