## Rumble (the rock's third): pebbles drop on you, so you move; then it rumbles, and every square shakes but the one you were
## standing on when the rumble began. So: move off a pebble, then hold still. When it presses, two pebbles come before each rumble.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const PEBBLE_WARN_MS := 760.0
const PEBBLE_GAP_MS := 520.0 # between two pebbles
const SETTLE_MS := 300.0 # after the last pebble lands, before the rumble starts
const RUMBLE_WARN_MS := 900.0
const RUMBLE_HIT_MS := 380.0
const REST_MS := 350.0
const FIERCE := 1.2


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "phase": "pebbles"}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	if run.mem.phase == "pebbles":
		var count := 2 if Kit.speed(run) >= FIERCE else 1
		var warn := Kit.warn(run, PEBBLE_WARN_MS, 1)
		var k := Dodge.index(run.soul.x, run.soul.y)
		Kit.land(run, t, t + warn, [k], 260.0, "rock", {"at": k, "mark": "rock"})
		run.mem.left = count - 1
		run.mem.phase = "more" if count > 1 else "rumble"
		run.mem.next = t + warn + (Kit.ms(run, PEBBLE_GAP_MS, 300.0) if count > 1 else SETTLE_MS)
		return
	if run.mem.phase == "more":
		var warn := Kit.warn(run, PEBBLE_WARN_MS, 1)
		var k := Dodge.index(run.soul.x, run.soul.y)
		Kit.land(run, t, t + warn, [k], 260.0, "rock", {"at": k, "mark": "rock"})
		run.mem.phase = "rumble"
		run.mem.next = t + warn + SETTLE_MS
		return
	# the rumble: everywhere but where you stand now
	var here := Dodge.index(run.soul.x, run.soul.y)
	var cells := []
	for k in Dodge.COLS * Dodge.ROWS:
		if k != here:
			cells.append(k)
	var warn := Kit.warn(run, RUMBLE_WARN_MS, 1)
	Kit.land(run, t, t + warn, cells, RUMBLE_HIT_MS, "rumble", {"at": here})
	run.mem.phase = "pebbles"
	run.mem.next = t + warn + RUMBLE_HIT_MS + Kit.ms(run, REST_MS, 200.0)
