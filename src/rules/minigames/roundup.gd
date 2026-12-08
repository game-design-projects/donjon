## Roundup (the splitter's game, docs/MONSTER_GAMES.md): little blobs stand about the box and a pen (a fence round three squares of
## the top row) waits at the top. A little one runs from you: each time you step, every one within two squares of you hops a
## square away (along the longer way between you, round whatever is in the road). A little one that hops into the pen stays
## there. All of them in: something done right, and another lot is let out. Out of time with some still loose: a hit, and they are
## gone. The third miss ends it. A higher level lets out more, with crates in the way, and gives you less time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8800.0
const BABIES := [1, 1, 2, 2, 3]
const CRATES := [0, 0, 0, 2, 3]
const ROUND_MS := [4200.0, 4200.0, 4400.0, 4600.0, 4800.0] # to get them all in, divided by tempo()
const ROUND_LEAST_MS := 3000.0
const DONE_MS := 350.0
const SCARE := 2 # a little one this near you (steps) runs
const MISSES := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const PEN := [Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]
const START := Vector2i(3, 6)
const MOST_NODES := 6000
static var _memo := {}


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "babies": [], "phase": "rest", "next": run.t0 + 200.0, "ends": run.t0, "done_at": -1e9,
		"missed_at": -1e9, "penned_at": -1e9, "penned": [], "misses": 0, "scared_at": -1e9}


static func round_ms(run) -> float:
	return maxf(ROUND_LEAST_MS, ROUND_MS[run.level - 1] / run.tempo())


static func in_pen(c: Vector2i) -> bool:
	return PEN.has(c)


static func free_at(run, c: Vector2i) -> bool:
	return Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y))


static func _sorted(babies: Array) -> Array:
	var out := babies.duplicate()
	out.sort_custom(func(a, b): return a.y * 7 + a.x < b.y * 7 + b.x)
	return out


## One step by you to `you`: every little one within SCARE of you hops away. Returns {babies (those still loose, in order), penned (cells
## of those that hopped into the pen)}.
static func flee(run, babies: Array, you: Vector2i) -> Dictionary:
	var now: Array = babies.duplicate()
	var penned := []
	var i := 0
	while i < now.size():
		var b: Vector2i = now[i]
		var d: Vector2i = b - you
		if absi(d.x) + absi(d.y) > SCARE:
			i += 1
			continue
		var first: Vector2i
		var second: Vector2i
		var vert := Vector2i(0, 1 if d.y > 0 else -1) if d.y != 0 else Vector2i(0, -1)
		var horz := Vector2i(1 if d.x > 0 else -1, 0) if d.x != 0 else Vector2i(1 if b.x < 3 else -1, 0)
		if absi(d.x) > absi(d.y):
			first = horz
			second = vert
		else:
			first = vert
			second = horz
		var moved := false
		for step in [first, second]:
			var to: Vector2i = b + step
			if to == you or not free_at(run, to) or now.has(to):
				continue
			now[i] = to
			moved = true
			break
		if moved and in_pen(now[i]):
			penned.append(now[i])
			now.remove_at(i)
			continue
		i += 1
	return {"babies": _sorted(now), "penned": penned}


static func pen_dist(b: Vector2i) -> int:
	return b.y + maxi(0, 2 - b.x) + maxi(0, b.x - 4)


static func _state_id(run, you: Vector2i, babies: Array) -> String:
	return "%d|%s|%d" % [you.y * 7 + you.x, str(babies.map(func(b): return b.y * 7 + b.x)), hash(run.blocked.keys())]


