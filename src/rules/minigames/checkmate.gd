## Checkmate (the duelist's trump): a rook, a bishop, a rook and a bishop land one after another, and the lines they take stay lit.
## Then the queen lands and takes every square you could still stand on but one. Read the lines as they land and keep near the
## last free square: with the queen's warning there is time for two steps, no more.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LAND_MS := 560.0 # a piece's warning
const GAP_MS := 340.0 # from one piece to the next
const QUEEN_WARN_MS := 700.0
const QUEEN_HIT_MS := 400.0
const AFTER_MS := 200.0
const MOST_LIT := 34 # squares the three pieces may take
const PIECES := ["R", "B", "R", "B"]
const TRAP := 1.0 # how often lines on you shut the squares beside you till a moment before
const SHUT_GAP_MS := 60.0
const NEAR := 2 # steps from you to the last free square


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "plan": [], "lit": {}}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.plan.is_empty():
		if t < mem.next:
			return
		_start(run, t)
	while not mem.plan.is_empty() and t >= mem.plan[0].plan_at:
		var p: Dictionary = mem.plan.pop_front()
		if p.piece == "Q":
			_queen(run, t, rng, p)
		else:
			_piece(run, t, rng, p)


## Fixes the times of a whole round: when each piece and the queen land, and when everything goes out.
static func _start(run, t: float) -> void:
	var land := Kit.warn(run, LAND_MS, 2)
	var gap := Kit.ms(run, GAP_MS, 320.0)
	var queen_warn := Kit.warn(run, QUEEN_WARN_MS, 3)
	var plan := []
	for i in PIECES.size():
		plan.append({"piece": PIECES[i], "hit": t + land + i * gap, "plan_at": t + i * gap})
	var q_hit: float = plan[-1].hit + queen_warn
	var out := q_hit + Kit.ms(run, QUEEN_HIT_MS, 400.0)
	plan.append({"piece": "Q", "hit": q_hit, "plan_at": plan[-1].hit, "warn": queen_warn})
	for p in plan:
		p.out = out
	run.mem.plan = plan
	run.mem.lit = {}
	run.mem.next = out + Kit.ms(run, AFTER_MS, 300.0)


static func _piece(run, t: float, rng: Rng, p: Dictionary) -> void:
	var lit: Dictionary = run.mem.lit
	var steps := maxi(1, floori((p.hit - t - 80.0) / 200.0))
	var options := []
	for k in Dodge.COLS * Dodge.ROWS:
		options.append(k)
	rng.shuffle(options)
	var best := -1
	var best_cells := []
	for k in options:
		var at := Kit.cell(k)
		var cells: Array = Dodge.rook_cells(at) if p.piece == "R" else Dodge.bishop_cells(at)
		var after := lit.duplicate()
		for c in cells:
			after[c] = true
		var here := Dodge.index(run.soul.x, run.soul.y)
		if after.size() > MOST_LIT:
			continue
		if _exit(run.soul, after) > steps or _room(run.soul, after) < 4:
			continue
		if cells.has(here) and rng.chance(0.0): # a line through where you stand is the pressure; some pieces leave you be
			continue
		best = k
		best_cells = cells
		break
	if best < 0:
		return
	for c in best_cells:
		lit[c] = true
	if best_cells.has(Dodge.index(run.soul.x, run.soul.y)) and rng.chance(TRAP):
		Kit.shut(run, t, p.hit, run.soul, best_cells, SHUT_GAP_MS, "chess") # lines on you: the squares beside you wait till a moment before
	Kit.land(run, t, p.hit, _unique(best_cells), p.out - p.hit, "chess", {"glyph": p.piece, "at": best})


static func _queen(run, t: float, rng: Rng, p: Dictionary) -> void:
	var lit: Dictionary = run.mem.lit
	var free := {}
	for k in Dodge.COLS * Dodge.ROWS:
		if not lit.has(k):
			free[k] = true
	var from := _nearest_free(run.soul, free)
	if from == Vector2i(-1, -1):
		return
	var room := _component(from, free) # every square you could still stand on, walking over free squares
	var here := Dodge.index(run.soul.x, run.soul.y)
	var picks := []
	var worst := -1
	for q in Dodge.COLS * Dodge.ROWS:
		var reach := _queen_reach(Kit.cell(q))
		var rest := []
		for k in room:
			if not reach.has(k):
				rest.append(k)
		if rest.size() != 1:
			continue
		var f := Kit.cell(rest[0])
		var d := absi(f.x - run.soul.x) + absi(f.y - run.soul.y)
		if d > NEAR:
			continue
		var score := d + (0 if rest[0] != here else -3)
		if score > worst:
			worst = score
			picks = []
		if score == worst:
			picks.append(q)
	if picks.is_empty():
		return # nothing leaves exactly one square near you; the lines stand alone this round
	var q: int = rng.pick(picks)
	if _queen_reach(Kit.cell(q)).has(here) and rng.chance(TRAP):
		Kit.shut(run, t, p.hit, run.soul, _queen_reach(Kit.cell(q)), SHUT_GAP_MS, "chess")
	Kit.land(run, t, p.hit, _queen_reach(Kit.cell(q)), p.out - p.hit, "chess", {"glyph": "Q", "at": q})


static func _queen_reach(at: Vector2i) -> Array:
	return _unique(Dodge.rook_cells(at) + Dodge.bishop_cells(at))


static func _unique(cells: Array) -> Array:
	var seen := {}
	for c in cells:
		seen[c] = true
	return seen.keys()


## How many steps from `from` to a square that is not in `lit` (0 if it is not).
static func _exit(from: Vector2i, lit: Dictionary) -> int:
	var dist := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if not lit.has(Dodge.index(c.x, c.y)):
			return dist[c]
		for d in Kit.DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return 99


## How many squares you can walk over that are not in `lit`, from the nearest one.
static func _room(from: Vector2i, lit: Dictionary) -> int:
	var free := {}
	for k in Dodge.COLS * Dodge.ROWS:
		if not lit.has(k):
			free[k] = true
	var start := _nearest_free(from, free)
	return 0 if start == Vector2i(-1, -1) else _component(start, free).size()


static func _nearest_free(from: Vector2i, free: Dictionary) -> Vector2i:
	var dist := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if free.has(Dodge.index(c.x, c.y)):
			return c
		for d in Kit.DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return Vector2i(-1, -1)


## The squares of `free` joined to `from` by squares of `free`.
static func _component(from: Vector2i, free: Dictionary) -> Array:
	var seen := {Dodge.index(from.x, from.y): true}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in Kit.DIRS:
			var n: Vector2i = c + d
			var k := Dodge.index(n.x, n.y)
			if Dodge.in_box(n.x, n.y) and free.has(k) and not seen.has(k):
				seen[k] = true
				queue.append(n)
	return seen.keys()
