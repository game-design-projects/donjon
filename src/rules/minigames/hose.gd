## Hose (the spitter's trump): a jet of goo sweeps part of the box a lane at a time, from one edge in as far as five lanes, and
## each lane shows just before it is hit. Then it breaks for a breath and sweeps again from the opposite edge (and after two
## sweeps, along the other way across). Wherever the jet is not reaching is dry: stay beyond its end, and when it breaks,
## cross to the side it is leaving, before it comes back from the other edge.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LANE_MS := 280.0 # from one lane to the next
const LANE_LEAST_MS := 250.0
const BREAK_MS := 420.0 # the breath, from the last lane's end to the first of the next sweep
const BREAK_LEAST_MS := 220.0
const WARN_MS := 480.0
const LANES := 5 # how far in it reaches
const LANES_FIERCE := 6
const FIERCE := 1.3


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0 + rng.int_range(0, 400), "n": 0, "rows": rng.chance(0.5), "top": rng.chance(0.5)}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var rows: bool = run.mem.rows
	var top: bool = run.mem.top
	var lane := Kit.ms(run, LANE_MS, LANE_LEAST_MS)
	var warn := Kit.warn(run, WARN_MS, 1)
	var count := LANES_FIERCE if Kit.speed(run) >= FIERCE else LANES
	var hit := t + warn
	for i in count:
		var n := i if top else Dodge.ROWS - 1 - i
		var cells: Array = Dodge.row_cells(n) if rows else Dodge.col_cells(n)
		var dir := Vector2i(1, 0) if rows else Vector2i(0, 1)
		Kit.land(run, t, hit + i * lane, cells, lane, "goo", {"at": cells[0], "mark": "drop", "mark_warn": true, "dir": dir, "shows": warn})
	var end: float = hit + (count - 1) * lane + lane
	run.mem.next = end + Kit.ms(run, BREAK_MS, BREAK_LEAST_MS) - warn # the next sweep shows as this one ends
	run.mem.top = not top
	run.mem.n += 1
	if run.mem.n % 2 == 0:
		run.mem.rows = not rows
