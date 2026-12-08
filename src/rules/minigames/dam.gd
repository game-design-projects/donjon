## Dam (the ooze's game, docs/MONSTER_GAMES.md): the ooze sits in a pocket of the box's corner and spreads a square at a time, to
## every square beside it. Where you walk you leave a wall (and the square you stand on is one too): wall it in before it gets
## out. When it can spread no more it dries (something done right), and another ooze oozes in a new pocket. It out of its pocket:
## a hit, and another ooze; the third leak ends it. A higher level has a bigger pocket to wall and an ooze that spreads quicker.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8000.0
const POCKET_W := [2, 3, 3, 3, 3]
const POCKET_H := [2, 2, 3, 3, 4]
const FIRST_MS := [1500.0, 1400.0, 1300.0, 1200.0, 1100.0] # before the first spread, divided by tempo()
const PERIOD_MS := [700.0, 620.0, 540.0, 480.0, 420.0] # between spreads, divided by tempo()
const STEP_MS := 120.0 # what a layout is made fair for: a hand's step
const MARGIN_MS := 140.0
const DONE_MS := 700.0 # the dried ooze and the leak stay on the screen this long
const LEAKS := 3 # the third leak ends it


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "play", "ooze": {}, "born": {}, "path": [], "pocket": Rect2i(),
		"next_tick": 0.0, "laid_at": run.t0, "ended_at": -1e9, "leaks": 0, "result": ""}
	_lay(run, run.t0)


static func first_ms(run) -> float:
	return FIRST_MS[run.level - 1] / run.tempo()


static func period_ms(run) -> float:
	return PERIOD_MS[run.level - 1] / run.tempo()


## A corner pocket w by h, the ooze in it, and the way to wall it in: down one side and along the other (the square you start on
## first). It is laid so a sharp hand is in time everywhere the ooze could first reach.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var w: int = POCKET_W[run.level - 1]
	var h: int = POCKET_H[run.level - 1]
	for tries in 60:
		if tries >= 30:
			w = maxi(2, w - 1) if tries % 2 == 0 else w
			h = maxi(2, h - 1) if tries % 2 == 1 else h
		var corner: int = mem.rng.int_range(0, 3)
		var flip := func(c: Vector2i) -> Vector2i: return Vector2i(6 - c.x if corner & 1 else c.x, 6 - c.y if corner & 2 else c.y)
		var path := []
		for y in range(0, h + 1):
			path.append(Vector2i(w, y))
		for x in range(w - 1, -1, -1):
			path.append(Vector2i(x, h))
		if mem.rng.chance(0.5):
			path.reverse()
		var starts := []
		for y in h:
			for x in w:
				var s := Vector2i(x, y)
				var fair := true
				for i in path.size():
					var d: int = absi(path[i].x - s.x) + absi(path[i].y - s.y) # squares from the ooze to this one
					var arrives: float = first_ms(run) + (d - 1) * period_ms(run)
					if arrives - (i * STEP_MS + MARGIN_MS) < 0.0:
						fair = false
						break
				if fair:
					starts.append(s)
		if starts.is_empty():
			continue
		var s: Vector2i = starts[mem.rng.int_range(0, starts.size() - 1)]
		mem.path = path.map(flip)
		var a: Vector2i = flip.call(Vector2i(0, 0))
		var b: Vector2i = flip.call(Vector2i(w - 1, h - 1))
		mem.pocket = Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), Vector2i(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1))
		mem.ooze = {flip.call(s): true}
		mem.born = {flip.call(s): t}
		run.blocked = {MiniGrid.idx(mem.path[0]): true}
		run.soul = mem.path[0]
		mem.next_tick = t + first_ms(run)
		mem.laid_at = t
		mem.phase = "play"
		return
	push_error("dam: no fair layout found")


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.phase != "play":
		if t - float(mem.ended_at) >= DONE_MS:
			_lay(run, t)
		return
	while t >= float(mem.next_tick) and mem.phase == "play":
		_spread(run, float(mem.next_tick))
		mem.next_tick = float(mem.next_tick) + period_ms(run)
		if _leaked(run):
			mem.leaks += 1
			mem.result = "leak"
			mem.phase = "over"
			mem.ended_at = t
			run.hurt(t, events)
			if mem.leaks >= LEAKS:
				run.finish(t)
		elif sealed(run):
			_dry(run, t, null)


## Every square beside the ooze that is free becomes ooze.
static func _spread(run, at: float) -> void:
	var mem: Dictionary = run.mem
	var walls: Dictionary = MiniGrid.walls_of(run)
	var more := {}
	for c in mem.ooze:
		for d in MiniGrid.DIRS:
			var n: Vector2i = c + d
			if MiniGrid.open(n, walls) and not mem.ooze.has(n):
				more[n] = true
	for c in more:
		mem.ooze[c] = true
		mem.born[c] = at


static func _leaked(run) -> bool:
	var pocket: Rect2i = run.mem.pocket
	return run.mem.ooze.keys().any(func(c): return not pocket.has_point(c))


## Whether the ooze has no free square left beside it.
static func sealed(run) -> bool:
	var mem: Dictionary = run.mem
	var walls: Dictionary = MiniGrid.walls_of(run)
	for c in mem.ooze:
		for d in MiniGrid.DIRS:
			var n: Vector2i = c + d
			if MiniGrid.open(n, walls) and not mem.ooze.has(n):
				return false
	return true


static func _dry(run, t: float, events) -> void:
	var mem: Dictionary = run.mem
	mem.result = "dry"
	mem.phase = "over"
	mem.ended_at = t
	run.win(events, 2, "good")


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(MiniGrid.idx(to)) or mem.ooze.has(to):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	run.blocked[MiniGrid.idx(to)] = true
	run.tell({"type": "sound", "name": "tick"})
	if sealed(run):
		_dry(run, t, null)
	return true
