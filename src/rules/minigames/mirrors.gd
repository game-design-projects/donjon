## Mirrors (the gazer's game, docs/MONSTER_GAMES.md): the gazer's eye is on the left wall and its gaze runs along its row; mirrors stand
## about the box, each a slash one way or the other, and the gaze turns at each. Step onto a mirror to turn it over. When the gaze lands
## on the crystal it shines (something done right) and another board is laid; the time up, and the gaze goes into you (a hit). More
## mirrors to turn, and some that lead it astray, at a higher level.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const MIRRORS := [1, 2, 2, 3, 3] # on the gaze's way
const TURNED := [1, 1, 2, 2, 3] # how many of them start turned the wrong way
const DECOYS := [0, 1, 1, 2, 2] # mirrors off the way
const ROUND_MS := [3600.0, 3600.0, 3600.0, 3500.0, 3400.0] # a board's time, by level, divided by tempo()
const STEP_MS := 130.0 # what a board is made fair for: a hand's step
const NEXT_MS := 600.0 # between a board and the next
static var _memo := {}


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "mirrors": {}, "eye": 3, "crystal": Vector2i.ZERO, "phase": "play", "from": run.t0,
		"ended_at": -1e9, "result": "", "turned_at": -1e9, "turned": Vector2i(-1, -1), "id": 0}
	_lay(run, run.t0)


## `/` and `\` bounce a gaze going `d`.
static func bounce(d: Vector2i, slash: bool) -> Vector2i:
	return Vector2i(-d.y, -d.x) if slash else Vector2i(d.y, d.x)


## The squares the gaze crosses from the eye at the left wall of row `eye`, through `mirrors` (square -> true for a slash), and whether
## it lands on `crystal`.
static func trace(mirrors: Dictionary, eye: int, crystal: Vector2i) -> Dictionary:
	var cells := []
	var c := Vector2i(1, eye)
	var d := Vector2i(1, 0)
	var lit := false
	for i in 80:
		if not Dodge.in_box(c.x, c.y):
			break
		cells.append(c)
		if c == crystal:
			lit = true
			break
		if mirrors.has(c):
			d = bounce(d, mirrors[c])
		c += d
	return {"cells": cells, "lit": lit}


## The squares you cannot walk on: the eye's and the crystal's.
static func fixed(mem: Dictionary) -> Dictionary:
	return {mem.crystal: true, Vector2i(0, int(mem.eye)): true}


static func round_ms(run) -> float:
	return ROUND_MS[run.level - 1] / run.tempo()


