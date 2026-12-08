## Scales (the pebbles' game, docs/MONSTER_GAMES.md): a balance with a heap of pebbles of different sizes (the bigger, the heavier)
## on its left pan, and your pan on the right, empty. Put pebbles on yours until the beam hangs level: left puts a small one on,
## right a big one (as heavy as three small ones), up or down takes the last one off. The beam tilts toward the heavier pan, as far as
## it is heavier. Level: something done right, and a new heap is laid on. Over by as much as a big pebble the pan tips out (a
## hit) and a new heap comes; a heap not balanced in time slips off (a hit). The third time ends it. A higher level has
## heavier heaps, and less time.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const HEAP := [[3, 5], [4, 6], [5, 8], [7, 10], [9, 13]] # what the heap weighs, least and most, by level (a small pebble is 1, a middling 2, a big 3)
const SMALL := 1
const BIG := 3
const TIP_OVER := 3 # over by this much and the pan tips out
const WEIGH_MS := [4200.0, 4000.0, 3800.0, 3600.0, 3400.0] # a heap's time, by level, divided by tempo()
const WEIGH_LEAST_MS := 2400.0
const REST_MS := 600.0
const LOST_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.free = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "heap": [], "weight": 0, "pan": [], "phase": "rest", "rest_until": run.t0 + 250.0, "from": run.t0, "by": run.t0,
		"done_at": -1e9, "lost_at": -1e9, "lost": 0, "why": ""}


static func weigh_ms(run) -> float:
	return maxf(WEIGH_LEAST_MS, WEIGH_MS[run.level - 1] / run.tempo())


static func mine(mem: Dictionary) -> int:
	var sum := 0
	for w in mem.pan:
		sum += int(w)
	return sum


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var range_w: Array = HEAP[run.level - 1]
	var weight: int = mem.rng.int_range(range_w[0], range_w[1])
	var heap := []
	var left := weight
	while left > 0:
		var w: int = mem.rng.int_range(1, mini(3, left))
		heap.append(w)
		left -= w
	mem.heap = heap
	mem.weight = weight
	mem.pan = []
	mem.phase = "play"
	mem.from = t
	mem.by = t + weigh_ms(run)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
		if mem.lost >= LOST_MOST:
			run.finish(t)
	match mem.phase:
		"rest":
			if t >= mem.rest_until:
				if t + weigh_ms(run) * 0.5 > run.end_t:
					mem.phase = "done"
					return
				_lay(run, t)
		"play":
			if t >= mem.by:
				_lose(run, t, "late", events)


static func _lose(run, t: float, why: String, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.lost_at = t
	mem.why = why
	mem.lost += 1
	mem.phase = "rest"
	mem.rest_until = t + REST_MS
	if events != null:
		run.hurt(t, events)
		if mem.lost >= LOST_MOST:
			run.finish(t)
	else:
		mem.owed = true


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return true
	if d.x != 0:
		mem.pan.append(BIG if d.x > 0 else SMALL)
		run.tell({"type": "sound", "name": "tick"})
		var diff: int = mine(mem) - int(mem.weight)
		if diff == 0:
			mem.done_at = t
			mem.phase = "rest"
			mem.rest_until = t + REST_MS
			run.win(null, 3, "good")
		elif diff >= TIP_OVER:
			_lose(run, t, "tip")
	elif not mem.pan.is_empty():
		mem.pan.pop_back()
		run.tell({"type": "sound", "name": "tick"})
	return true
