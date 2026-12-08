## More or less (the splitter's trump, docs/MONSTER_GAMES.md): two heaps of blobs flash on the two sides of the box and go. You
## stand between them at the foot: step to the side of the bigger heap. Right: something done right. The smaller one, or too
## slow to choose: a hit. Then two more heaps. A higher level has heaps closer in size, a shorter flash and less time to choose.
## Nothing is counted aloud: a heap is a pile you see the height of.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const BIG := [9, 9, 10, 10, 10] # the bigger heap, by level (the most)
const GAP := [6, 5, 5, 3, 2] # how many more it has than the smaller
const SHOW_MS := [1000.0, 950.0, 900.0, 800.0, 750.0] # a flash, by level, divided by tempo()
const SHOW_LEAST_MS := 520.0
const CHOOSE_MS := [1700.0, 1600.0, 1500.0, 1400.0, 1300.0] # to step across after it, by level, divided by tempo()
const CHOOSE_LEAST_MS := 1000.0
const REVEAL_MS := 500.0 # the heaps show again, the bigger one marked
const ROW := 5 # where you stand
const MISSES := 3
const SLOTS := [[0, 0], [1, 0], [2, 0], [3, 0], [4, 0], [0.5, 1], [1.5, 1], [2.5, 1], [3.5, 1], [1, 2], [2, 2], [3, 2], [1.5, 3], [2.5, 3]] # a heap's places, from the foot up


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 3
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, ROW)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 200.0, "counts": [0, 0], "big": 0, "jit": [],
		"shown_at": -1e9, "show_end": 0.0, "choose_by": 0.0, "chosen": -1, "chosen_at": -1e9, "good": false, "misses": 0}


static func show_ms(run) -> float:
	return maxf(SHOW_LEAST_MS, SHOW_MS[run.level - 1] / run.tempo())


static func choose_ms(run) -> float:
	return maxf(CHOOSE_LEAST_MS, CHOOSE_MS[run.level - 1] / run.tempo())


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
			if t + show_ms(run) + choose_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			var big: int = mem.rng.int_range(BIG[run.level - 1] - 1, BIG[run.level - 1])
			var small: int = maxi(1, big - GAP[run.level - 1])
			mem.big = mem.rng.int_range(0, 1)
			mem.counts = [big, small] if mem.big == 0 else [small, big]
			mem.jit = []
			for i in 28:
				mem.jit.append(Vector2(mem.rng.real() - 0.5, mem.rng.real() - 0.5) * 0.16)
			run.soul = Vector2i(3, ROW)
			mem.shown_at = t
			mem.show_end = t + show_ms(run)
			mem.choose_by = mem.show_end + choose_ms(run)
			mem.chosen = -1
			mem.phase = "show"
		"show":
			if t >= mem.show_end:
				mem.phase = "choose"
				events.append({"type": "sound", "name": "tick"})
		"choose":
			if t >= mem.choose_by:
				_choose(run, t, -1, events)
		"reveal":
			if t >= float(mem.chosen_at) + REVEAL_MS:
				mem.phase = "rest"
				mem.next = t


static func _choose(run, t: float, side: int, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.chosen = side
	mem.chosen_at = t
	mem.good = side == mem.big
	mem.phase = "reveal"
	if mem.good:
		run.win(events, 2, "good")
	elif events != null:
		mem.misses = int(mem.misses) + 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t)
	else:
		mem.owed = true # a key's miss lands with the next update


## Left and right only; getting to the second square from the middle is a choice.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return true
	if d.x != 0:
		run.move(d.x, 0, t)
		if run.soul.x <= 1:
			_choose(run, t, 0)
		elif run.soul.x >= 5:
			_choose(run, t, 1)
	return true
