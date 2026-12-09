## Swarm (the brood mother's second): a flock three squares wide swoops after you, and it does not turn on the spot: it keeps
## its heading and comes round a little at a time, so it overshoots when you slip sideways and swings back across the box. The
## next squares of its path show ahead of it; a hurt square is where it is passing, not where you were.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 260.0 # a square of its flight
const LEAD_MS := 560.0 # how far ahead its next squares show
const INERTIA := 0.84 # how much of its heading it keeps each square (the rest turns it toward you)
const HIT_STEPS := 1.5 # a square stays lit this many steps


static func begin(run, rng: Rng) -> void:
	var edge := []
	for c in Dodge.COLS:
		for r in Dodge.ROWS:
			if (c == 0 or r == 0 or c == Dodge.COLS - 1 or r == Dodge.ROWS - 1) and Kit.reach(Vector2i(c, r), run.soul) >= 3:
				edge.append(Vector2i(c, r))
	var from: Vector2i = rng.pick(edge)
	run.mem = {"pos": Vector2(from), "vel": (Vector2(run.soul) - Vector2(from)).normalized(), "due": run.t0 + Kit.warn(run, LEAD_MS, 2)}
	print_verbose("swarm: flock starts at %s" % from)


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 150.0)
	var lead := Kit.warn(run, LEAD_MS, 2)
	while run.mem.due - lead <= t:
		var pos: Vector2 = run.mem.pos
		var vel: Vector2 = run.mem.vel
		var want := Vector2(run.soul) - pos
		if want.length() > 0.05:
			vel = (vel * INERTIA + want.normalized() * (1.0 - INERTIA)).normalized()
		pos += vel
		if pos.x < 0.0 or pos.x > Dodge.COLS - 1.0:
			vel.x = -vel.x
		if pos.y < 0.0 or pos.y > Dodge.ROWS - 1.0:
			vel.y = -vel.y
		pos = Vector2(clampf(pos.x, 0.0, Dodge.COLS - 1.0), clampf(pos.y, 0.0, Dodge.ROWS - 1.0))
		run.mem.pos = pos
		run.mem.vel = vel
		var cell := Vector2i(roundi(pos.x), roundi(pos.y))
		var along_x: bool = absf(vel.x) >= absf(vel.y)
		var side := Vector2i(0, 1) if along_x else Vector2i(1, 0)
		var dir := Vector2i(signi(roundi(vel.x * 2.0)), 0) if along_x else Vector2i(0, signi(roundi(vel.y * 2.0)))
		var k := Dodge.index(cell.x, cell.y)
		Kit.land(run, t, run.mem.due, Kit.cells_of([cell, cell + side, cell - side]), step * HIT_STEPS, "bolt", {"at": k, "mark": "arrow", "dir": dir if dir != Vector2i.ZERO else Vector2i(1, 0)})
		run.mem.due += step
