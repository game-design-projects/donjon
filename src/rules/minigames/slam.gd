## Slam (the boulder's second): a boulder drops on the square you stand on and lands over three squares by three. A beat after,
## the ring round that, the squares two out, slams too. So the middle is safe the moment the boulder has lifted, and the ring
## is not: step out of the middle, then back in once it has landed; or run clear. Fierce, a second boulder follows.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const WARN_MS := 560.0
const HIT_MS := 220.0
const RING_AFTER_MS := 360.0 # from the boulder landing to the ring
const RING_HIT_MS := 240.0
const JITTER_MS := 60 # the ring never comes on quite the same beat twice
const GAP_MS := 150.0
const FIERCE := 1.3
const TRAP := 0.0 # how often it lands a square off you, with the way out shut until a moment before
const TRAP_MS := 260.0
const SHUT_GAP_MS := 60.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var at := Vector2i(clampi(run.soul.x, 1, Dodge.COLS - 2), clampi(run.soul.y, 1, Dodge.ROWS - 2))
	var trap := rng.chance(TRAP)
	if trap: # it lands a square off you, so you stand at its edge, one step from out
		var off: Vector2i = Kit.DIRS[rng.int_range(0, 3)]
		at = Vector2i(clampi(run.soul.x + off.x, 1, Dodge.COLS - 2), clampi(run.soul.y + off.y, 1, Dodge.ROWS - 2))
	var warn := Kit.warn(run, WARN_MS, _steps_out(run.soul, Kit.square(at, 1))) # out of a 3x3 is two steps from its middle, three from a corner
	if trap and _steps_out(run.soul, Kit.square(at, 1)) == 1:
		var late := t + Kit.warn(run, 0.0, 1) + TRAP_MS
		if Kit.shut(run, t, late, run.soul, Kit.square(at, 1), SHUT_GAP_MS, "rock"):
			warn = late - t
	var after := Kit.ms(run, RING_AFTER_MS + rng.int_range(-JITTER_MS, JITTER_MS), 300.0)
	var landed := t + warn
	_slam(run, t, at, landed, after)
	var done := landed + after + RING_HIT_MS
	if Kit.speed(run) >= FIERCE:
		var again := Vector2i(rng.int_range(1, Dodge.COLS - 2), rng.int_range(1, Dodge.ROWS - 2))
		if Kit.reach(again, at) >= 3 and Kit.reach(again, run.soul) >= 3:
			var second := landed + after + Kit.ms(run, 260.0, 220.0)
			Kit.later(run, second - warn, second, Kit.square(again, 1), HIT_MS, "rock", {"at": Dodge.index(again.x, again.y), "mark": "rock", "mark_warn": true})
			done = second + HIT_MS
	Kit.flush(run, t)
	run.mem.next = done + Kit.ms(run, GAP_MS, 300.0)
	print_verbose("slam: on %s, ring %.0f ms after" % [at, after])


static func _slam(run, t: float, at: Vector2i, landed: float, after: float) -> void:
	var k := Dodge.index(at.x, at.y)
	Kit.land(run, t, landed, Kit.square(at, 1), HIT_MS, "rock", {"at": k, "mark": "rock", "mark_warn": true})
	var ring := []
	for c in Kit.square(at, 2):
		if not Kit.square(at, 1).has(c):
			ring.append(c)
	Kit.land(run, t, landed + after, ring, RING_HIT_MS, "rock")


## How many steps from `from` to a square not in `cells`.
static func _steps_out(from: Vector2i, cells: Array) -> int:
	var dist := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if not cells.has(Dodge.index(c.x, c.y)):
			return dist[c]
		for d in Kit.DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return 0
