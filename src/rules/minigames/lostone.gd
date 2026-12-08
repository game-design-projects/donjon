## Lost one (the brood mother's trump, docs/MONSTER_GAMES.md): a baby is lost in a maze of rock and you go in from the door at its
## corner to find it. Step onto it and it follows you, a square behind; bring it out of the door (something done right) and she
## lays out another maze. You unwind a thread as you go, a square a step, there and back: run it out and it snaps (a hit), you
## are back at the door and the thread is whole again; the third snap ends it. A higher level has a bigger maze, a baby further in
## and less thread to spare.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ROOMS := [3, 3, 4, 4, 4] # rooms along a side of the maze, by level
const DEPTH := [0.3, 0.4, 0.4, 0.5, 0.6] # how far down the rooms ranked by their way from the door the baby lies, by level
const BRAID := [3, 2, 2, 1, 0] # walls knocked down besides the maze's own ways, by level
const SPARE := [12, 10, 9, 8, 6] # steps of thread beyond the shortest way there and back, by level
const DONE_MS := 450.0
const SNAPS := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	print_verbose("lostone: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "start": Vector2i.ZERO, "baby": Vector2i.ZERO, "found": false, "last": Vector2i.ZERO,
		"steps": 0, "budget": 0, "snaps": 0, "dist_exit": [], "dist_baby": [], "done_at": -1e9, "snap_at": -1e9, "found_at": -1e9,
		"pending": false, "owed": false, "charged": false}
	_lay(run)


## A maze by walking and backing out, a few more ways opened, the door in the bottom-left corner and the baby in a room the level's far.
static func _lay(run) -> void:
	var mem: Dictionary = run.mem
	var n: int = ROOMS[run.level - 1]
	var o: int = (Dodge.COLS - (2 * n - 1)) / 2
	run.blocked = {}
	for k in Dodge.COLS * Dodge.ROWS:
		run.blocked[k] = true
	var seen := {Vector2i(0, n - 1): true}
	var stack := [Vector2i(0, n - 1)]
	_open(run, o, Vector2i(0, n - 1))
	while not stack.is_empty():
		var r: Vector2i = stack.back()
		var next := []
		for d in DIRS:
			var q: Vector2i = r + d
			if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n and not seen.has(q):
				next.append(q)
		if next.is_empty():
			stack.pop_back()
			continue
		var q: Vector2i = next[mem.rng.int_range(0, next.size() - 1)]
		seen[q] = true
		_open(run, o, q)
		_open(run, o, r, q - r)
		stack.append(q)
	for i in BRAID[run.level - 1]:
		var r := Vector2i(mem.rng.int_range(0, n - 1), mem.rng.int_range(0, n - 1))
		var d: Vector2i = DIRS[mem.rng.int_range(0, 3)]
		var q: Vector2i = r + d
		if q.x >= 0 and q.y >= 0 and q.x < n and q.y < n:
			_open(run, o, r, d)
	var start := Vector2i(o, o + 2 * (n - 1))
	mem.start = start
	mem.dist_exit = _dists(run, start)
	var rooms := []
	for ry in n:
		for rx in n:
			var c := Vector2i(o + 2 * rx, o + 2 * ry)
			if c != start:
				rooms.append(c)
	rooms.sort_custom(func(a, b): return mem.dist_exit[Dodge.index(a.x, a.y)] < mem.dist_exit[Dodge.index(b.x, b.y)])
	mem.baby = rooms[int(floor(DEPTH[run.level - 1] * (rooms.size() - 1)))]
	mem.dist_baby = _dists(run, mem.baby)
	print_verbose("lostone: baby at %s, thread %d" % [mem.baby, 2 * int(mem.dist_exit[Dodge.index(mem.baby.x, mem.baby.y)]) + SPARE[run.level - 1]])
	mem.budget = 2 * int(mem.dist_exit[Dodge.index(mem.baby.x, mem.baby.y)]) + SPARE[run.level - 1]
	_restart(run)
	mem.pending = false


## Opens room `r` of the maze (its square), and with `d` the passage from it that way.
static func _open(run, o: int, r: Vector2i, d := Vector2i.ZERO) -> void:
	var c := Vector2i(o + 2 * r.x, o + 2 * r.y) + d
	run.blocked.erase(Dodge.index(c.x, c.y))


static func _dists(run, from: Vector2i) -> Array:
	var out := []
	out.resize(Dodge.COLS * Dodge.ROWS)
	out.fill(-1)
	out[Dodge.index(from.x, from.y)] = 0
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in DIRS:
			var q: Vector2i = c + d
			if Dodge.in_box(q.x, q.y) and not run.blocked.has(Dodge.index(q.x, q.y)) and out[Dodge.index(q.x, q.y)] < 0:
				out[Dodge.index(q.x, q.y)] = out[Dodge.index(c.x, c.y)] + 1
				queue.append(q)
	return out


## You at the door with the thread whole and the baby not found.
static func _restart(run) -> void:
	var mem: Dictionary = run.mem
	run.soul = mem.start
	mem.last = mem.start
	mem.found = false
	mem.steps = 0


## Where the baby is: where it was lost, or, found, the square you have just left.
static func baby_at(run) -> Vector2i:
	return run.mem.last if run.mem.found else run.mem.baby


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending and t - float(mem.done_at) >= DONE_MS:
		_lay(run)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.dist_exit.is_empty() or mem.pending:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.last = run.soul
	run.soul = to
	mem.steps += 1
	if not mem.found and to == mem.baby:
		mem.found = true
		mem.found_at = t
		run.tell({"type": "sound", "name": "good"})
	if mem.found and to == mem.start:
		mem.pending = true
		mem.done_at = t
		run.win(null, 3, "good")
	elif mem.steps > mem.budget:
		mem.snap_at = t
		mem.snaps += 1
		mem.owed = true # the hit lands with the next update
		_restart(run)
		if mem.snaps >= SNAPS:
			run.finish(t)
	return true
