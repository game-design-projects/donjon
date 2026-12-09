## Patrol (the bandit's third): a guard walks round the edge of the box a square at a time, looking in across it; what it sees,
## four squares deep, it stabs. Its next look shows a step ahead, so stay behind it or beyond its reach. Now and then it turns
## round and walks back. When fierce a second guard walks the other side.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 340.0
const SIGHT := 4 # squares it sees in from the edge, its own included
const TURN_CHANCE := 0.1 # each step, that it turns round
const FIERCE := 1.35
const GAP_MS := Vector2(50.0, 110.0) # how long before a look lands the squares beside yours clear (Kit.hold)


static func begin(run, rng: Rng) -> void:
	var ring := _ring()
	var first: int = rng.int_range(0, ring.size() - 1)
	var guards := [{"i": first, "way": 1 if rng.chance(0.5) else -1}]
	if Kit.speed(run) >= FIERCE:
		guards.append({"i": (first + ring.size() / 2) % ring.size(), "way": -guards[0].way})
	run.mem = {"ring": ring, "guards": guards, "due": run.t0 + Kit.warn(run, 0.0, 2)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 200.0)
	var warn := maxf(step * 1.5, Kit.warn(run, 0.0, 1))
	var ring: Array = run.mem.ring
	while run.mem.due - warn <= t:
		for g in run.mem.guards:
			if rng.chance(TURN_CHANCE):
				g.way = -g.way
			g.i = posmod(g.i + g.way, ring.size())
			var at: Vector2i = ring[g.i]
			var look := _inward(at)
			var seen := []
			for d in SIGHT:
				seen.append(at + look * d)
			var cells := Kit.cells_of(seen)
			Kit.land(run, t, run.mem.due, cells, step, "chess", {"at": Dodge.index(at.x, at.y), "mark": "eye", "dir": look, "mark_warn": true, "shows": warn})
			Kit.hold(run, t, cells, run.mem.due - Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real()), "chess", 160.0)
		run.mem.due += step


## The edge squares, clockwise from the top left (the corners are left out: a guard turns there).
static func _ring() -> Array:
	var out := []
	for c in range(1, Dodge.COLS - 1):
		out.append(Vector2i(c, 0))
	for r in range(1, Dodge.ROWS - 1):
		out.append(Vector2i(Dodge.COLS - 1, r))
	for c in range(Dodge.COLS - 2, 0, -1):
		out.append(Vector2i(c, Dodge.ROWS - 1))
	for r in range(Dodge.ROWS - 2, 0, -1):
		out.append(Vector2i(0, r))
	return out


## Which way a guard on edge square `at` looks: into the box.
static func _inward(at: Vector2i) -> Vector2i:
	if at.y == 0:
		return Vector2i(0, 1)
	if at.y == Dodge.ROWS - 1:
		return Vector2i(0, -1)
	if at.x == 0:
		return Vector2i(1, 0)
	return Vector2i(-1, 0)
