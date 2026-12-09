## Mirrored (the twinhead's second): its two heads spit as one. Every drop lands on you, in a plus, and the same drop lands on your
## reflection through the middle of the box. Stand where it falls and you are hit twice over; stand in the middle and the two are
## one. Both show together, so slip out of yours and mind where the other one is.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed of the hate route, which it eases a little for (the other attacks squeeze there)
const HOT_EASE := 1.35
const WARN_MS := 900.0
const HIT_MS := 260.0
const EVERY_MS := 1400.0
const FIERCE := 1.35
const TRIES := 6


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS * (HOT_EASE if Kit.speed(run) >= HOT else 1.0), 750.0)
	var warn := Kit.warn(run, WARN_MS, 2)
	var fierce := Kit.speed(run) >= FIERCE
	for i in TRIES:
		var spot: Vector2i = run.soul + (Vector2i(rng.int_range(-1, 1), rng.int_range(-1, 1)) if i > 0 else Vector2i.ZERO)
		spot = Vector2i(clampi(spot.x, 0, Dodge.COLS - 1), clampi(spot.y, 0, Dodge.ROWS - 1))
		var twin := Vector2i(Dodge.COLS - 1 - spot.x, Dodge.ROWS - 1 - spot.y)
		var lit := Kit.plus(spot)
		for k in Kit.plus(twin):
			if not lit.has(k):
				lit.append(k)
		if fierce: # the drop's reach grows an arm
			for d in Kit.DIRS:
				for c in [spot + d * 2, twin + d * 2]:
					if Dodge.in_box(c.x, c.y) and not lit.has(Dodge.index(c.x, c.y)):
						lit.append(Dodge.index(c.x, c.y))
		var steps := Dodge.steps_to_clear(run.soul, lit, run.blocked)
		if steps < 0 or steps > 2 or lit.size() > 26:
			continue
		for c in ([spot] if twin == spot else [spot, twin]):
			var hub := Dodge.index(c.x, c.y)
			var arms := Kit.plus(c)
			arms.erase(hub)
			Kit.land(run, t, t + warn, arms, HIT_MS, "goo") # the arms show only a moment before
			Kit.land(run, t, t + warn, [hub], HIT_MS, "goo", {"at": hub, "mark": "drop", "mark_warn": true, "shows": warn})
		if fierce:
			for d in Kit.DIRS:
				for c in [spot, twin]:
					var far: Vector2i = c + d * 2
					if Dodge.in_box(far.x, far.y):
						Kit.land(run, t, t + warn, [Dodge.index(far.x, far.y)], HIT_MS, "goo")
		print_verbose("mirrored: drops on %s and %s" % [spot, twin])
		return
