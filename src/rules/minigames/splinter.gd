## Splinter (the quakestone's trump): the stone cracks from a point beside you and the cracks race out along the rows and
## columns, a square a step, and sprout side cracks as they go, a tree of lines a few squares apart. Each square shows a few steps
## before the front gets there. When it presses, two stones crack one after the other.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before a crack lands (Kit.squeeze_gap)
const SQUEEZE_MS := 200.0
const LEAD_MS := 560.0
const STEP_MS := 150.0 # a square of the front
const STAYS := 1.8 # steps a cracked square stays hot
const SHOWS := 3.0
const SHOWS_MIN_MS := 400.0
const EVERY_MS := 1700.0
const BRANCH_AT := [2, 4]
const BRANCH_LEN := 3
const FIERCE := 1.4


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS, 1100.0)
	var step := Kit.ms(run, STEP_MS, 110.0)
	var shows := maxf(SHOWS * step, SHOWS_MIN_MS)
	var lead := Kit.warn(run, LEAD_MS, 2)
	var stones := 2 if Kit.speed(run) >= FIERCE else 1
	for n in stones:
		var e := Vector2i(clampi(run.soul.x + rng.int_range(-1, 1), 1, Dodge.COLS - 2), clampi(run.soul.y + rng.int_range(-1, 1), 1, Dodge.ROWS - 2))
		var start := t + lead + n * 6.0 * step
		var tree := _tree(e, rng)
		for q in tree:
			var k := Dodge.index(q.cell.x, q.cell.y)
			var extra := {"shows": shows}
			if q.dist == 0:
				extra = {"at": k, "mark": "rock", "mark_warn": true}
			Kit.land(run, t, start + q.dist * step, [k], step * STAYS, "rock", extra)
			if Kit.speed(run) >= HOT:
				Kit.hold(run, t, [k], start + q.dist * step - Kit.squeeze_gap(run, SQUEEZE_MS), "rock", 160.0)
		print_verbose("splinter: stone at %s, %d squares" % [e, tree.size()])


## The cracks from `e`: [{cell, dist}], dist the steps from `e` along the crack.
static func _tree(e: Vector2i, rng: Rng) -> Array:
	var out := [{"cell": e, "dist": 0}]
	var taken := {e: true}
	var dirs: Array = Kit.DIRS.duplicate()
	rng.shuffle(dirs)
	for d in dirs.slice(0, 3):
		var side: Vector2i = Vector2i(d.y, d.x) if rng.chance(0.5) else Vector2i(-d.y, -d.x)
		for k in range(1, Dodge.COLS):
			var c: Vector2i = e + d * k
			if not Dodge.in_box(c.x, c.y):
				break
			if not taken.has(c):
				taken[c] = true
				out.append({"cell": c, "dist": k})
			if BRANCH_AT.has(k):
				side = -side
				for j in range(1, BRANCH_LEN + 1):
					var b: Vector2i = c + side * j
					if not Dodge.in_box(b.x, b.y):
						break
					if taken.has(b):
						continue
					taken[b] = true
					out.append({"cell": b, "dist": k + j})
	return out
