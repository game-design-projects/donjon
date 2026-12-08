## Ice rink (a mini-game, docs/MONSTER_GAMES.md): the box is ice. Every step slides you on until a rock or the edge stops you, and a
## star lies somewhere on the ice: slide over it and you take it (something done right), and the next star glints. It melts if
## left too long: a hit, and a new one. From level 3 there is thin ice: stop on it and it cracks under you (a hit, and you climb
## out where the slide began); sliding over it is safe. The third hit ends it. A higher level has more rocks and thin ice, a star
## that takes more slides to reach and one that melts sooner.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ROCKS := [6, 7, 8, 8, 9] # by level
const THIN := [0, 0, 2, 3, 4]
const SLIDES := [[1, 2], [2, 2], [2, 3], [2, 4], [3, 4]] # the fewest and the most slides to the star, by level
const MELT_MS := [3600.0, 3500.0, 3400.0, 3200.0, 3000.0] # before the star melts, by level, divided by tempo()
const MELT_LEAST_MS := 2000.0
const SLIDE_MS := 45.0 # a square of sliding
const GRAB_MS := 450.0 # the star shines this long, then the next glints
const MISSES := 3 # melted stars and cracks that end it
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.soul = Vector2i(rng.int_range(0, 6), rng.int_range(0, 6))
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "star": -1, "thin": {}, "best": [], "lay_at": run.t0, "got_at": -1e9, "got": false,
		"slide": {"from": run.soul, "to": run.soul, "at": -1e9, "end": -1e9}, "cracked_at": -1e9, "cracked": -1, "melted_at": -1e9, "misses": 0,
		"star_was": -1}
	_lay(run, run.t0)


static func melt_ms(run) -> float:
	return maxf(MELT_LEAST_MS, MELT_MS[run.level - 1] / run.tempo())


## Where a slide from `from` along `d` ends over the ice with these `rocks`: {end, got (the star was on the way, and stops you), steps}.
static func slide(rocks: Dictionary, star: int, from: Vector2i, d: Vector2i) -> Dictionary:
	var at := from
	var steps := 0
	while true:
		var n: Vector2i = at + d
		if not Dodge.in_box(n.x, n.y) or rocks.has(Dodge.index(n.x, n.y)):
			break
		at = n
		steps += 1
		if Dodge.index(at.x, at.y) == star:
			return {"end": at, "got": true, "steps": steps}
	return {"end": at, "got": false, "steps": steps}


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var lo: int = SLIDES[run.level - 1][0]
	var hi: int = SLIDES[run.level - 1][1]
	var here := Dodge.index(run.soul.x, run.soul.y)
	for tries in 80:
		var rocks := {}
		while rocks.size() < ROCKS[run.level - 1]:
			var k: int = mem.rng.int_range(0, 48)
			if k != here:
				rocks[k] = true
		var thin := {}
		while thin.size() < THIN[run.level - 1]:
			var k: int = mem.rng.int_range(0, 48)
			if k != here and not rocks.has(k):
				thin[k] = true
		var cost := _costs(rocks, thin, run.soul)
		var stars := []
		for k in 49:
			if cost.has(k) and cost[k] >= lo and cost[k] <= hi and k != here and not thin.has(k):
				stars.append(k)
		if stars.is_empty():
			continue
		_place(run, t, rocks, thin, stars[mem.rng.int_range(0, stars.size() - 1)])
		return
	_place(run, t, {}, {}, Dodge.index(6 if run.soul.x < 3 else 0, run.soul.y)) # a bare rink: one slide along the row


static func _place(run, t: float, rocks: Dictionary, thin: Dictionary, star: int) -> void:
	var mem: Dictionary = run.mem
	run.blocked = rocks
	mem.thin = thin
	mem.star = star
	mem.best = _best(rocks, thin, star)
	mem.lay_at = t
	mem.got = false
	print_verbose("icerink: level %d, %d rocks, %d thin, star at %d, %d slides away" % [run.level, rocks.size(), thin.size(), star, _count(mem.best, run.soul)])


## For every square the slides it takes to pass over each other square first (the star is the first one passed): a breadth-first
## search over where slides stop, never on thin ice.
static func _costs(rocks: Dictionary, thin: Dictionary, from: Vector2i) -> Dictionary:
	var depth := {Dodge.index(from.x, from.y): 0}
	var cost := {}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var d0: int = depth[Dodge.index(c.x, c.y)]
		for d in DIRS:
			var at: Vector2i = c
			while true:
				var n: Vector2i = at + d
				if not Dodge.in_box(n.x, n.y) or rocks.has(Dodge.index(n.x, n.y)):
					break
				at = n
				var k := Dodge.index(at.x, at.y)
				if not cost.has(k):
					cost[k] = d0 + 1
			var e := Dodge.index(at.x, at.y)
			if at != c and not thin.has(e) and not depth.has(e):
				depth[e] = d0 + 1
				queue.append(at)
	return cost


## The key that goes fewest slides to the star from every square ("" where there is none).
static func _best(rocks: Dictionary, thin: Dictionary, star: int) -> Array:
	var dist := []
	var key := []
	dist.resize(49)
	dist.fill(999)
	key.resize(49)
	key.fill("")
	var changed := true
	while changed:
		changed = false
		for k in 49:
			if rocks.has(k) or thin.has(k) or k == star:
				continue
			var c := Vector2i(k % 7, k / 7)
			for d in DIRS:
				var s := slide(rocks, star, c, d)
				if s.steps == 0:
					continue
				var e := Dodge.index(s.end.x, s.end.y)
				var v := 999
				if s.got:
					v = 1
				elif not thin.has(e):
					v = 1 + int(dist[e])
				if v < dist[k]:
					dist[k] = v
					key[k] = NAMES[d]
					changed = true
	return key


static func _count(best: Array, from: Vector2i) -> int:
	return 0 if best.is_empty() else (1 if best[Dodge.index(from.x, from.y)] != "" else -1)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.misses >= MISSES:
		return
	if mem.got:
		if t - float(mem.got_at) >= GRAB_MS:
			_lay(run, t)
		return
	if t - float(mem.lay_at) >= melt_ms(run):
		mem.melted_at = t
		mem.star_was = mem.star
		_miss(run, t, events)
		if mem.misses < MISSES:
			_lay(run, t)


static func _miss(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.misses += 1
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true
	if mem.misses >= MISSES:
		run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("star") or mem.got or mem.misses >= MISSES or t < float(mem.slide.end):
		return true
	var s := slide(run.blocked, mem.star, run.soul, d)
	if s.steps == 0:
		run.tell({"type": "sound", "name": "bump"})
		return true
	var from: Vector2i = run.soul
	var e := Dodge.index(s.end.x, s.end.y)
	mem.slide = {"from": from, "to": s.end, "at": t, "end": t + s.steps * SLIDE_MS}
	if s.got:
		run.soul = s.end
		mem.got = true
		mem.got_at = t + s.steps * SLIDE_MS
		run.win(null, 3, "good")
	elif mem.thin.has(e):
		mem.cracked = e
		mem.cracked_at = t + s.steps * SLIDE_MS
		mem.slide.back = true # it goes through the ice and climbs out where it began
		mem.slide.end = t + s.steps * SLIDE_MS + 350.0
		_miss(run, t)
		run.tell({"type": "sound", "name": "bump"})
	else:
		run.soul = s.end
		run.tell({"type": "sound", "name": "tick"})
	return true
