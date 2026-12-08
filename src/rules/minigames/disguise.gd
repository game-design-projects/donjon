## Disguise (the pickpocket's trump, docs/MONSTER_GAMES.md): you stand in a crowd (a row of figures) as one of them, and a guard's
## eye sweeps across it from the far side. The crowd wears hats of a few shapes; when the eye reaches you, your hat must be
## the shape of those either side of you. Up and down change your hat; left and right move you along the crowd. Matching when it
## reaches you: something done right; not: caught (a hit). Where the two beside you wear different hats (the edge between two
## clumps of the crowd) no hat blends in: step into a clump. The crowd changes its hats before every sweep. The third time
## caught ends it. A higher level has quicker sweeps, more shapes of hat, and a crowd in two and then three clumps.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ROW := 4
const HATS := [3, 3, 4, 4, 4] # shapes of hat, by level
const CLUMPS := [1, 1, 2, 2, 3]
const SWEEP_MS := [3600.0, 3300.0, 3000.0, 2700.0, 2500.0] # the eye across the whole crowd, by level, divided by tempo()
const SWEEP_LEAST_MS := 1700.0
const AFTER_MS := 550.0 # the eye lingers after it has looked
const GAP_MS := 350.0
const CAUGHT_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "x": 3, "hat": 0, "crowd": [], "sweep": {}, "next": run.t0 + 200.0, "caught": 0,
		"result_at": -1e9, "result": "", "turned_at": -1e9}
	run.mem.hat = run.mem.rng.int_range(0, HATS[run.level - 1] - 1)


static func sweep_ms(run) -> float:
	return maxf(SWEEP_LEAST_MS, SWEEP_MS[run.level - 1] / run.tempo())


## The hat the crowd wants of someone at column `x`: that of those beside them when it is one hat, else -1.
static func need(crowd: Array, x: int) -> int:
	var seen := -1
	for c in [x - 1, x + 1]:
		if c < 0 or c > 6:
			continue
		if seen >= 0 and crowd[c] != seen:
			return -1
		seen = crowd[c]
	return seen


## Where the eye is at `t` (in columns, -1 to 7).
static func eye_at(sweep: Dictionary, t: float) -> float:
	var p: float = clampf((t - float(sweep.start)) / maxf(1.0, float(sweep.dur)), 0.0, 1.0)
	return -1.0 + 8.0 * p if int(sweep.dir) > 0 else 7.0 - 8.0 * p


static func _crowd(run) -> void:
	var mem: Dictionary = run.mem
	var hats: int = HATS[run.level - 1]
	var order := []
	for h in hats:
		order.append(h)
	mem.rng.shuffle(order)
	var sizes: Array
	match CLUMPS[run.level - 1]:
		1: sizes = [7]
		2: sizes = mem.rng.pick([[3, 4], [4, 3]])
		_: sizes = mem.rng.pick([[2, 3, 2], [3, 2, 2], [2, 2, 3]])
	var crowd := []
	for i in sizes.size():
		for k in sizes[i]:
			crowd.append(order[i])
	if need(crowd, mem.x) == mem.hat:
		for i in 7:
			crowd[i] = (crowd[i] + 1) % hats # nobody starts out dressed right
	mem.crowd = crowd


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var sweep: Dictionary = mem.sweep
	if sweep.is_empty():
		if t >= mem.next and t + sweep_ms(run) * 0.5 < run.end_t:
			_crowd(run)
			var far_left: bool = mem.x >= 3
			mem.sweep = {"dir": 1 if far_left else -1, "start": t, "dur": sweep_ms(run), "checked": false, "end": INF}
		return
	var eye := eye_at(sweep, t)
	if not sweep.checked and ((int(sweep.dir) > 0 and eye >= mem.x) or (int(sweep.dir) < 0 and eye <= mem.x)):
		sweep.checked = true
		sweep.end = t + AFTER_MS
		mem.result_at = t
		if need(mem.crowd, mem.x) == mem.hat:
			mem.result = "blend"
			run.win(events, 2, "good")
		else:
			mem.result = "caught"
			mem.caught += 1
			run.hurt(t, events)
			if mem.caught >= CAUGHT_MOST:
				run.finish(t)
	if sweep.checked and t >= sweep.end:
		mem.sweep = {}
		mem.next = t + GAP_MS


static func key(run, d: Vector2i, _t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("x"):
		return true
	var hats: int = HATS[run.level - 1]
	if d.x != 0:
		mem.x = clampi(int(mem.x) + d.x, 0, 6)
		run.tell({"type": "sound", "name": "tick"})
	elif d.y != 0:
		mem.hat = posmod(int(mem.hat) + (1 if d.y < 0 else -1), hats)
		mem.turned_at = _t
		run.tell({"type": "sound", "name": "tick"})
	return true
