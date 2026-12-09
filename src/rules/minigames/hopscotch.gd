## Hopscotch (the gumdrop's second): it hops at you, two squares at most a hop, and lands in a plus; then it skids a square on
## the way it was going. Its shadow (the plus and the skid) shows while it is in the air, so step aside, not ahead of it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOP_MS := 1400.0 # a hop, landing to landing
const AIR_MS := 780.0 # how long its shadow shows before it lands
const SKID_MS := 230.0 # the skid lands this long after the hop
const HIT_MS := 240.0
const MAX_HOP := 2
const GAP_MS := Vector2(85.0, 135.0) # how long before it lands the squares to step to clear (Kit.squeeze)


static func begin(run, rng: Rng) -> void:
	var edge := []
	for c in Dodge.COLS:
		for r in Dodge.ROWS:
			if (c == 0 or r == 0 or c == Dodge.COLS - 1 or r == Dodge.ROWS - 1) and Kit.reach(Vector2i(c, r), run.soul) >= 3:
				edge.append(Vector2i(c, r))
	run.mem = {"at": rng.pick(edge), "next": run.t0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, HOP_MS, 620.0) * (0.85 + 0.3 * rng.real())
	var from: Vector2i = run.mem.at
	var d: Vector2i = run.soul - from
	var to := from + Vector2i(clampi(d.x, -MAX_HOP, MAX_HOP), clampi(d.y, -MAX_HOP, MAX_HOP))
	var dir := Vector2i(signi(to.x - from.x), 0) if absi(to.x - from.x) >= absi(to.y - from.y) else Vector2i(0, signi(to.y - from.y))
	if dir == Vector2i.ZERO:
		dir = Vector2i(0, 1) if to.y < Dodge.ROWS - 1 else Vector2i(0, -1)
	var gap := Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real())
	var land := Kit.squeeze_at(t, gap) # it is only drawn for the last of its air (DodgeRun._bite), so a hop comes sooner
	Kit.squeeze(run, t, land, Kit.plus(to), HIT_MS, "goo", gap, 160.0, {"at": Dodge.index(to.x, to.y), "mark": "ball"})
	var skid := to + dir
	if Dodge.in_box(skid.x, skid.y):
		Kit.land(run, t, land + SKID_MS, Kit.cells_of([skid, skid + dir]), HIT_MS, "goo", {"at": Dodge.index(skid.x, skid.y), "mark": "ball"})
		run.mem.at = skid
	else:
		run.mem.at = to
