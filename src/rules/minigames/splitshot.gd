## Split shot (the splitter's game, docs/MONSTER_GAMES.md): a big blob hangs over the box and lands on the square you stand on
## when its time is up, then splits four ways: one piece flies up, one right, one down and one left, each its own number of squares
## (the lines at your feet show where each will land). Four targets lie on the floor: put the blob where all four pieces hit one.
## Four hit: something done right, and another blob comes. Fewer: a hit (the pieces scatter). The third miss ends it. A higher
## level has pieces of different reach, decoy targets, a blob that falls sooner and a target further from where you start.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8200.0
const AIM_MS := [1800.0, 1750.0, 1700.0, 1650.0, 1600.0] # the blob falls this long after it appears, by level, divided by tempo()
const AIM_LEAST_MS := 1300.0
const FLY_MS := 400.0 # the pieces in the air
const REST_MS := 250.0
const FAR := [2, 2, 3, 3, 4] # how far (the most squares, either way) the right square is from where you start, by level
const DECOYS := [0, 0, 0, 1, 2]
const MISSES := 3 # the third miss ends it
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)] # up, right, down, left: the arms' order
const START := Vector2i(3, 3)


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 250.0, "arms": [1, 1, 1, 1], "targets": [], "goals": [],
		"round_at": run.t0, "drop_at": run.t0, "result": "", "result_at": -1e9, "landed": [], "misses": 0}


static func aim_ms(run) -> float:
	return maxf(AIM_LEAST_MS, AIM_MS[run.level - 1] / run.tempo())


## Where the four pieces land when the blob lands on `at` with arms `arms`: a cell index each, -1 when it flies out of the box.
static func lands(arms: Array, at: Vector2i) -> Array:
	var out := []
	for i in 4:
		var c: Vector2i = at + DIRS[i] * int(arms[i])
		out.append(Dodge.index(c.x, c.y) if Dodge.in_box(c.x, c.y) else -1)
	return out


static func hits_at(arms: Array, targets: Array, at: Vector2i) -> int:
	var n := 0
	for k in lands(arms, at):
		n += 1 if int(k) >= 0 and targets.has(int(k)) else 0
	return n


## A new blob: arms of a reach, a right square the right distance from where you start, and the targets (its four landings and decoys).
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var lvl: int = run.level
	var rng: Rng = mem.rng
	for tries in 60:
		var arms := [1, 1, 1, 1]
		if lvl <= 2:
			var r: int = 2 if lvl == 1 else rng.int_range(1, 3)
			arms = [r, r, r, r]
		elif lvl == 3:
			var v: int = rng.int_range(1, 3)
			var h: int = rng.int_range(1, 3)
			arms = [v, h, v, h]
		else:
			arms = [rng.int_range(1, 3), rng.int_range(1, 3), rng.int_range(1, 3), rng.int_range(1, 3)]
		if int(arms[1]) + int(arms[3]) > 5 or int(arms[0]) + int(arms[2]) > 5:
			continue
		var lo := Vector2i(int(arms[3]), int(arms[0]))
		var hi := Vector2i(Dodge.COLS - 1 - int(arms[1]), Dodge.ROWS - 1 - int(arms[2]))
		var s := Vector2i(rng.int_range(lo.x, hi.x), rng.int_range(lo.y, hi.y))
		if s == START or absi(s.x - START.x) > FAR[lvl - 1] or absi(s.y - START.y) > FAR[lvl - 1]:
			continue
		var targets: Array = lands(arms, s)
		var decoys: int = DECOYS[lvl - 1]
		for k in 30:
			if decoys <= 0:
				break
			var d: int = rng.int_range(0, Dodge.COLS * Dodge.ROWS - 1)
			if not targets.has(d):
				targets.append(d)
				decoys -= 1
		var goals := []
		for k in Dodge.COLS * Dodge.ROWS:
			var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
			if hits_at(arms, targets, c) == 4:
				goals.append(c)
		if goals.has(START):
			continue
		mem.arms = arms
		mem.targets = targets
		mem.goals = goals
		break
	run.soul = START
	mem.round_at = t
	mem.drop_at = t + aim_ms(run)
	mem.phase = "aim"


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	match mem.phase:
		"rest":
			if t >= mem.next:
				if t + aim_ms(run) + FLY_MS > run.end_t:
					mem.phase = "done"
					return
				_lay(run, t)
		"aim":
			if t >= mem.drop_at:
				mem.at = run.soul
				mem.landed = lands(mem.arms, mem.at)
				mem.hits = hits_at(mem.arms, mem.targets, mem.at)
				mem.phase = "fly"
		"fly":
			if t >= float(mem.drop_at) + FLY_MS:
				mem.result_at = t
				if mem.hits == 4:
					mem.result = "good"
					run.win(events, 2, "good")
				else:
					mem.result = "miss"
					mem.misses = int(mem.misses) + 1
					run.hurt(t, events)
					if mem.misses >= MISSES:
						run.finish(t)
				mem.phase = "rest"
				mem.next = t + REST_MS
