## Rumble (the rock's third): a pebble drops on you, so you move; then it rumbles, and every square shakes but the one the pebble
## struck. So: move off the pebble, and be back on its square in the moment between the pebble and the rumble. When it presses,
## two pebbles come before each rumble.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const PEBBLE_WARN_MS := 760.0
const PEBBLE_HIT_MS := 260.0
const PEBBLE_GAP_MS := 520.0 # between two pebbles
const RUMBLE_AFTER_MS := Vector2(55.0, 120.0) # from the last pebble's end to the rumble: the moment to step back
const RUMBLE_HIT_MS := 380.0
const REST_MS := 350.0
const FIERCE := 1.2


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "phase": "pebbles"}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var warn := Kit.warn(run, PEBBLE_WARN_MS, 1)
	var k := Dodge.index(run.soul.x, run.soul.y)
	if run.mem.phase == "pebbles":
		var count := 2 if Kit.speed(run) >= FIERCE else 1
		Kit.land(run, t, t + warn, [k], PEBBLE_HIT_MS, "rock", {"at": k, "mark": "rock"})
		run.mem.left = count - 1
		if count == 1:
			_rumble(run, t, t + warn + PEBBLE_HIT_MS, k, rng)
			return
		run.mem.phase = "more"
		run.mem.next = t + warn + Kit.ms(run, PEBBLE_GAP_MS, 300.0)
		return
	# the second pebble, and the rumble behind it
	Kit.land(run, t, t + warn, [k], PEBBLE_HIT_MS, "rock", {"at": k, "mark": "rock"})
	_rumble(run, t, t + warn + PEBBLE_HIT_MS, k, rng)


## The rumble, every square but `safe`, landing a moment after the pebble that struck it (ending at `pebble_end`) has gone.
static func _rumble(run, t: float, pebble_end: float, safe: int, rng: Rng) -> void:
	var cells := []
	for k in Dodge.COLS * Dodge.ROWS:
		if k != safe:
			cells.append(k)
	var after := Kit.squeeze_gap(run, RUMBLE_AFTER_MS.x + (RUMBLE_AFTER_MS.y - RUMBLE_AFTER_MS.x) * rng.real())
	var hit := pebble_end + after
	Kit.land(run, t, hit, cells, RUMBLE_HIT_MS, "rumble", {"at": safe})
	run.mem.phase = "pebbles"
	run.mem.next = hit + RUMBLE_HIT_MS + Kit.ms(run, REST_MS, 200.0)
