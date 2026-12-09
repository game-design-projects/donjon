## Scatter (the splitter's second): a blob lands in a plus on you, and when it lands it splits: four daughters land round it, two
## squares out, and when those land each throws four glints at its corners. Each landing shows from the one before, so step
## out and keep stepping: the safe square of one landing is where the next one falls.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before it lands (Kit.squeeze_gap: shorter the faster it runs)
const SQUEEZE_MS := 200.0
const PARENT_MS := 800.0 # the first blob's warning
const SPLIT_MS := 640.0 # each split's warning, from the landing before
const HIT_MS := 240.0
const REST_MS := 0.0 # after the last glints, before the next blob
const ORTHO := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIAG := [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}
	print_verbose("scatter: a blob every %.0f ms or so" % (PARENT_MS + 2.0 * SPLIT_MS + REST_MS))


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var w0 := Kit.warn(run, PARENT_MS, 2)
	var w1 := Kit.warn(run, SPLIT_MS, 2)
	var spots := [_spot(run, rng)]
	var last := t
	for n in spots.size():
		var p: Vector2i = spots[n]
		var hit0 := t + w0
		var hit1 := hit0 + w1
		var hit2 := hit1 + w1
		last = maxf(last, hit2)
		Kit.land(run, t, hit0, Kit.plus(p), HIT_MS, "goo", {"at": Dodge.index(p.x, p.y), "mark": "ball", "mark_warn": true})
		if Kit.speed(run) >= HOT:
			Kit.hold(run, t, Kit.plus(p), hit0 - Kit.squeeze_gap(run, SQUEEZE_MS), "goo", 100.0)
		var glints := {}
		for e in DIAG: # the diagonals burn with the daughters, so the way you went out is shut
			var g1: Vector2i = p + e
			if Dodge.in_box(g1.x, g1.y):
				Kit.later(run, hit0, hit1, [Dodge.index(g1.x, g1.y)], HIT_MS, "goo")
		for d in ORTHO:
			var daughter: Vector2i = p + d * 2
			if not Dodge.in_box(daughter.x, daughter.y):
				continue
			var k := Dodge.index(daughter.x, daughter.y)
			Kit.later(run, hit0, hit1, Kit.plus(daughter), HIT_MS, "goo", {"at": k, "mark": "ball", "mark_warn": true})
			for e in DIAG:
				var g: Vector2i = daughter + e
				if Dodge.in_box(g.x, g.y):
					glints[Dodge.index(g.x, g.y)] = true
		glints[Dodge.index(p.x, p.y)] = true # and the middle again, where you were safe a moment ago
		for k in glints:
			Kit.later(run, hit1, hit2, [k], HIT_MS, "goo", {"at": k, "mark": "ball", "mark_warn": true})
		print_verbose("scatter: blob on %s, daughters at %.0f, glints at %.0f ms" % [p, hit1 - t, hit2 - t])
	run.mem.next = last - w1 + HIT_MS + Kit.ms(run, REST_MS, 100.0)


## Where a blob lands: on you, or a square off.
static func _spot(run, rng: Rng) -> Vector2i:
	return Vector2i(clampi(run.soul.x + rng.int_range(-1, 1), 1, Dodge.COLS - 2), clampi(run.soul.y + rng.int_range(-1, 1), 1, Dodge.ROWS - 2))
