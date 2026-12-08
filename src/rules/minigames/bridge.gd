## Bridge (the quakestone's trump, docs/MONSTER_GAMES.md): the floor has cracked in a band across the box, and the cracks will open
## into pits when the time is up. You start on the left bank with a few planks, enough for the crossing if you choose the way well.
## Walking onto a crack lays a plank over it (it is a bridge from then on); with no plank left, a crack drops you (a hit, and you
## start again with all your planks). Over to the right bank: something done right, and a new floor. Still on the way when the
## cracks open: a hit. The third miss ends it. A higher level has fewer spare planks and less time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8800.0
const BAND_X0 := 2 # the cracked band's first column and its last
const BAND_X1 := 4
const SPARE := [2, 1, 1, 0, 0] # planks beyond what the best way needs, by level
const OPEN_MS := [3800.0, 3600.0, 3400.0, 3200.0, 3000.0] # before the cracks open, by level, divided by tempo()
const OPEN_LEAST_MS := 2200.0
const DONE_MS := 350.0
const FALL_MS := 450.0
const MISSES := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
static var _memo := {}


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 200.0, "cracks": {}, "laid": {}, "planks": 0, "total": 0, "start": Vector2i(0, 3),
		"ends": 0.0, "done_at": -1e9, "fall_at": -1e9, "fall": Vector2i(-1, -1), "laid_at": -1e9, "misses": 0, "layout": 0, "lid": 0, "opened": false}


static func open_ms(run) -> float:
	return maxf(OPEN_LEAST_MS, OPEN_MS[run.level - 1] / run.tempo())


static func in_band(c: Vector2i) -> bool:
	return c.x >= BAND_X0 and c.x <= BAND_X1


## Planks the cheapest way over needs from `from` with the cracks already bridged (`laid`) free; -1 when there is no way.
static func cheapest(cracks: Dictionary, laid: Dictionary, from: Vector2i) -> int:
	var best := {from: 0}
	var open := [from]
	var out := -1
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if best[open[i]] < best[open[bi]]:
				bi = i
		var c: Vector2i = open.pop_at(bi)
		if c.x > BAND_X1:
			return int(best[c])
		for d in DIRS:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y):
				continue
			var cost: int = int(best[c]) + (1 if cracks.has(Dodge.index(n.x, n.y)) and not laid.has(Dodge.index(n.x, n.y)) else 0)
			if not best.has(n) or cost < int(best[n]):
				best[n] = cost
				open.append(n)
	return out


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	for tries in 40:
		var cracks := {}
		for y in Dodge.ROWS:
			for x in range(BAND_X0, BAND_X1 + 1):
				if rng.chance(0.55):
					cracks[Dodge.index(x, y)] = true
		var start := Vector2i(0, rng.int_range(1, 5))
		var need: int = cheapest(cracks, {}, start)
		if need >= 2 and need <= 3:
			mem.cracks = cracks
			mem.start = start
			mem.total = need + SPARE[run.level - 1]
			break
	mem.laid = {}
	mem.planks = mem.total
	mem.layout = int(mem.layout) + 1
	mem.lid = hash([mem.cracks.keys(), mem.start])
	mem.opened = false
	mem.ends = t + open_ms(run)
	mem.phase = "cross"
	run.soul = mem.start


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		mem.misses = int(mem.misses) + 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t)
	match mem.phase:
		"rest":
			if t < mem.next:
				return
			if t + open_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"cross":
			if t >= mem.ends:
				mem.opened = true
				mem.fall_at = t
				mem.fall = Vector2i(-1, -1)
				mem.misses = int(mem.misses) + 1
				run.hurt(t, events)
				mem.phase = "rest"
				mem.next = t + DONE_MS
				if mem.misses >= MISSES:
					run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "cross" or (d.x == 0 and d.y == 0):
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	var k: int = Dodge.index(to.x, to.y)
	if mem.cracks.has(k) and not mem.laid.has(k):
		if int(mem.planks) <= 0:
			mem.fall = to
			mem.fall_at = t
			mem.owed = true # the hit lands with the next update
			mem.laid = {}
			mem.planks = mem.total
			run.soul = mem.start
			return true
		mem.planks = int(mem.planks) - 1
		mem.laid[k] = true
		mem.laid_at = t
		run.tell({"type": "sound", "name": "hit"})
	run.soul = to
	if to.x > BAND_X1:
		mem.done_at = t
		mem.phase = "rest"
		mem.next = t + DONE_MS
		run.win(null, 2, "good")
	return true


## The first step of the cheapest way over from `from`, as a key name ("" when none).
static func step(mem: Dictionary, from: Vector2i) -> String:
	var id := "%d|%d|%d|%d" % [mem.lid, from.x, from.y, mem.laid.size()]
	if _memo.has(id):
		return _memo[id]
	if _memo.size() > 20000:
		_memo.clear()
	var best := {from: 0}
	var prev := {}
	var open := [from]
	var goal := Vector2i(-1, -1)
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if best[open[i]] < best[open[bi]]:
				bi = i
		var c: Vector2i = open.pop_at(bi)
		if c.x > BAND_X1:
			goal = c
			break
		for d in DIRS:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y):
				continue
			var cost: int = int(best[c]) + (1 if mem.cracks.has(Dodge.index(n.x, n.y)) and not mem.laid.has(Dodge.index(n.x, n.y)) else 0)
			if not best.has(n) or cost < int(best[n]):
				best[n] = cost
				prev[n] = c
				open.append(n)
	var out := ""
	if goal.x >= 0:
		var c: Vector2i = goal
		while prev.has(c) and prev[c] != from:
			c = prev[c]
		if prev.has(c):
			out = {Vector2i(0, -1): "up", Vector2i(1, 0): "right", Vector2i(0, 1): "down", Vector2i(-1, 0): "left"}.get(c - from, "")
	_memo[id] = out
	return out
