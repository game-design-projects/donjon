## Home (the snake's game, docs/MONSTER_GAMES.md): you are a snake, several squares long, and your body follows your head square
## for square. Your burrow is a straight tunnel in the rock, one square wide and just as long as you: get all of you into it,
## head first to its end (something done right), before the hawk's shadow, crossing the box, reaches you (a hit, and you start
## again). You can't turn back over your own neck or crawl into rock. A higher level makes you longer, the rock more twisted
## and the hawk quicker.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const LENGTH := [3, 3, 4, 4, 5] # by level
const ROCKS := [2, 3, 3, 4, 5] # loose rocks besides the tunnel's walls, by level
const HAWK_MS := [5200.0, 4700.0, 4800.0, 4400.0, 4200.0] # from a start to the hawk reaching you, by level, divided by tempo()
const HAWK_LEAST_MS := 2800.0
const HOME_MS := 500.0 # snug in the burrow this long before the next
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.free = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "body": [], "burrow": [], "start": [], "home_at": -1e9, "caught_at": -1e9,
		"from": run.t0, "pending": false}
	_lay(run, run.t0)


static func hawk_ms(run) -> float:
	return maxf(HAWK_LEAST_MS, HAWK_MS[run.level - 1] / run.tempo())


## A tunnel along one edge of the box with rock either side, loose rocks, and you somewhere you can get home from.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = LENGTH[run.level - 1]
	for tries in 60:
		run.blocked = {}
		var row: int = mem.rng.int_range(1, 5)
		var left: bool = mem.rng.chance(0.5)
		var burrow := [] # from its mouth to its end
		for i in n:
			burrow.append(Vector2i(n - 1 - i if left else Dodge.COLS - n + i, row))
		for c in burrow:
			for dy in [-1, 1]:
				run.blocked[Dodge.index(c.x, c.y + dy)] = true
		var end_beyond: Vector2i = burrow.back() + (Vector2i(-1, 0) if left else Vector2i(1, 0))
		if Dodge.in_box(end_beyond.x, end_beyond.y):
			run.blocked[Dodge.index(end_beyond.x, end_beyond.y)] = true
		for i in ROCKS[run.level - 1]:
			var r := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if not burrow.has(r) and r != burrow[0] + (Vector2i(1, 0) if left else Vector2i(-1, 0)):
				run.blocked[Dodge.index(r.x, r.y)] = true
		# you: lying straight somewhere out of the tunnel
		var bodies := []
		for k in Dodge.COLS * Dodge.ROWS:
			var head := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
			for d in DIRS:
				var body := []
				for i in n:
					var c: Vector2i = head + d * i
					if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)) or burrow.has(c):
						break
					body.append(c)
				if body.size() == n and absi(head.x - burrow[0].x) + absi(head.y - burrow[0].y) >= 3:
					bodies.append(body)
		if bodies.is_empty():
			continue
		var body: Array = bodies[mem.rng.int_range(0, bodies.size() - 1)]
		mem.burrow = burrow
		mem.body = body
		if solve(run, body).is_empty():
			continue
		mem.start = body.duplicate()
		mem.from = t
		return


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.pending:
		if t - float(mem.home_at) >= HOME_MS:
			mem.pending = false
			_lay(run, t)
		return
	if t - float(mem.from) >= hawk_ms(run):
		mem.caught_at = t
		run.hurt(t, events)
		mem.body = mem.start.duplicate()
		mem.from = t


## Whether the head can go to `to` from `body`: in the box, not rock, not your own body (but the tail, which moves on).
static func can(run, body: Array, to: Vector2i) -> bool:
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		return false
	var rest: Array = body.slice(0, body.size() - 1)
	return not rest.has(to)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("body", []).is_empty() or mem.pending:
		return true
	var to: Vector2i = mem.body[0] + d
	if not can(run, mem.body, to):
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.body.push_front(to)
	mem.body.pop_back()
	if is_home(mem.body, mem.burrow):
		mem.home_at = t
		mem.pending = true
		run.win(null, 2, "good")
	return true


static func is_home(body: Array, burrow: Array) -> bool:
	return body[0] == burrow.back() and body.all(func(c): return burrow.has(c))


## The shortest way home from `body`, as steps ([] when there is none): a search over where the whole body lies.
static func solve(run, body: Array) -> Array:
	var burrow: Array = run.mem.burrow
	var start := body.duplicate()
	var seen := {str(start): true}
	var queue := [[start, []]]
	var looked := 0
	while not queue.is_empty() and looked < 20000:
		var s: Array = queue.pop_front()
		looked += 1
		for d in DIRS:
			var b: Array = s[0]
			var to: Vector2i = b[0] + d
			if not can(run, b, to):
				continue
			var nb: Array = [to] + b.slice(0, b.size() - 1)
			var steps: Array = s[1] + [d]
			if is_home(nb, burrow):
				return steps
			var k := str(nb)
			if seen.has(k):
				continue
			seen[k] = true
			queue.append([nb, steps])
	return []
