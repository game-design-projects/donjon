## Broadside (the captain's second): the cannons along one wall fire down their lines one after another, a ripple of shots from one
## end of the wall to the other. Two lines are left silent; the lit lines show before it starts, so get to a silent line, or walk
## in behind the ripple once a line has fired.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_MS := 650.0
const GAP_MS := 120.0 # from one cannon to the next
const HIT_MS := 220.0
const REST_MS := 320.0
const SILENT := 2
const FIRING := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)] # from the left wall, the right, the top, the bottom


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var side := rng.int_range(0, 3)
	var dir: Vector2i = FIRING[side]
	var across: int = run.soul.y if side < 2 else run.soul.x
	var silent := [clampi(across + rng.int_range(-2, 2), 0, 6)]
	while silent.size() < SILENT:
		var other := rng.int_range(0, 6)
		if silent.all(func(s): return absi(s - other) >= 2):
			silent.append(other)
	var lines := range(7)
	if rng.chance(0.5):
		lines.reverse()
	var lead := Kit.warn(run, LEAD_MS, 2)
	var gap := Kit.ms(run, GAP_MS, 80.0)
	var rank := 0
	for l in lines:
		if silent.has(l):
			continue
		var cells := Dodge.row_cells(l) if side < 2 else Dodge.col_cells(l)
		var cannon := Vector2i(0 if side == 0 else Dodge.COLS - 1, l) if side < 2 else Vector2i(l, 0 if side == 2 else Dodge.ROWS - 1)
		Kit.land(run, t, t + lead + rank * gap, cells, HIT_MS, "bolt", {"at": Dodge.index(cannon.x, cannon.y), "mark": "ball", "mark_warn": true, "dir": dir})
		rank += 1
	run.mem.next = t + lead + rank * gap + HIT_MS + Kit.ms(run, REST_MS, 280.0)
