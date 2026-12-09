## Pistons (the crusher's second): a bank of pistons in the walls, one to a row, punches out to different lengths all at once,
## some from the left wall and some from the right, each tipped with a fist. The squares beyond each fist are safe; the
## lengths show first and change every punch. When it presses, the next punch is of columns.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before the punch (Kit.squeeze_gap)
const HOT_WARN_MS := 800.0
const SQUEEZE_MS := 400.0
const WARN_MS := 520.0
const HIT_MS := 340.0
const REST_MS := 430.0
const MOST := 5 # the longest a piston goes
const AIM := 1 # the lines this near you reach you
const TRIES := 12
const FIERCE := 1.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "n": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var warn := Kit.warn(run, HOT_WARN_MS if Kit.speed(run) >= HOT else WARN_MS, 2)
	var by_columns: bool = Kit.speed(run) >= FIERCE and int(run.mem.n) % 2 == 1
	run.mem.n += 1
	var lanes := Dodge.ROWS if not by_columns else Dodge.COLS
	var span := Dodge.COLS if not by_columns else Dodge.ROWS
	var best := []
	for i in TRIES:
		var shots := []
		var lit := []
		for lane in lanes:
			var length := rng.int_range(1, MOST)
			var from_low := rng.chance(0.5)
			var along: int = run.soul.x if not by_columns else run.soul.y
			var across: int = run.soul.y if not by_columns else run.soul.x
			if absi(lane - across) <= AIM: # the lines beside you reach you
				length = maxi(length, (along + 1) if from_low else (span - along))
			shots.append({"lane": lane, "length": length, "low": from_low})
			for j in length:
				var s := j if from_low else span - 1 - j
				lit.append(Dodge.index(s, lane) if not by_columns else Dodge.index(lane, s))
		var steps := Dodge.steps_to_clear(run.soul, lit, run.blocked)
		best = shots
		if steps >= 0 and steps <= 2:
			break
	for shot in best:
		var cells := []
		for j in shot.length:
			var s: int = j if shot.low else span - 1 - j
			cells.append(Dodge.index(s, shot.lane) if not by_columns else Dodge.index(shot.lane, s))
		var tip: int = shot.length - 1 if shot.low else span - shot.length
		var at: int = Dodge.index(tip, shot.lane) if not by_columns else Dodge.index(shot.lane, tip)
		var dir := Vector2i(1 if shot.low else -1, 0) if not by_columns else Vector2i(0, 1 if shot.low else -1)
		Kit.land(run, t, t + warn, cells, HIT_MS, "wall", {"at": at, "mark": "fist", "dir": dir, "mark_warn": true})
		if Kit.speed(run) >= HOT:
			Kit.hold(run, t, cells, t + warn - Kit.squeeze_gap(run, SQUEEZE_MS), "wall", 160.0)
	run.mem.next = t + warn + HIT_MS + Kit.ms(run, REST_MS, 60.0)
	print_verbose("pistons: %s, %d of them" % ["columns" if by_columns else "rows", best.size()])
