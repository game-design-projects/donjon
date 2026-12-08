## Hot potato (the sapper's game, docs/MONSTER_GAMES.md): a bomb lands on you in the middle of the box, its fuse burning. Someone
## stands at the end of one or more of the four arms round you: throw it (the arrow) to a side where nobody stands, and it lands
## there and goes off harmlessly (something done right, and the next bomb lands). Thrown at someone, or held till it goes off in
## your hands: a hit. The third miss ends it. A higher level has more people standing about, some of whom walk in or out while the
## fuse burns, and a shorter fuse.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8600.0
const FUSE_MS := [2300.0, 2100.0, 1900.0, 1700.0, 1500.0] # by level, divided by tempo()
const FUSE_LEAST_MS := 1000.0
const PEOPLE := [[1, 2], [1, 2], [2, 3], [2, 3], [3, 3]] # how many of the four sides have someone (the fewest, the most), by level
const WALKS := [0, 0, 1, 1, 2] # how many walk in or out while it burns, by level
const WALK_MS := 380.0 # a walk takes this long; whoever is walking in or out counts as there from its end
const FLY_MS := 300.0
const REST_MS := 380.0
const MISSES := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)] # up, right, down, left
const REACH := 2 # squares from you to where they stand


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 3
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 200.0, "people": [false, false, false, false], "walks": [],
		"fuse_by": 0.0, "landed_at": -1e9, "thrown": -1, "thrown_at": -1e9, "good": false, "misses": 0, "boom_at": -1e9}


static func fuse_ms(run) -> float:
	return maxf(FUSE_LEAST_MS, FUSE_MS[run.level - 1] / run.tempo())


## Whether someone stands on `side` at `t`: the walks that have ended count.
static func there(run, side: int, t: float) -> bool:
	var mem: Dictionary = run.mem
	var now: bool = mem.people[side]
	for w in mem.walks:
		if int(w.side) == side and t >= float(w.at):
			now = bool(w.to)
	return now


static func free_sides(run, t: float) -> Array:
	var out := []
	for side in 4:
		if not there(run, side, t):
			out.append(side)
	return out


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
			if t + fuse_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"fuse":
			if t >= mem.fuse_by:
				mem.thrown = -1
				mem.boom_at = t
				mem.good = false
				mem.misses = int(mem.misses) + 1
				run.hurt(t, events)
				mem.phase = "after"
				mem.next = t + REST_MS
				if mem.misses >= MISSES:
					run.finish(t)
		"after":
			if t >= mem.next:
				mem.phase = "rest"


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	var lo: int = PEOPLE[run.level - 1][0]
	var hi: int = PEOPLE[run.level - 1][1]
	var n: int = rng.int_range(lo, hi)
	var sides := [0, 1, 2, 3]
	var people := [false, false, false, false]
	for i in n:
		var pick: int = rng.int_range(0, sides.size() - 1)
		people[sides[pick]] = true
		sides.remove_at(pick)
	mem.people = people
	mem.walks = []
	var shape := people.duplicate()
	for k in WALKS[run.level - 1]:
		var side: int = rng.int_range(0, 3)
		var to: bool = not shape[side]
		var trial := shape.duplicate()
		trial[side] = to
		if trial.count(false) < 1:
			continue
		shape = trial
		var at: float = t + fuse_ms(run) * (0.3 + 0.25 * k + 0.1 * rng.real())
		mem.walks.append({"side": side, "to": to, "at": at})
	mem.landed_at = t
	mem.fuse_by = t + fuse_ms(run)
	mem.thrown = -1
	mem.phase = "fuse"


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "fuse":
		return true
	var side: int = DIRS.find(d)
	if side < 0:
		return true
	mem.thrown = side
	mem.thrown_at = t
	mem.good = not there(run, side, t)
	mem.phase = "after"
	mem.next = t + FLY_MS + REST_MS
	if mem.good:
		run.win(null, 3, "good")
	else:
		mem.boom_at = t + FLY_MS
		mem.owed = true
	return true
