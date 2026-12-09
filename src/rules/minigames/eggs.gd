## Eggs (the adder's trump): the adder lays eggs in the box, one after another, and each hatches a while after it was laid.
## What comes out darts at you: the squares from the egg to where you stand light up, and a moment later the snakelet runs
## along them, the egg's square first. Know which egg is next to go, and be off the way from it to you.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LAY_MS := 760.0 # from one egg to the next
const HATCH_MS := 1500.0 # laid to hatched
const WARN_MS := 440.0 # the dart's way shows this long before it runs
const DART_MS := 80.0 # a square of the run
const HIT_MS := 240.0
const MOST := 4 # eggs at a time
const NEAR := 2 # an egg is laid at least this far from you


static func begin(run, rng: Rng) -> void:
	run.mem = {"eggs": [], "lay": run.t0 + 200.0 + rng.int_range(0, 400)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	var warn := Kit.warn(run, WARN_MS, 1)
	var hatch := maxf(Kit.ms(run, HATCH_MS, 900.0), warn + 300.0)
	if t >= m.lay and m.eggs.size() < MOST:
		m.lay = t + Kit.ms(run, LAY_MS, 520.0)
		var spots := []
		for r in Dodge.ROWS:
			for c in Dodge.COLS:
				var p := Vector2i(c, r)
				if Kit.reach(p, run.soul) >= NEAR and not m.eggs.any(func(e): return e.at == p):
					spots.append(p)
		var at: Vector2i = rng.pick(spots)
		m.eggs.append({"at": at, "hatch": t + hatch, "fired": false})
		Kit.land(run, t, t, [], hatch + warn, "mark", {"at": Dodge.index(at.x, at.y), "mark": "egg", "mark_warn": true})
	var keep := []
	for e in m.eggs:
		if t >= e.hatch + warn:
			continue # gone
		keep.append(e)
		if e.fired or t < e.hatch - warn:
			continue
		var path := _way(e.at, run.soul)
		var lit := []
		for p in path:
			lit.append(Dodge.index(p.x, p.y))
		for k in Dodge.COLS * Dodge.ROWS: # and what else is landing there, in the way out
			if Kit.busy(run, k, e.hatch - 250.0, e.hatch + path.size() * Kit.ms(run, DART_MS, 60.0) + 450.0):
				lit.append(k)
		var out := Dodge.steps_to_clear(run.soul, lit, run.blocked)
		if out < 0 or out * Kit.STEP_MS + 120.0 > e.hatch - t:
			e.hatch += 100.0 # not yet: you would have no way out in time
			continue
		e.fired = true
		var dart := Kit.ms(run, DART_MS, 60.0)
		for i in path.size():
			var p: Vector2i = path[i]
			var k := Dodge.index(p.x, p.y)
			var extra := {"at": k, "mark": "head", "dir": p - path[maxi(0, i - 1)] if i > 0 else Vector2i(0, 1), "mark_warn": i == 0}
			Kit.land(run, t, e.hatch + i * dart, [k], HIT_MS, "venom", extra)
	m.eggs = keep


## The squares from `from` to `to`: along the longer way first, then the other.
static func _way(from: Vector2i, to: Vector2i) -> Array:
	var out := [from]
	var c := from
	while c != to:
		var d := to - c
		if absi(d.x) >= absi(d.y):
			c += Vector2i(signi(d.x), 0)
		else:
			c += Vector2i(0, signi(d.y))
		out.append(c)
	return out