## A board: the gaze's way is built from the eye with MIRRORS turns and ends on the crystal; some mirrors are then turned the wrong way
## and decoys scattered. It is laid so the way to turning them back can be walked in time.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	for tries in 200:
		var eye: int = mem.rng.int_range(1, 5)
		var way := {} # the squares of the way
		var solved := {} # mirror square -> slash
		var c := Vector2i(1, eye)
		var d := Vector2i(1, 0)
		var ok := true
		way[c] = true
		for m in MIRRORS[run.level - 1]:
			var span: int = mem.rng.int_range(1, 4)
			var cells := []
			for i in span:
				var n: Vector2i = c + d
				if not Dodge.in_box(n.x, n.y) or way.has(n):
					break
				c = n
				cells.append(c)
				way[c] = true
			if cells.size() < span or c.x < 1:
				ok = false
				break
			# turn: pick the way (a slash or a back-slash) whose new direction has room
			var slash: bool = mem.rng.chance(0.5)
			var nd: Vector2i = bounce(d, slash)
			if not Dodge.in_box(c.x + nd.x, c.y + nd.y) or way.has(c + nd):
				slash = not slash
				nd = bounce(d, slash)
				if not Dodge.in_box(c.x + nd.x, c.y + nd.y) or way.has(c + nd):
					ok = false
					break
			solved[c] = slash
			d = nd
		if not ok:
			continue
		var last: int = mem.rng.int_range(1, 3)
		var steps := 0
		while steps < last:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or way.has(n):
				break
			c = n
			way[c] = true
			steps += 1
		if steps < 1:
			continue
		var crystal: Vector2i = c
		if not trace(solved, eye, crystal).lit:
			continue
		var mirrors: Dictionary = solved.duplicate()
		var keys: Array = mirrors.keys()
		mem.rng.shuffle(keys)
		for i in mini(TURNED[run.level - 1], keys.size()):
			mirrors[keys[i]] = not mirrors[keys[i]]
		var decoys := 0
		for g in 60:
			if decoys >= DECOYS[run.level - 1]:
				break
			var dc := Vector2i(mem.rng.int_range(1, 6), mem.rng.int_range(0, 6))
			if not way.has(dc) and not mirrors.has(dc) and dc != Vector2i(0, eye):
				mirrors[dc] = mem.rng.chance(0.5)
				decoys += 1
		if trace(mirrors, eye, crystal).lit:
			continue
		var from := Vector2i(mem.rng.int_range(1, 6), mem.rng.int_range(0, 6))
		if from == crystal or from == Vector2i(0, eye):
			continue
		mem.id += 1
		mem.mirrors = mirrors
		mem.eye = eye
		mem.crystal = crystal
		run.soul = from
		var plan: Array = solve(run)
		if plan.is_empty() or plan.size() * STEP_MS > 0.5 * ROUND_MS[run.level - 1]:
			continue
		mem.phase = "play"
		mem.from = t
		return
	push_error("mirrors: no board found")


## The shortest walk (as keys) that turns the mirrors so the gaze lands on the crystal, [] if there is none; the squares the walk
## crosses turn the mirrors on them.
static func solve(run) -> Array:
	var mem: Dictionary = run.mem
	var cells: Array = mem.mirrors.keys()
	var bits0 := 0
	for i in cells.size():
		if mem.mirrors[cells[i]]:
			bits0 |= 1 << i
	var id := "%d|%d|%d|%d" % [mem.id, hash(str(cells)), MiniGrid.idx(run.soul), bits0]
	if _memo.has(id):
		return _memo[id]
	var walls := fixed(mem)
	var start := [run.soul, bits0, []]
	var seen := {"%s|%d" % [run.soul, bits0]: true}
	var queue := [start]
	var found := []
	var looked := 0
	while not queue.is_empty() and looked < 4000:
		var s: Array = queue.pop_front()
		looked += 1
		for d in MiniGrid.DIRS:
			var n: Vector2i = s[0] + d
			if not MiniGrid.open(n, walls):
				continue
			var bits: int = s[1]
			var i: int = cells.find(n)
			if i >= 0:
				bits ^= 1 << i
			var keys: Array = s[2] + [MiniGrid.NAMES[d]]
			var set := {}
			for j in cells.size():
				set[cells[j]] = (bits >> j) & 1 == 1
			if trace(set, mem.eye, mem.crystal).lit:
				_memo[id] = keys
				return keys
			var k := "%s|%d" % [n, bits]
			if not seen.has(k):
				seen[k] = true
				queue.append([n, bits, keys])
	_memo[id] = found
	return found


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.phase == "gap":
		if t - float(mem.ended_at) >= NEXT_MS:
			_lay(run, t)
		return
	if t - float(mem.from) >= round_ms(run):
		mem.phase = "gap"
		mem.ended_at = t
		mem.result = "late"
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return true
	var to: Vector2i = run.soul + d
	if not MiniGrid.open(to, fixed(mem)):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	if mem.mirrors.has(to):
		mem.mirrors[to] = not mem.mirrors[to]
		mem.turned_at = t
		mem.turned = to
		run.tell({"type": "sound", "name": "tick"})
		if trace(mem.mirrors, mem.eye, mem.crystal).lit:
			mem.phase = "gap"
			mem.ended_at = t
			mem.result = "lit"
			run.win(null, 2, "good")
	return true
