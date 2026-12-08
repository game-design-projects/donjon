## Getaway (the bandit's game, docs/MONSTER_GAMES.md): you start at the left of the box and the door is on the right, with crates
## about. Guards stand between: each time you take a step, every guard takes one toward you (by the shortest way round the
## crates) every other step of yours, so you are the quicker; and when you stand still too long they step anyway. A guard that reaches you throws you back to the start (a hit). At
## the door you are away (something done right) and the next getaway is laid out. A higher level has more guards and crates,
## and guards that lose patience sooner.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const GUARDS := [1, 1, 2, 2, 3]
const CRATES := [3, 4, 4, 5, 6]
const WAIT_MS := [1600.0, 1400.0, 1250.0, 1100.0, 950.0] # how long guards wait for you to move before they step anyway, divided by tempo()
const WAIT_LEAST_MS := 650.0
const AWAY_MS := 400.0 # the door shines this long before the next getaway is laid out
const EVERY := 2 # guards step once for this many steps of yours
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "guards": [], "door": Vector2i.ZERO, "start": Vector2i.ZERO, "starts": [],
		"waited": run.t0, "away_at": -1e9, "caught_at": -1e9, "caught": Vector2i(-1, -1)}
	_lay(run, run.t0)


static func wait_ms(run) -> float:
	return maxf(WAIT_LEAST_MS, WAIT_MS[run.level - 1] / run.tempo())


## A new getaway: you on the left, the door on the right, crates and guards between, laid so the door can be reached.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	for tries in 40:
		run.blocked = {}
		mem.dists = []
		var start := Vector2i(0, mem.rng.int_range(1, 5))
		var door := Vector2i(Dodge.COLS - 1, mem.rng.int_range(0, 6))
		for i in CRATES[run.level - 1]:
			var c := Vector2i(mem.rng.int_range(2, 4), mem.rng.int_range(0, 6))
			run.blocked[Dodge.index(c.x, c.y)] = true
		if dist(run, start, door) < 0:
			continue
		var guards := []
		for i in GUARDS[run.level - 1]:
			for g_try in 20:
				var g := Vector2i(mem.rng.int_range(4, 6), mem.rng.int_range(0, 6))
				if not run.blocked.has(Dodge.index(g.x, g.y)) and g != door and not guards.has(g) and dist(run, g, start) >= 5:
					guards.append(g)
					break
		mem.dists = _table(run)
		mem.start = start
		mem.door = door
		mem.guards = guards
		mem.starts = guards.duplicate()
		run.soul = start
		mem.waited = t
		return


## Steps from `a` to `b` round the crates, or -1: read from the layout's table of them (`_table`).
static func dist(run, a: Vector2i, b: Vector2i) -> int:
	var table: Array = run.mem.get("dists", [])
	if table.is_empty():
		return _walk(run, a, b)
	return table[Dodge.index(a.x, a.y)][Dodge.index(b.x, b.y)]


## Every square's steps to every other, round this layout's crates.
static func _table(run) -> Array:
	var out := []
	for k in Dodge.COLS * Dodge.ROWS:
		var row := []
		row.resize(Dodge.COLS * Dodge.ROWS)
		row.fill(-1)
		var a := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		if not run.blocked.has(k):
			var seen := {a: 0}
			var queue := [a]
			while not queue.is_empty():
				var c: Vector2i = queue.pop_front()
				row[Dodge.index(c.x, c.y)] = seen[c]
				for d in DIRS:
					var n: Vector2i = c + d
					if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not seen.has(n):
						seen[n] = seen[c] + 1
						queue.append(n)
		out.append(row)
	return out


static func _walk(run, a: Vector2i, b: Vector2i) -> int:
	var seen := {a: 0}
	var queue := [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == b:
			return seen[c]
		for d in DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not seen.has(n):
				seen[n] = seen[c] + 1
				queue.append(n)
	return -1


## Where a guard at `g` steps to go after `to`: the first step of a shortest way, the same every time.
static func chase(run, g: Vector2i, to: Vector2i) -> Vector2i:
	var best := g
	var best_d := dist(run, g, to)
	for d in DIRS:
		var n: Vector2i = g + d
		if not Dodge.in_box(n.x, n.y) or run.blocked.has(Dodge.index(n.x, n.y)):
			continue
		var nd := dist(run, n, to)
		if nd >= 0 and (best_d < 0 or nd < best_d):
			best = n
			best_d = nd
	return best


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if t - float(mem.away_at) < AWAY_MS:
		return
	if mem.get("pending_lay", false):
		mem.pending_lay = false
		_lay(run, t)
		return
	if t - float(mem.waited) >= wait_ms(run):
		mem.waited = t
		_guards_step(run, t, events)


static func _guards_step(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	var next := []
	for g in mem.guards:
		var n := chase(run, g, run.soul)
		next.append(n if not next.has(n) else g)
	mem.guards = next
	if next.has(run.soul):
		_caught(run, t, events)


static func _caught(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.caught_at = t
	mem.caught = run.soul
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # caught on your own step: the hit lands with the next update
	run.soul = mem.start
	mem.guards = mem.starts.duplicate()
	mem.waited = t


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("guards") or t - float(mem.away_at) < AWAY_MS:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	mem.waited = t
	mem.steps = int(mem.get("steps", 0)) + 1
	if mem.guards.has(to):
		_caught(run, t)
		return true
	if to == mem.door:
		mem.away_at = t
		mem.pending_lay = true
		run.win(null, 2, "good")
		return true
	if mem.steps % EVERY == 0:
		_guards_step(run, t)
	return true
