## Ambush (the bandit's trump): four bandits step out on the four walls, a number on each, and throw down their lines in that
## order, a beat apart. The first stands in line with you. Read the numbers: the line that is next is the one to be out of.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_MS := 950.0 # from when they step out to the first throw
const BEAT_MS := 520.0 # between throws
const REST_MS := 420.0 # after the fourth, before the next four step out
const HIT_MS := 220.0
const GAP_MS := Vector2(90.0, 130.0) # how long before the first line lands the squares beside you clear (Kit.hold)
const AIMED := [0, 2] # which throws, in order, come down your row or column
const WALLS := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)] # the way each throws: from the top, the bottom, the left, the right


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0 + 400.0 * rng.real()}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var lead := Kit.warn(run, LEAD_MS, 3)
	var beat := Kit.ms(run, BEAT_MS, 330.0)
	var order: Array = [0, 1, 2, 3]
	rng.shuffle(order)
	for n in 4:
		var wall: int = order[n]
		var dir: Vector2i = WALLS[wall]
		var along := dir.x == 0 # a bandit on the top or bottom wall throws down a column
		var pos: int
		if AIMED.has(n):
			pos = run.soul.x if along else run.soul.y
		else:
			pos = rng.int_range(0, (Dodge.COLS if along else Dodge.ROWS) - 1)
		var at := Vector2i(pos, 0 if dir.y > 0 else Dodge.ROWS - 1) if along else Vector2i(0 if dir.x > 0 else Dodge.COLS - 1, pos)
		var cells := Dodge.col_cells(pos) if along else Dodge.row_cells(pos)
		if n == 0:
			Kit.hold(run, t, cells, t + lead - Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real()), "bolt", 160.0)
		Kit.land(run, t, t + lead + n * beat, cells, HIT_MS, "bolt", {"at": Dodge.index(at.x, at.y), "mark": "num", "num": n + 1, "mark_warn": true, "dir": dir})
	run.mem.next = t + lead + 3 * beat + Kit.ms(run, REST_MS, 250.0) * (0.7 + 0.6 * rng.real())
