## Long fuse (the sapper's second): a fuse is laid from a wall to a bomb near you, drawn thin through its squares, and a spark runs
## down it a square at a time. Each square burns as the spark passes, and the bomb blows in a plus when it arrives. Read where the
## fuse is going, not where the spark is. When it presses, two fuses burn at once.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_MS := 560.0 # before the spark sets off
const STEP_MS := 140.0 # a square of the fuse
const HIT_MS := 300.0
const SHOWS_MS := 780.0 # the bomb shows this long before it blows: the fuse leads to it, but it is not drawn before
const REACH := 2
const REACH_HARD := 3
const EVERY_MS := 1000.0
const FIERCE := 1.05
const EVERY_LEAST_MS := 600.0
const GAP_MS := 200.0 # between the fuses of one volley
const FUSES := 3
const TRIES := 12


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS, EVERY_LEAST_MS)
	var fuses := FUSES if Kit.speed(run) >= FIERCE else 1
	for n in fuses:
		_lay(run, t + n * GAP_MS, t, rng)


static func _lay(run, start: float, t: float, rng: Rng) -> void:
	var step := Kit.ms(run, STEP_MS, 120.0)
	var lead := Kit.warn(run, LEAD_MS, 2)
	var reach := REACH_HARD if Kit.speed(run) >= FIERCE else REACH
	var soul: Vector2i = run.soul
	var bomb := soul
	var path := []
	for i in TRIES:
		bomb = soul if rng.chance(0.5) else Vector2i(clampi(soul.x + rng.int_range(-2, 2), 0, Dodge.COLS - 1), clampi(soul.y + rng.int_range(-2, 2), 0, Dodge.ROWS - 1))
		var from := _edge(bomb, rng)
		path = _route(from, bomb, rng.chance(0.5))
		if path.size() >= 4:
			break
	var cells := Kit.plus(bomb)
	for d in Kit.DIRS:
		for j in range(2, reach + 1):
			cells.append_array(Kit.cells_of([bomb + d * j]))
	var first := start + lead
	var hit_bomb := first + (path.size() - 1) * step + step
	for i in path.size() - 1:
		var p: Vector2i = path[i]
		var k := Dodge.index(p.x, p.y)
		var dir: Vector2i = path[i + 1] - p
		Kit.land(run, t, first + i * step, [k], step * 1.6, "fire", {"at": k, "mark": "ball", "dir": dir, "line": true})
	var before: int = run.hazards.size()
	Kit.land(run, t, hit_bomb, cells, HIT_MS, "blast", {"at": Dodge.index(bomb.x, bomb.y), "mark": "bomb", "mark_warn": true, "shows": Kit.warn(run, SHOWS_MS, 2)})
	if run.hazards.size() > before:
		var h: Dictionary = run.hazards.back()
		h["beat"] = float(h.shows) / 3.0
	print_verbose("longfuse: fuse of %d squares to a bomb on %s, reach %d" % [path.size(), bomb, reach])


## An edge square that lines up with `bomb` a few squares off, on a random side.
static func _edge(bomb: Vector2i, rng: Rng) -> Vector2i:
	var opts := []
	for i in Dodge.COLS:
		opts.append(Vector2i(i, 0))
		opts.append(Vector2i(i, Dodge.ROWS - 1))
	for j in range(1, Dodge.ROWS - 1):
		opts.append(Vector2i(0, j))
		opts.append(Vector2i(Dodge.COLS - 1, j))
	var near := opts.filter(func(e): return Kit.reach(e, bomb) >= 3 and absi(e.x - bomb.x) + absi(e.y - bomb.y) <= 8)
	return rng.pick(near if not near.is_empty() else opts)


## The squares from `from` to `to`: along the columns first or the rows first, one bend at most.
static func _route(from: Vector2i, to: Vector2i, columns_first: bool) -> Array:
	var out := [from]
	var c := from
	while c != to:
		if (columns_first and c.x != to.x) or c.y == to.y:
			c += Vector2i(signi(to.x - c.x), 0)
		else:
			c += Vector2i(0, signi(to.y - c.y))
		out.append(c)
	return out
