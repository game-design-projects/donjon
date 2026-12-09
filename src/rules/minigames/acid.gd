## Acid (the cobra's third): a pool of acid opens where you stand, a square, then a plus, then a diamond, a ring at a time
## outward, and shrinks back ring by ring from the edge in. Its whole size shows from the start. Run out with it before it
## swells, or wait outside for it to draw in; the middle is the last to go. Fierce, two pools.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const RINGS := 3 # the pool is a diamond of this many rings, the middle one first
const SWELL_MS := 260.0 # between one ring and the next
const WARN_MS := 520.0
const GAP_MS := 450.0
const TRAP := 0.7 # how often a pool that opens on you shuts the squares beside you first
const TRAP_MS := 260.0
const SHUT_GAP_MS := 60.0
const FIERCE := 1.3


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 200.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var step := Kit.ms(run, SWELL_MS, 240.0)
	var warn := Kit.warn(run, WARN_MS, 2)
	var open := t + warn
	var pools := 2 if Kit.speed(run) >= FIERCE else 1
	var centres := []
	for p in pools:
		var c: Vector2i = run.soul
		if p > 0:
			c = Vector2i(rng.int_range(0, Dodge.COLS - 1), rng.int_range(0, Dodge.ROWS - 1))
			if centres.any(func(o): return absi(o.x - c.x) + absi(o.y - c.y) < 4):
				continue
		elif rng.chance(0.5):
			c += Kit.DIRS[rng.int_range(0, 3)]
			c = Vector2i(clampi(c.x, 0, Dodge.COLS - 1), clampi(c.y, 0, Dodge.ROWS - 1))
		centres.append(c)
		if c == run.soul and rng.chance(TRAP):
			# the pool opens on you, and the squares beside you are lit until a moment before
			var late := t + Kit.warn(run, 0.0, 1) + TRAP_MS
			if Kit.shut(run, t, late, c, [Dodge.index(c.x, c.y)], SHUT_GAP_MS, "venom"):
				open = late
		for r in RINGS:
			var cells := []
			for k in Dodge.COLS * Dodge.ROWS:
				var q := Kit.cell(k)
				if absi(q.x - c.x) + absi(q.y - c.y) == r:
					cells.append(k)
			var hit := open + r * step
			var out := open + (2 * RINGS - 1 - r) * step # the outer ring goes first on the way back
			var extra := {}
			if r == 0:
				extra = {"at": Dodge.index(c.x, c.y), "mark": "drop", "mark_warn": true}
			Kit.land(run, t, hit, cells, out - hit, "venom", extra)
	run.mem.next = open + (2 * RINGS - 1) * step + Kit.ms(run, GAP_MS, 250.0)
	print_verbose("acid: %d pool(s) at %s" % [centres.size(), str(centres)])
