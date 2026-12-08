## Crossing (the lookout's game, docs/MONSTER_GAMES.md): the yard has bolts flying along its rows, some one way and some the other,
## each row at its own pace; you start at the foot and the far bank is at the top. Cross it: a bolt that meets you throws you back
## to the start (a hit); the far bank is something done right, and you are back at the start for another go. The rows with no bolts
## are somewhere to wait. The third time hit ends it. A higher level has more rows with bolts, more bolts in a row, and quicker ones.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const LANES := [[2, 3, 4], [1, 3, 5], [1, 2, 4, 5], [1, 2, 3, 5], [1, 2, 3, 4, 5]] # the rows with bolts, by level
const BOLTS := [2, 2, 2, 3, 3] # in each row
const SPEED := [1.4, 1.6, 1.8, 2.0, 2.2] # squares a second, by level, times tempo() and a row's own pace
const WRAP := 9.0 # a bolt goes out of the box and comes back after this many squares of its way
const REACH := 0.6 # how near a bolt's middle is to yours to meet you
const START := Vector2i(3, 6)
const HIT_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.soul = START
	var r := Rng.new(rng.int_range(1, 1 << 30))
	var lanes := []
	var dir: int = 1 if r.chance(0.5) else -1
	for row in LANES[run.level - 1]:
		var n: int = BOLTS[run.level - 1]
		var base: float = r.real() * WRAP
		var offs := []
		for i in n:
			offs.append(base + WRAP * i / n + (r.real() - 0.5) * 0.6)
		lanes.append({"row": row, "dir": dir, "pace": 0.85 + 0.3 * r.real(), "offs": offs})
		dir = -dir
	run.mem = {"lanes": lanes, "t0": run.t0, "hit": 0, "hit_at": -1e9, "hit_from": START, "over_at": -1e9, "over_from": START}


## Where bolt `i` of lane `lane` is at `t`, in squares (-1 to 8: out of the box at either end).
static func bolt_x(run, lane: Dictionary, i: int, t: float) -> float:
	var speed: float = SPEED[run.level - 1] * run.tempo() * float(lane.pace)
	var x: float = float(lane.offs[i]) + int(lane.dir) * speed * (t - float(run.mem.t0)) / 1000.0
	return fposmod(x + 1.0, WRAP) - 1.0


## Whether a bolt of lane `row` is on the square column `col` at `t`.
static func met(run, row: int, col: float, t: float) -> bool:
	for lane in run.mem.lanes:
		if lane.row != row:
			continue
		for i in lane.offs.size():
			if absf(bolt_x(run, lane, i, t) - col) < REACH:
				return true
	return false


static func has_lane(run, row: int) -> bool:
	return LANES[run.level - 1].has(row)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if run.soul.y == 0:
		mem.over_at = t
		mem.over_from = run.soul
		run.soul = START
		run.win(events, 3, "good")
		return
	if has_lane(run, run.soul.y) and met(run, run.soul.y, float(run.soul.x), t):
		mem.hit_at = t
		mem.hit_from = run.soul
		run.soul = START
		mem.hit += 1
		run.hurt(t, events)
		if mem.hit >= HIT_MOST:
			run.finish(t)
