## Cage (the pebbles' trump): stones fall in a ring round where you stand, five squares across, all but one square of it, and
## lie there. Then the middle, three squares by three, drops, and a moment after it the gap itself. The one square left open in
## the ring is the way out: go through it and on, out of the ring, before the middle comes down.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const RING_WARN_MS := 560.0 # the ring shows this long before it falls
const MIDDLE_WARN_MS := 280.0 # the middle shows this long at the least, and for the steps you have left to the gap
const HIT_MS := 260.0
const GAP_AFTER_MS := 260.0 # the gap square falls this long after the middle
const REST_MS := 160.0


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0 + rng.int_range(0, 400), "cage": {}}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	var cage: Dictionary = m.cage
	if not cage.is_empty() and t >= cage.land:
		# the ring has fallen: the middle drops once you could get out from where you stand
		m.cage = {}
		var middle := Kit.square(cage.c, 1)
		var gap: int = Dodge.index(cage.gap.x, cage.gap.y)
		var lit: Array = Kit.cells_of(cage.open) + middle + [gap] # the gap drops too, a moment after: out of the ring, not in its mouth
		var steps := Dodge.steps_to_clear(run.soul, lit, run.blocked)
		var warn := Kit.warn(run, MIDDLE_WARN_MS, maxi(1, steps))
		Kit.land(run, t, t + warn, middle, HIT_MS, "rock", {"at": Dodge.index(cage.c.x, cage.c.y), "mark": "rock", "mark_warn": true})
		Kit.land(run, t, t + warn + GAP_AFTER_MS, [gap], HIT_MS, "rock", {"at": gap, "mark": "rock", "mark_warn": true})
		if cage.h != null:
			cage.h.end = t + warn + GAP_AFTER_MS + HIT_MS # and the ring is lifted with it
		m.next = t + warn + GAP_AFTER_MS + Kit.ms(run, REST_MS, 100.0) + 120.0 # the next ring shows as the gap drops
		return
	if t < m.next or not cage.is_empty():
		return
	var c := Vector2i(clampi(run.soul.x, 2, Dodge.COLS - 3), clampi(run.soul.y, 2, Dodge.ROWS - 3))
	var ring := []
	for d in range(-2, 3):
		for e in [Vector2i(d, -2), Vector2i(d, 2), Vector2i(-2, d), Vector2i(2, d)]:
			if not ring.has(c + e):
				ring.append(c + e)
	# the gap: not a corner of the ring (a corner can't be entered from inside), and where you stand if you stand on the ring
	var gaps := ring.filter(func(p): return absi(p.x - c.x) < 2 or absi(p.y - c.y) < 2)
	var gap: Vector2i = run.soul if ring.has(run.soul) else rng.pick(gaps)
	var open := ring.duplicate()
	open.erase(gap)
	var warn := Kit.warn(run, RING_WARN_MS, 1)
	# the ring lies there until the middle has dropped, which is not known until it falls: it is long enough for any of that
	var before: int = run.hazards.size()
	Kit.land(run, t, t + warn, Kit.cells_of(open), 1900.0, "rock", {"at": Dodge.index(open[0].x, open[0].y), "mark": "rock"})
	m.cage = {"c": c, "open": open, "land": t + warn, "gap": gap, "h": run.hazards.back() if run.hazards.size() > before else null}
	print_verbose("cage: ring round %s, gap %s" % [c, gap])
