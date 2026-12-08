## Nursery (the brood mother's game, docs/MONSTER_GAMES.md): her babies hop after you in a line, each into the square the baby
## in front of it stood on, one hop a beat. Lead them over the box to the row of little beds: a baby that hops onto a bed with
## nobody in it tucks in, and the line goes on without it. All tucked in: something done right, and the next nursery is laid out.
## Walk faster than they hop and the line stretches; stretch it too far and a baby is lost (a hit, and you all start again). A
## higher level has more babies, more rocks in the way and quicker hops.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const BABIES := [2, 2, 3, 3, 4]
const ROCKS := [3, 4, 5, 6, 7]
const HOP_MS := [320.0, 310.0, 300.0, 290.0, 280.0] # one hop of the line, by level, divided by tempo()
const HOP_LEAST_MS := 190.0
const WAY := [[4, 7], [4, 8], [5, 9], [6, 10], [6, 11]] # the fewest and the most squares from you to the first bed, by level
const LEASH := 3 # how many squares of your trail the first baby may lag behind you (one more for each baby behind it)
const DONE_MS := 500.0
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	print_verbose("nursery: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "trail": [], "p": [], "tucked": [], "cots": [], "taken": {}, "tail": Vector2i.ZERO,
		"route": [], "start": Vector2i.ZERO, "next_hop": run.t0, "hop_at": run.t0, "done_at": -1e9, "lost_at": -1e9, "pending": false,
		"owed": false, "charged": false, "tuck_at": -1e9}
	_lay(run, run.t0)


static func hop_ms(run) -> float:
	return maxf(HOP_LEAST_MS, HOP_MS[run.level - 1] / run.tempo())


## A new nursery: a row of beds high in the box, you low down, rocks between; the way from you to the beds and along them is kept.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = BABIES[run.level - 1]
	for tries in 80:
		run.blocked = {}
		var row: int = mem.rng.int_range(0, 1)
		var x0: int = mem.rng.int_range(1, 6 - n)
		var cots := []
		for k in n:
			cots.append(Vector2i(x0 + k, row))
		var tail := Vector2i(x0 + n, row)
		for i in ROCKS[run.level - 1]:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(1, 6))
			if not cots.has(c) and c != tail and c.y != row:
				run.blocked[Dodge.index(c.x, c.y)] = true
		var start := Vector2i(mem.rng.int_range(0, 2), mem.rng.int_range(5, 6))
		if run.blocked.has(Dodge.index(start.x, start.y)):
			continue
		var way := _path(run, start, cots[0], cots)
		if way.size() < WAY[run.level - 1][0] or way.size() > WAY[run.level - 1][1]:
			continue
		var route: Array = way.duplicate()
		for k in range(1, n):
			route.append(cots[k])
		route.append(tail)
		mem.cots = cots
		mem.tail = tail
		mem.route = route
		mem.start = start
		_reset(run, t)
		return


## Everyone back at the start, none tucked in.
static func _reset(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = mem.cots.size()
	mem.trail = [mem.start]
	mem.p = []
	mem.tucked = []
	for i in n:
		mem.p.append(-(i + 1))
		mem.tucked.append(false)
	mem.taken = {}
	mem.pending = false
	mem.next_hop = t + hop_ms(run)
	mem.hop_at = t
	run.soul = mem.start


## The shortest way from `a` to `b` (both included) round the rocks and the beds but `b`; [] when there is none.
static func _path(run, a: Vector2i, b: Vector2i, avoid: Array) -> Array:
	var prev := {a: a}
	var queue := [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == b:
			var way := [b]
			while way[0] != a:
				way.push_front(prev[way[0]])
			return way
		for d in DIRS:
			var n: Vector2i = c + d
			if Dodge.in_box(n.x, n.y) and not run.blocked.has(Dodge.index(n.x, n.y)) and not prev.has(n) and (n == b or not avoid.has(n)):
				prev[n] = c
				queue.append(n)
	return []


static func head(run) -> int:
	return run.mem.trail.size() - 1


## Where baby `i` is: the square of your trail it has hopped to (huddled at the start until it has set out).
static func cell_of(run, i: int) -> Vector2i:
	return run.mem.trail[maxi(0, int(run.mem.p[i]))]


## How many squares of the trail baby `i` lags, and how many it may.
static func lag(run, i: int) -> int:
	return head(run) - int(run.mem.p[i])


static func may(i: int) -> int:
	return LEASH + i


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_lay(run, t)
		return
	if t >= mem.next_hop:
		mem.next_hop = t + hop_ms(run)
		mem.hop_at = t
		_hop(run, t, events)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


## One hop of the line: from the front, each baby takes the square the one in front of it was on; one on an empty bed tucks in.
static func _hop(run, t: float, events: Array) -> void:
	var mem: Dictionary = run.mem
	var ahead: int = head(run)
	for i in mem.p.size():
		if mem.tucked[i]:
			continue
		if mem.p[i] < ahead - 1:
			mem.p[i] += 1
		ahead = mem.p[i]
		var c: Vector2i = cell_of(run, i)
		if mem.p[i] >= 0 and mem.cots.has(c) and not mem.taken.has(c):
			mem.taken[c] = i
			mem.tucked[i] = true
			mem.tuck_at = t
			events.append({"type": "sound", "name": "tick"})
	if mem.tucked.all(func(x): return x):
		mem.pending = true
		mem.done_at = t
		run.win(events, 2, "good")


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.trail.is_empty() or mem.pending:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	mem.trail.append(to)
	for i in mem.p.size():
		if not mem.tucked[i] and lag(run, i) > may(i):
			mem.lost_at = t
			print_verbose("nursery: baby %d lost, %d squares behind" % [i, lag(run, i)])
			mem.owed = true # the hit lands with the next update
			_reset(run, t)
			break
	return true
