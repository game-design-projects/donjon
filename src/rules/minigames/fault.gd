## Fault (the quakestone's second): a jagged crack runs down the box beside you and the ground on one side of it drops. It shows
## first, the whole side, for a moment; then, as it lands, the other side tilts down in its turn and shows as well. Be across the
## crack by the time the first drops and back again in the pause before the second, so stand beside the crack, never far from it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const WARN_MS := 1250.0
const HIT_MS := 240.0
const PAUSE_MS := 420.0 # from the first side's drop to the second's
const EVERY_MS := 700.0 # after the second, before the next crack
const FIERCE := 1.35
const FIRST_SHOWS_MS := 900.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "flip": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var warn := Kit.warn(run, WARN_MS, 2)
	var pause := Kit.warn(run, PAUSE_MS, 1)
	# the crack: for each row, the last column of the left side
	var crack := []
	var here: int = clampi(run.soul.x - 1 + rng.int_range(0, 1), 1, Dodge.COLS - 3)
	crack.resize(Dodge.ROWS)
	var c: int = here
	for r in range(run.soul.y, -1, -1):
		crack[r] = c
		c = clampi(c + rng.int_range(-1, 1), 1, Dodge.COLS - 3)
	c = here
	for r in range(run.soul.y, Dodge.ROWS):
		crack[r] = c
		c = clampi(c + rng.int_range(-1, 1), 1, Dodge.COLS - 3)
	var left := []
	var right := []
	for r in Dodge.ROWS:
		for col in Dodge.COLS:
			(left if col <= crack[r] else right).append(Dodge.index(col, r))
	var first_left := rng.chance(0.5)
	run.mem.flip += 1
	var first: Array = left if first_left else right
	var second: Array = right if first_left else left
	var hit1 := t + warn
	var hit2 := hit1 + HIT_MS + pause
	Kit.land(run, t, hit1, first, HIT_MS, "stomp", {"shows": warn})
	Kit.land(run, t, hit2, second, HIT_MS, "stomp", {"shows": HIT_MS + pause})
	run.mem.next = hit2 + HIT_MS + Kit.ms(run, EVERY_MS, 400.0)
	print_verbose("fault: crack %s, the %s drops first at %.0f ms, the other at %.0f" % [str(crack), "left" if first_left else "right", hit1 - t, hit2 - t])
