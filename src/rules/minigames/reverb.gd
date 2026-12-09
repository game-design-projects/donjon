## Reverb (the rock's second): it stomps out a pattern a beat, lit only for that beat, and then, after a beat's rest, the same
## stomps land again in the same order, in the dark. Watch them, then be off each one as its beat comes round. Two stomps to
## remember on a calm turn, three when it presses.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 500.0
const SHOWN := 0.8 # of a beat, how long a stomp stays lit when it is shown
const HIT_MS := 240.0
const PATTERNS := [0, 1, 2, 3, 4, 5, 6, 7] # Dodge.stomp_cells', but the one that aims at you
const FIRST := [1, 3, 5, 6] # the first of a round is one through the middle, where a newcomer stands
const FIERCE := 1.25
const SHOCK_EVERY_MS := 2000.0 # from one shock down onto your square to the next
const SHOCK_HIT_MS := 240.0
const GAP_MS := Vector2(95.0, 135.0) # how long before a shock lands the squares beside yours clear (Kit.squeeze)


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "shock": run.t0 + 1100.0 + 600.0 * rng.real()}


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var beat := maxf(BEAT_MS / sqrt(Kit.speed(run)), 400.0)
	var b := floori((t - run.t0) / beat)
	if b > run.beat:
		run.beat = b
		run.pulse = t
		events.append({"type": "beat"})
		events.append({"type": "sound", "name": "tick"})
	Kit.flush(run, t)
	if t >= run.mem.shock:
		run.mem.shock = t + Kit.ms(run, SHOCK_EVERY_MS, 800.0) * (0.8 + 0.5 * rng.real())
		var gap := Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real())
		var k := Dodge.index(run.soul.x, run.soul.y)
		Kit.squeeze(run, t, Kit.squeeze_at(t, gap), [k], SHOCK_HIT_MS, "goo", gap, 160.0, {"at": k})
	if t < run.mem.next:
		return
	var count := 3 if Kit.speed(run) >= FIERCE else 2
	var pool: Array = PATTERNS.duplicate()
	rng.shuffle(pool)
	var picked := [int(rng.pick(FIRST))]
	for p in pool:
		if picked.is_empty() or not _like(int(p), int(picked[-1])):
			picked.append(int(p))
		if picked.size() == count:
			break
	for i in picked.size():
		var shown_at := t + i * beat
		var lands := t + (count + 1 + i) * beat
		Kit.later(run, shown_at, lands, Dodge.stomp_cells(picked[i], run.soul), HIT_MS, "stomp", {"flash": beat * SHOWN, "beat_hit": true})
	run.mem.next = t + (2 * count + 1) * beat # the next pattern is shown on the beat the last of these lands
	Kit.flush(run, t)


## Two stomps one after the other that light the same squares in turn (the two halves of the columns, of the rows, of the
## checkerboard) leave nowhere still to stand: they are never picked side by side.
static func _like(a: int, b: int) -> bool:
	return a / 2 == b / 2 and a < 4 or (a >= 6 and b >= 6)
