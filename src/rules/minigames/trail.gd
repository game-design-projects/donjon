## Slime trail (the slime's trump, docs/MONSTER_GAMES.md): you are slime now, and every square you walk on is wet with you. A wet
## square dries after a while, and stepping back onto one still wet slips you (a hit). Have every square of the patch wet at once: the patch shines (something done right) and dries
## for the next go. A patch never covered by the time it is over costs a hit. So walk it in an order that never leaves you
## going back over dry ground: up one line and down the next. A higher level has a bigger patch, drying quicker, and from level
## 4 a stone or two in it to walk round.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const SIDE := [4, 4, 5, 5, 5] # the patch's side, by level
const DRY_MS := [7500.0, 6500.0, 8000.0, 7000.0, 6500.0] # how long a square stays wet, by level, divided by tempo()
const DRY_LEAST_MS := 4200.0
const STONES := [0, 0, 0, 1, 2] # by level
const SHINE_MS := 500.0 # the patch shines this long when it is all wet, then dries


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	var side: int = SIDE[run.level - 1]
	var lo: int = (Dodge.COLS - side) / 2
	var patch := {}
	for r in side:
		for c in side:
			patch[Dodge.index(lo + c, lo + r)] = true
	run.soul = Vector2i(lo, lo + side - 1)
	var stones := {}
	for tries in 40:
		if stones.size() >= STONES[run.level - 1]:
			break
		var k: int = patch.keys()[rng.int_range(0, patch.size() - 1)]
		if k == Dodge.index(run.soul.x, run.soul.y) or stones.has(k):
			continue
		stones[k] = true
		if cover_path(patch, stones, run.soul).is_empty():
			stones.erase(k) # a patch that can't be walked whole in one go is no patch
	for k in stones:
		patch.erase(k)
		run.blocked[k] = true
	run.mem = {"patch": patch, "wet": {}, "shone_at": -1e9, "rounds": 0, "from": run.soul}
	_wet(run, run.t0)
	print_verbose("trail: level %d, a %dx%d patch, %d stones, dries in %.0f ms" % [run.level, side, side, stones.size(), dry_ms(run)])


static func dry_ms(run) -> float:
	return maxf(DRY_LEAST_MS, DRY_MS[run.level - 1] / run.tempo())


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	_wet(run, t)
	if t - float(mem.shone_at) < SHINE_MS:
		return
	if mem.shone_at > 0.0 and not mem.get("dried", true):
		mem.wet = {} # the shine is over: it all dries for the next go
		mem.dried = true
		mem.from = run.soul
		_wet(run, t)
	for k in mem.patch:
		if not mem.wet.has(k) or t - float(mem.wet[k]) > dry_ms(run):
			if t >= run.end_t - 32.0 and mem.rounds == 0 and not mem.get("charged", false):
				mem.charged = true
				run.hurt(t, events) # time up and never covered
			return
	mem.shone_at = t
	mem.dried = false
	mem.rounds += 1
	run.win(events, 1, "good")


## The square you stand on is wet from now (and only one of the patch's).
static func _wet(run, t: float) -> void:
	var k := Dodge.index(run.soul.x, run.soul.y)
	if run.mem.patch.has(k):
		run.mem.wet[k] = t


## You can't step off the patch.
static func key(run, d: Vector2i, t: float) -> bool:
	var to: Vector2i = run.soul + d
	var k := Dodge.index(to.x, to.y)
	if not run.mem.patch.has(k):
		run.tell({"type": "sound", "name": "bump"})
		return true
	if wetness(run, k, t) > 0.0 and t - float(run.mem.shone_at) >= SHINE_MS:
		run.mem.slid_at = t # back onto your own wet trail: you slip on it
		run.mem.owed = true
	run.move(d.x, d.y, t)
	_wet(run, t)
	return true


## How wet square `k` is at `t`: 1 just walked on, 0 dry.
static func wetness(run, k: int, t: float) -> float:
	if not run.mem.wet.has(k):
		return 0.0
	return clampf(1.0 - (t - float(run.mem.wet[k])) / dry_ms(run), 0.0, 1.0)


## A walk from `from` over every square of `patch` but `stones`, each once ([] when there is none): what the bot follows, and
## what makes sure a patch with stones can be done.
static func cover_path(patch: Dictionary, stones: Dictionary, from: Vector2i) -> Array:
	var free := {}
	for k in patch:
		if not stones.has(k):
			free[k] = true
	var path := [from]
	var seen := {Dodge.index(from.x, from.y): true}
	return path if _dfs(path, seen, free, 0) else []


static func _dfs(path: Array, seen: Dictionary, free: Dictionary, depth: int) -> bool:
	if seen.size() == free.size():
		return true
	if depth > 400:
		return false
	var c: Vector2i = path[-1]
	var options := []
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var n: Vector2i = c + d
		var k := Dodge.index(n.x, n.y)
		if Dodge.in_box(n.x, n.y) and free.has(k) and not seen.has(k):
			var exits := 0
			for e in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var m: Vector2i = n + e
				if Dodge.in_box(m.x, m.y) and free.has(Dodge.index(m.x, m.y)) and not seen.has(Dodge.index(m.x, m.y)):
					exits += 1
			options.append([exits, n])
	options.sort_custom(func(a, b): return a[0] < b[0]) # Warnsdorff: the square with the fewest ways on first
	for o in options:
		var n: Vector2i = o[1]
		path.append(n)
		seen[Dodge.index(n.x, n.y)] = true
		if _dfs(path, seen, free, depth + 1):
			return true
		path.pop_back()
		seen.erase(Dodge.index(n.x, n.y))
	return false
