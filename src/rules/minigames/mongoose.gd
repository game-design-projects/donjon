## Mongoose (the cobra's trump, docs/MONSTER_GAMES.md): you are the mongoose, in the box under the cobra, which hangs from the top row. It
## follows you along above, rears, and strikes straight down its column at the first thing there: a rock (it hits its head: stunned
## a while) or you (a hit). Stand behind a rock when it strikes, then, while it reels, bite its head (walk onto it): something done
## right. Then the rocks are rolled elsewhere. Fewer rocks, a shorter rear and a shorter stun at a higher level.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const ROCKS := [3, 2, 2, 1, 1]
const TRACK_MS := [2000.0, 1900.0, 1800.0, 1700.0, 1600.0] # it follows you this long, by level, divided by tempo()
const LOCK_MS := [550.0, 500.0, 450.0, 420.0, 380.0] # then rears this long, still, before the strike
const STUN_MS := [1700.0, 1600.0, 1500.0, 1400.0, 1300.0] # a rock leaves it reeling this long
const REST_MS := 600.0
const HEAD_SPEED := 5.0 # squares a second
const STEP_MS := 130.0 # what a board is made fair for: a hand's step
const FIRST_ROW := 1 # the rows you may walk in: the top row is the cobra's
const MISSES := 3 # the third strike that finds you ends it


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "rocks": [], "head": 3.0, "col": 3, "phase": "track", "from": run.t0, "last": run.t0,
		"strike_row": 0, "struck_at": -1e9, "hit_at": -1e9, "bitten_at": -1e9, "result": "", "misses": 0}
	run.soul = Vector2i(3, 4)
	_rocks(run)


static func track_ms(run) -> float:
	return TRACK_MS[run.level - 1] / run.tempo()


static func lock_ms(run) -> float:
	return LOCK_MS[run.level - 1] / run.tempo()


static func stun_ms(run) -> float:
	return STUN_MS[run.level - 1] / run.tempo()


## Whether a rock is above `c` in its column: the strike would stop on it.
static func shielded(c: Vector2i, rocks: Array) -> bool:
	return rocks.any(func(r): return r.x == c.x and r.y < c.y)


## The first rock down the column `col` (its row), or -1.
static func rock_row(col: int, rocks: Array) -> int:
	var best := -1
	for r in rocks:
		if r.x == col and (best < 0 or r.y < best):
			best = r.y
	return best


## The squares to stand on: those with a rock above them (and no rock on them).
static func shield_cells(rocks: Array) -> Dictionary:
	var out := {}
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		if c.y >= FIRST_ROW and not rocks.has(c) and shielded(c, rocks):
			out[c] = true
	return out


## Rolls the rocks: not on you, none above you, and a shield square near enough, with the way to bite from there.
static func _rocks(run) -> void:
	var mem: Dictionary = run.mem
	for tries in 100:
		var rocks := []
		while rocks.size() < ROCKS[run.level - 1]:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(2, 5))
			if not rocks.has(c) and c != run.soul:
				rocks.append(c)
		if shielded(run.soul, rocks):
			continue
		var cells: Dictionary = shield_cells(rocks)
		var walls := {}
		for r in rocks:
			walls[r] = true
		var to: int = MiniGrid.steps(run.soul, cells, walls)
		if to < 0 or to * STEP_MS > 0.55 * TRACK_MS[run.level - 1]:
			continue
		# the way from the nearest shield square to the head
		var key := MiniGrid.first_key(run.soul, cells, walls)
		var at: Vector2i = run.soul
		var seen := {at: true}
		var queue := [at]
		var stand := at
		var found := to == 0
		while not found and not queue.is_empty():
			var c: Vector2i = queue.pop_front()
			for d in MiniGrid.DIRS:
				var n: Vector2i = c + d
				if seen.has(n) or not MiniGrid.open(n, walls) or n.y < FIRST_ROW:
					continue
				seen[n] = true
				if cells.has(n):
					stand = n
					found = true
					break
				queue.append(n)
		var head := Vector2i(stand.x, rock_row(stand.x, rocks) - 1)
		var back: int = MiniGrid.steps(stand, {head: true}, walls)
		if back < 0 or back * STEP_MS > 0.6 * STUN_MS[run.level - 1]:
			continue
		mem.rocks = rocks
		run.blocked = {}
		for r in rocks:
			run.blocked[MiniGrid.idx(r)] = true
		return
	push_error("mongoose: no layout found")


## Where its head is while it reels: above the rock it struck.
static func head_cell(run) -> Vector2i:
	return Vector2i(int(run.mem.col), int(run.mem.strike_row))


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var dt: float = t - float(mem.last)
	mem.last = t
	match mem.phase:
		"track":
			mem.head = move_toward(float(mem.head), float(run.soul.x), HEAD_SPEED * dt / 1000.0)
			if t - float(mem.from) >= track_ms(run):
				mem.col = clampi(roundi(float(mem.head)), 0, Dodge.COLS - 1)
				mem.head = float(mem.col)
				mem.phase = "lock"
				mem.from = t
		"lock":
			if t - float(mem.from) >= lock_ms(run):
				_strike(run, t, events)
		"stun":
			if t - float(mem.from) >= stun_ms(run):
				mem.phase = "rest"
				mem.from = t
		"rest":
			if t - float(mem.from) >= REST_MS:
				mem.phase = "track"
				mem.from = t
				_rocks(run)


static func _strike(run, t: float, events: Array) -> void:
	var mem: Dictionary = run.mem
	var col: int = mem.col
	var rr: int = rock_row(col, mem.rocks)
	mem.struck_at = t
	mem.from = t
	if rr >= 0 and not (run.soul.x == col and run.soul.y < rr):
		mem.strike_row = rr - 1
		mem.phase = "stun"
		mem.result = "stunned"
		events.append({"type": "sound", "name": "hit"})
	else:
		mem.strike_row = run.soul.y - 1 if run.soul.x == col else Dodge.ROWS - 1
		mem.phase = "rest"
		mem.result = "missed"
		if run.soul.x == col:
			mem.misses += 1
			mem.hit_at = t
			run.hurt(t, events)
			if mem.misses >= MISSES:
				run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or to.y < FIRST_ROW or mem.rocks.has(to):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	if mem.phase == "stun" and to == head_cell(run):
		mem.phase = "rest"
		mem.from = t
		mem.bitten_at = t
		mem.result = "bitten"
		run.win(null, 2, "good")
	return true
