## Sprinkler (the spitter's second): a spinner sits in the box and turns an eighth at a time; each way it faces it spits a glob
## down that line to the edge, and the line shows a moment before. It turns the same way until it doesn't (now and then it
## reverses). Stand where it isn't pointing next. When it is fierce a second spout points the opposite way.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 340.0 # one turn of the spinner
const WARN_MS := 520.0 # how long a line shows before the glob flies
const HIT_MS := 250.0
const REVERSE := 0.12 # each turn, the chance it reverses
const FIERCE := 1.25
const EIGHT := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


static func begin(run, rng: Rng) -> void:
	var spots := []
	for d in EIGHT: # two squares from you, in line with you: some turn of it points at where you stand
		var c: Vector2i = run.soul + d * 2
		if Dodge.in_box(c.x, c.y) and c.x > 0 and c.y > 0 and c.x < Dodge.COLS - 1 and c.y < Dodge.ROWS - 1:
			spots.append(c)
	run.mem = {"at": rng.pick(spots), "i": rng.int_range(0, 7), "way": 1 if rng.chance(0.5) else -1, "due": run.t0 + Kit.warn(run, WARN_MS, 1)}
	print_verbose("sprinkler: spinner at %s" % run.mem.at)


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	var warn := Kit.warn(run, WARN_MS, 1)
	var step := Kit.ms(run, STEP_MS, 250.0)
	var at: Vector2i = m.at
	while m.due - warn <= t:
		for arm in (2 if Kit.speed(run) >= FIERCE else 1):
			var d: Vector2i = EIGHT[posmod(m.i + arm * 4, 8)]
			var lane := Kit.cells_of(Kit.ray(at + d, d))
			if not lane.is_empty():
				Kit.land(run, t, m.due, lane, minf(step, HIT_MS), "goo", {"at": lane[0], "mark": "ball", "dir": d})
		Kit.land(run, t, m.due, [], step, "mark", {"at": Dodge.index(at.x, at.y), "mark": "gear", "mark_warn": true})
		if rng.chance(REVERSE):
			m.way = -m.way
		m.i = posmod(m.i + m.way, 8)
		m.due += step
