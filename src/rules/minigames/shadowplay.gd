## Shadow play (the gazer's game, docs/MONSTER_GAMES.md): you are the lamp. A sleeper lies in the box with pillars about it; a pillar between
## the lamp and the sleeper throws its shadow over it. Light wakes it: the longer it is lit, the nearer it is to waking (its ring
## fills), and shade lets it settle. Keep it in shadow a moment and it is lulled (something done right); wake it and the gazer's eye
## opens on you (a hit; the third time ends it). Another board follows. More pillars, and quicker waking, at a higher level.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const PILLARS := [1, 1, 2, 2, 3]
const MOST_GOOD := [12, 9, 8, 7, 6] # the most lamp squares a board may have that shade it, by level
const WAKE_MS := [3400.0, 3200.0, 3000.0, 2800.0, 2600.0] # lit this long it wakes, by level, divided by tempo()
const SETTLE := 2.0 # shade settles it this much faster than light wakes it
const HOLD_MS := 500.0 # in shade this long it is lulled
const NEXT_MS := 600.0
const STEP_MS := 130.0
const WAKES := 3 # the third time it wakes ends it
const START_WAKE := 0.15
const SOLID := 0.9 # a pillar's width, in squares, to the light


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "sleeper": Vector2i.ZERO, "pillars": [], "good": {}, "wake": START_WAKE, "calm": 0.0,
		"last": run.t0, "phase": "play", "ended_at": -1e9, "result": ""}
	_lay(run, run.t0)


static func wake_ms(run) -> float:
	return WAKE_MS[run.level - 1] / run.tempo()


## Whether the sleeper at `s` is in the shadow of a pillar of `pillars` from a lamp at `lamp`: the light's way from one square's
## middle to the other's crosses a pillar.
static func shaded(lamp: Vector2i, s: Vector2i, pillars: Array) -> bool:
	for p in pillars:
		if _crosses(Vector2(lamp) + Vector2(0.5, 0.5), Vector2(s) + Vector2(0.5, 0.5), Rect2(Vector2(p) + Vector2(0.5, 0.5) - Vector2(SOLID, SOLID) / 2.0, Vector2(SOLID, SOLID))):
			return true
	return false


## Whether the segment a-b crosses the rectangle.
static func _crosses(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var d: Vector2 = b - a
	for axis in 2:
		var lo: float = r.position[axis]
		var hi: float = r.end[axis]
		if absf(d[axis]) < 1.0e-9:
			if a[axis] < lo or a[axis] > hi:
				return false
		else:
			var u: float = (lo - a[axis]) / d[axis]
			var v: float = (hi - a[axis]) / d[axis]
			t0 = maxf(t0, minf(u, v))
			t1 = minf(t1, maxf(u, v))
			if t0 > t1:
				return false
	return true


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	for tries in 300:
		var s := Vector2i(mem.rng.int_range(1, 5), mem.rng.int_range(1, 5))
		var pillars := []
		while pillars.size() < PILLARS[run.level - 1]:
			var p := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if p != s and not pillars.has(p):
				pillars.append(p)
		var good := {}
		for k in Dodge.COLS * Dodge.ROWS:
			var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
			if c != s and not pillars.has(c) and shaded(c, s, pillars):
				good[c] = true
		if good.size() < 2 or good.size() > MOST_GOOD[run.level - 1]:
			continue
		var from := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if from == s or pillars.has(from) or good.has(from):
			continue
		var walls := {s: true}
		for p in pillars:
			walls[p] = true
		var d: int = MiniGrid.steps(from, good, walls)
		if d < 1 or d * STEP_MS > 0.5 * WAKE_MS[run.level - 1] * (1.0 - START_WAKE):
			continue
		mem.sleeper = s
		mem.pillars = pillars
		mem.good = good
		mem.wake = START_WAKE
		mem.calm = 0.0
		mem.last = t
		mem.phase = "play"
		run.blocked = {}
		for p in pillars:
			run.blocked[MiniGrid.idx(p)] = true
		run.soul = from
		return
	push_error("shadowplay: no board found")


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var dt: float = t - float(mem.last)
	mem.last = t
	if mem.phase == "gap":
		if t - float(mem.ended_at) >= NEXT_MS:
			_lay(run, t)
		return
	if mem.good.has(run.soul):
		mem.wake = maxf(0.0, float(mem.wake) - dt * SETTLE / wake_ms(run))
		mem.calm += dt
		if mem.calm >= HOLD_MS:
			mem.phase = "gap"
			mem.ended_at = t
			mem.result = "lulled"
			run.win(events, 2, "good")
	else:
		mem.calm = 0.0
		mem.wake = float(mem.wake) + dt / wake_ms(run)
		if mem.wake >= 1.0:
			mem.phase = "gap"
			mem.ended_at = t
			mem.result = "woke"
			run.hurt(t, events)
			mem.wakes = int(mem.get("wakes", 0)) + 1
			if mem.wakes >= WAKES:
				run.finish(t, NEXT_MS)


static func key(run, d: Vector2i, _t: float) -> bool:
	var mem: Dictionary = run.mem
	var to: Vector2i = run.soul + d
	if mem.get("phase", "") != "play" or not Dodge.in_box(to.x, to.y) or run.blocked.has(MiniGrid.idx(to)) or to == mem.sleeper:
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	return true
