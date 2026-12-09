## Cage (the pebbles' trump): stones fall in a ring round where you stand, five squares across, all but one square of it, and
## lie there. Then the middle, three squares by three, drops. The one square left open in the ring is the way out: be in it, or
## past it, before the middle comes down.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const RING_WARN_MS := 760.0 # the ring shows this long before it falls
const MIDDLE_WARN_MS := 460.0 # the middle shows this long, at the least, after the ring has fallen
const HIT_MS := 260.0
const REST_MS := 380.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	Kit.flush(run, t)
	if t < m.next:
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
	var land := t + warn
	# the middle drops once you have had time to walk to the gap from anywhere in it
	var wait := Kit.warn(run, MIDDLE_WARN_MS, 4)
	var drop := land + wait
	Kit.land(run, t, land, Kit.cells_of(open), drop + HIT_MS - land, "rock", {"at": Dodge.index(open[0].x, open[0].y), "mark": "rock"})
	Kit.later(run, land, drop, Kit.square(c, 1), HIT_MS, "rock", {"at": Dodge.index(c.x, c.y), "mark": "rock", "mark_warn": true})
	m.next = drop + HIT_MS + Kit.ms(run, REST_MS, 240.0)
	print_verbose("cage: ring round %s, gap %s, middle drops in %.0f ms" % [c, gap, drop - t])
