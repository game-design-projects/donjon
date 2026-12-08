## Defuse (the sapper's game, docs/MONSTER_GAMES.md): a bomb sits at the right end of a tangle of wires; the wires all start in a row
## down the left side, and cross one another on the way (two neighbours swap at a crossing). You stand at the left end of one wire
## with the cutters (up and down pick another, right cuts): cut the one that runs to the bomb. The right one: something done right,
## and a new bomb. Any other, or too long deciding: a hit (the bomb goes off). The third miss ends it. A higher level has more
## wires, more crossings and a shorter fuse.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8800.0
const WIRES := [3, 3, 4, 4, 5]
const CROSSINGS := [3, 4, 5, 6, 8]
const PICK_MS := [4000.0, 3800.0, 3600.0, 3400.0, 3200.0] # the fuse, by level, divided by tempo()
const PICK_LEAST_MS := 2200.0
const REVEAL_MS := 600.0
const MISSES := 3
const X_FIRST := 1.2 # where the first crossing is (squares across the box), and the last
const X_LAST := 5.0
const X_HALF := 0.22 # half the width of a crossing


static func begin(run, rng: Rng) -> void:
	run.free = false
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 150.0, "n": 3, "rungs": [], "bomb": 0, "pick": 1, "answer": 0,
		"fuse_by": 0.0, "laid_at": -1e9, "cut": -1, "cut_at": -1e9, "good": false, "misses": 0}


static func pick_ms(run) -> float:
	return maxf(PICK_LEAST_MS, PICK_MS[run.level - 1] / run.tempo())


## The first row of the wires: the box has room for the most of them in the middle.
static func base_row(n: int) -> int:
	return (7 - n) / 2


## Which lane the wire that starts in lane `start` ends in, after crossing `rungs` (each {"i": lane, "x": where}: lanes i and i+1 swap).
static func final_lane(rungs: Array, start: int) -> int:
	var lane := start
	for r in rungs:
		if lane == int(r.i):
			lane += 1
		elif lane == int(r.i) + 1:
			lane -= 1
	return lane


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
			if t + pick_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"pick":
			if t >= mem.fuse_by:
				mem.good = false
				mem.cut = -1
				mem.cut_at = t
				mem.misses = int(mem.misses) + 1
				run.hurt(t, events)
				mem.phase = "reveal"
				if mem.misses >= MISSES:
					run.finish(t)
		"reveal":
			if t >= float(mem.cut_at) + REVEAL_MS:
				mem.phase = "rest"
				mem.next = t


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	var n: int = WIRES[run.level - 1]
	var m: int = CROSSINGS[run.level - 1]
	var rungs := []
	var last := -1
	for k in m:
		var i: int = rng.int_range(0, n - 2)
		if i == last and n > 2:
			i = (i + 1 + rng.int_range(0, n - 3)) % (n - 1)
		last = i
		rungs.append({"i": i, "x": X_FIRST + (X_LAST - X_FIRST) * (float(k) + 0.5) / float(m)})
	var start := n / 2
	var answer: int = rng.int_range(0, n - 1)
	if answer == start:
		answer = (answer + 1 + rng.int_range(0, n - 2)) % n
	mem.n = n
	mem.rungs = rungs
	mem.answer = answer
	mem.bomb = final_lane(rungs, answer)
	mem.pick = start
	mem.laid_at = t
	mem.fuse_by = t + pick_ms(run)
	mem.phase = "pick"
	run.soul = Vector2i(0, base_row(n) + start)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "pick":
		return true
	if d.y != 0:
		mem.pick = clampi(int(mem.pick) + d.y, 0, int(mem.n) - 1)
		run.soul = Vector2i(0, base_row(mem.n) + mem.pick)
		run.tell({"type": "sound", "name": "tick"})
	elif d.x > 0:
		mem.cut = mem.pick
		mem.cut_at = t
		mem.good = int(mem.pick) == int(mem.answer)
		mem.phase = "reveal"
		if mem.good:
			run.win(null, 2, "good")
		else:
			mem.owed = true
	return true
