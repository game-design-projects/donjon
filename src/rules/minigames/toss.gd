## Lantern toss (the snake's trump): it throws its lantern into the box, among four pillars, and the lantern flares where it
## lands: every square within three of it burns but those a pillar hides from it. Then it throws it again. The lantern always
## lands somewhere you can reach shade from in time; its flame shows where it lies.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const PILLARS := [Vector2i(1, 1), Vector2i(5, 2), Vector2i(2, 5), Vector2i(4, 4)]
const WARN_MS := 1000.0
const EVERY_MS := 1000.0
const HIT_MS := 320.0
const GAP_MS := Vector2(40.0, 105.0) # how long before the flare the shade nearest you opens (Kit.hold)
const REACH := 3 # how far its light goes, in king's steps
const NEAR := 2 # it lands at most this far from you
const TRIES := 8


static func begin(run, _rng: Rng) -> void:
	for p in PILLARS:
		if p != run.soul:
			run.blocked[Dodge.index(p.x, p.y)] = true
	run.mem = {"next": run.t0 + 250.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS, 700.0) * (0.85 + 0.3 * rng.real())
	var warn := Kit.warn(run, WARN_MS, 1)
	for i in TRIES:
		var at: Vector2i = run.soul + Vector2i(rng.int_range(-NEAR, NEAR), rng.int_range(-NEAR, NEAR))
		if not Dodge.in_box(at.x, at.y) or run.blocked.has(Dodge.index(at.x, at.y)):
			continue
		var lit := _lit(run, at)
		var steps := Dodge.steps_to_clear(run.soul, lit, run.blocked)
		if steps >= 0 and steps * Kit.STEP_MS + 120.0 <= warn and lit.size() < 40:
			Kit.hold(run, t, lit, t + warn - Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real()), "light", 160.0)
			Kit.land(run, t, t + warn, lit, HIT_MS, "light", {"at": Dodge.index(at.x, at.y), "mark": "flame", "mark_warn": true})
			return
	print_verbose("toss: no throw with shade in reach of %s" % run.soul)


## The squares a lantern on `at` burns: within REACH of it, and not in a pillar's shadow from it.
static func _lit(run, at: Vector2i) -> Array:
	var from := Vector2(at.x + 0.5, at.y + 0.5)
	var out := []
	for r in Dodge.ROWS:
		for c in Dodge.COLS:
			var k := Dodge.index(c, r)
			if run.blocked.has(k) or Kit.reach(Vector2i(c, r), at) > REACH:
				continue
			if Vector2i(c, r) == at or not Dodge.in_shadow(from, c, r, run.blocked):
				out.append(k)
	return out