## The first step (a direction) of a way to herd them all in from here, as a key name; "" when none was found.
static func solve(run, you: Vector2i, babies: Array) -> String:
	if babies.is_empty():
		return ""
	var id := _state_id(run, you, babies)
	if _memo.has(id):
		return _memo[id]
	if _memo.size() > 40000:
		_memo.clear()
	var nodes := [[you, babies, -1, ""]]
	var seen := {id: true}
	var open := {}
	var low := 1 << 30
	var h0 := _heur(you, babies)
	open[h0] = [0]
	low = h0
	var looked := 0
	var found := -1
	while looked < MOST_NODES and found < 0:
		while low < 1 << 20 and not open.has(low):
			low += 1
			if low > 400:
				low = 1 << 30
		if low >= 1 << 20:
			break
		var idx: int = open[low].pop_back()
		if open[low].is_empty():
			open.erase(low)
		looked += 1
		var n: Array = nodes[idx]
		for name in KEYS:
			var to: Vector2i = n[0] + KEYS[name]
			if not free_at(run, to) or n[1].has(to):
				continue
			var r := flee(run, n[1], to)
			var nb: Array = r.babies
			var nid := _state_id(run, to, nb)
			if seen.has(nid):
				continue
			seen[nid] = true
			nodes.append([to, nb, idx, name])
			if nb.is_empty():
				found = nodes.size() - 1
				break
			var h := _heur(to, nb)
			if not open.has(h):
				open[h] = []
			open[h].append(nodes.size() - 1)
			low = mini(low, h)
	if found < 0:
		_memo[id] = ""
		return ""
	var i := found
	while i > 0:
		var parent: int = nodes[i][2]
		var p: Array = nodes[parent]
		_memo[_state_id(run, p[0], p[1])] = nodes[i][3]
		i = parent
	return _memo[id]


const KEYS := {"up": Vector2i(0, -1), "right": Vector2i(1, 0), "down": Vector2i(0, 1), "left": Vector2i(-1, 0)}


static func _heur(you: Vector2i, babies: Array) -> int:
	var sum := 0
	var near := 99
	for b in babies:
		sum += pen_dist(b)
		near = mini(near, absi(b.x - you.x) + absi(b.y - you.y))
	return sum * 4 + near


## A new lot: crates, babies loose, you at the foot; laid so the bot's search finds a way (so a person can).
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	for tries in 30:
		run.blocked = {}
		for i in CRATES[run.level - 1]:
			var c := Vector2i(rng.int_range(0, 6), rng.int_range(2, 5))
			run.blocked[Dodge.index(c.x, c.y)] = true
		var babies := []
		while babies.size() < BABIES[run.level - 1]:
			var c := Vector2i(rng.int_range(0, 6), rng.int_range(2, 5))
			if free_at(run, c) and not babies.has(c) and absi(c.x - START.x) + absi(c.y - START.y) > 3:
				babies.append(c)
		babies = _sorted(babies)
		if solve(run, START, babies) != "":
			mem.babies = babies
			break
	run.soul = START
	mem.ends = t + round_ms(run)
	mem.phase = "play"
	mem.penned = []


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	match mem.phase:
		"rest":
			if t >= mem.next:
				if t + round_ms(run) * 0.6 > run.end_t:
					mem.phase = "done"
					return
				_lay(run, t)
		"play":
			if t >= mem.ends:
				mem.missed_at = t
				mem.misses = int(mem.misses) + 1
				run.hurt(t, events)
				mem.babies = []
				mem.phase = "rest"
				mem.next = t + DONE_MS
				if mem.misses >= MISSES:
					run.finish(t)
			elif mem.babies.is_empty():
				mem.phase = "rest"
				mem.next = t + DONE_MS


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return true
	var to: Vector2i = run.soul + d
	if (d.x == 0 and d.y == 0) or not free_at(run, to) or mem.babies.has(to):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	var before: int = mem.babies.size()
	var r := flee(run, mem.babies, to)
	if not r.babies.is_empty() or r.penned.size() < before:
		mem.scared_at = t
	mem.babies = r.babies
	for c in r.penned:
		mem.penned.append(c)
		mem.penned_at = t
		run.tell({"type": "sound", "name": "tick"})
	if mem.babies.is_empty():
		mem.done_at = t
		run.win(null, 2, "good")
	return true
