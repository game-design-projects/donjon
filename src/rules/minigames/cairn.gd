## Cairn (the rock's game, docs/MONSTER_GAMES.md): a cairn's first stone lies on the floor, and the next slides back and forth
## above it, a square at a time. Down drops it: what lies over the stone below stays, what hangs over the edge falls away, so the
## next stone is only as wide as what stayed. Half of it or more falling lands on your foot (a hit); a stone that misses
## altogether brings the cairn down (a hit) and it starts again.
## Built to its height: something done right, and another is started. A stone left sliding too long drops by itself. A higher
## level starts narrower, slides quicker and builds higher.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const BASE := [4, 4, 3, 3, 3] # the first stone's width, by level
const LAYERS := [3, 3, 4, 4, 4] # stones to set on it, by level
const STEP_MS := [300.0, 270.0, 240.0, 210.0, 185.0] # a square of the slide, by level, divided by tempo()
const STEP_LEAST_MS := 120.0
const DROPS_AFTER := 10 # squares of sliding before a stone drops by itself
const SHOW_MS := 420.0 # a finished or fallen cairn shows this long


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "layers": [], "x": 0, "w": 0, "way": 1, "next": run.t0, "slid": 0,
		"fell": [], "built_at": -1e9, "down_at": -1e9, "wait": 0.0}
	_start(run, run.t0)


static func step_ms(run) -> float:
	return maxf(STEP_LEAST_MS, STEP_MS[run.level - 1] / run.tempo())


## A new cairn: its first stone in the middle of the floor, and the next stone setting off from the left or the right.
static func _start(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var w: int = BASE[run.level - 1]
	mem.layers = [{"x": (Dodge.COLS - w) / 2, "w": w}]
	_next_stone(run, t)


static func _next_stone(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var top: Dictionary = mem.layers.back()
	mem.w = top.w
	mem.way = 1 if mem.rng.chance(0.5) else -1
	mem.x = 0 if mem.way > 0 else Dodge.COLS - mem.w
	mem.next = t + step_ms(run)
	mem.slid = 0


## The row the sliding stone is on.
static func row(run) -> int:
	return Dodge.ROWS - 1 - run.mem.layers.size()


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if t < float(mem.wait):
		return
	if mem.get("restart", false):
		mem.restart = false
		_start(run, t)
		return
	if t >= mem.next:
		mem.next = t + step_ms(run)
		var x: int = mem.x + mem.way
		if x < 0 or x + mem.w > Dodge.COLS:
			mem.way = -mem.way
			x = mem.x + mem.way
		mem.x = x
		mem.slid += 1
		if mem.slid >= DROPS_AFTER:
			_drop(run, t, events)


static func _drop(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	var top: Dictionary = mem.layers.back()
	var lo: int = maxi(mem.x, top.x)
	var hi: int = mini(mem.x + mem.w, top.x + top.w)
	for c in range(mem.x, mem.x + mem.w):
		if c < lo or c >= hi:
			mem.fell.append({"c": c, "r": row(run), "t": t})
	if hi <= lo:
		mem.down_at = t
		run.hurt(t, events)
		mem.wait = t + SHOW_MS
		mem.restart = true
		return
	if (mem.w - (hi - lo)) * 2 >= mem.w:
		mem.down_at = t # half of it or more falls, on your foot
		if events != null:
			run.hurt(t, events)
		else:
			mem.owed = true
	mem.layers.append({"x": lo, "w": hi - lo})
	if mem.layers.size() > LAYERS[run.level - 1]:
		mem.built_at = t
		run.win(events, 1, "good")
		mem.wait = t + SHOW_MS
		mem.restart = true
		return
	(events if events != null else []).append({"type": "sound", "name": "hit"})
	_next_stone(run, t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if d.y > 0 and mem.has("layers") and t >= float(mem.wait) and not mem.get("restart", false):
		_drop(run, t)
	return true
