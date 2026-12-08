## Minesweep (the sapper's trump, docs/MONSTER_GAMES.md): a strip of 15 squares (three wide, five long) lies across the box between
## where you start (the bottom) and the far edge; some of its squares hold a mine, hidden. Some squares are turned over already and
## show dots: one dot for each mine touching that square (corners too). Cross the strip without stepping on one: every square you
## can be sure of is safe by the dots, and one you step on safely turns over and shows its dots too. A mine: a hit (it goes off, you
## are back at the start, and it stays marked). Across: something done right, and a new strip. Out of time: a hit too. The third
## miss ends it. A higher level has more mines, fewer squares turned over and less time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8800.0
const COLS := 3
const ROWS := 5
const X0 := 2 # the strip's first column in the box, and its first row (the box's row above it is the far edge)
const Y0 := 1
const MINES := [2, 2, 3, 3, 4]
const CLUES := [7, 6, 6, 5, 5] # squares turned over to begin with, by level
const LAY_MS := [5000.0, 4800.0, 4600.0, 4400.0, 4200.0] # to get across, by level, divided by tempo()
const LAY_LEAST_MS := 3200.0
const DONE_MS := 350.0
const BOOM_MS := 450.0
const MISSES := 3
const START := Vector2i(3, 6)
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
static var _pop := PackedByteArray()
static var _nb := []


static func _tables() -> void:
	if not _pop.is_empty():
		return
	_pop.resize(1 << 15)
	for m in 1 << 15:
		_pop[m] = _pop[m >> 1] + (m & 1)
	for i in COLS * ROWS:
		var mask := 0
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var c: int = i % COLS + dx
				var r: int = i / COLS + dy
				if (dx != 0 or dy != 0) and c >= 0 and c < COLS and r >= 0 and r < ROWS:
					mask |= 1 << (r * COLS + c)
		_nb.append(mask)


## How many mines touch square `i` (a bit set of mines `mines`).
static func touching(mines: int, i: int) -> int:
	_tables()
	return _pop[mines & int(_nb[i])]


## The squares that are mines in none of the mine sets that fit what the turned-over squares say, as a bit set (the ones you can be sure of).
static func sure(mines: int, shown: int) -> int:
	_tables()
	var unknown: Array = []
	for i in COLS * ROWS:
		if shown & (1 << i) == 0:
			unknown.append(i)
	var clues: Array = []
	for i in COLS * ROWS:
		if shown & (1 << i) != 0:
			clues.append([int(_nb[i]), touching(mines, i)])
	var possible := 0
	var n: int = unknown.size()
	for combo in 1 << n:
		var set := 0
		for j in n:
			if combo & (1 << j) != 0:
				set |= 1 << int(unknown[j])
		var ok := true
		for c in clues:
			if _pop[set & int(c[0])] != int(c[1]):
				ok = false
				break
		if ok:
			possible |= set
	return ((1 << (COLS * ROWS)) - 1) & ~possible & ~shown


static func cell_of(c: Vector2i) -> int:
	return (c.y - Y0) * COLS + (c.x - X0)


static func in_strip(c: Vector2i) -> bool:
	return c.x >= X0 and c.x < X0 + COLS and c.y >= Y0 and c.y < Y0 + ROWS


static func begin(run, rng: Rng) -> void:
	_tables()
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	for y in range(Y0, Y0 + ROWS):
		for x in Dodge.COLS:
			if x < X0 or x >= X0 + COLS:
				run.blocked[Dodge.index(x, y)] = true
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 200.0, "mines": 0, "shown": 0, "sure": 0, "boomed": 0,
		"ends": 0.0, "done_at": -1e9, "boom_at": -1e9, "boom": -1, "misses": 0, "safe_at": -1e9, "layout": 0}
	run.soul = START


static func lay_ms(run) -> float:
	return maxf(LAY_LEAST_MS, LAY_MS[run.level - 1] / run.tempo())


## The squares you can walk now: turned over, or sure to be safe, and not a mine that went off.
static func passable(mem: Dictionary) -> int:
	return (int(mem.shown) | int(mem.sure)) & ~int(mem.boomed)


## Whether the strip can be crossed on what is turned over and sure, and needs at least one square that is only sure.
static func crossable(mem: Dictionary) -> bool:
	var ok: int = passable(mem)
	var seen := {}
	var queue := []
	for x in COLS:
		if ok & (1 << ((ROWS - 1) * COLS + x)) != 0:
			queue.append(Vector2i(x, ROWS - 1))
			seen[Vector2i(x, ROWS - 1)] = 0
	var best := -1
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c.y == 0:
			best = int(seen[c])
			break
		for d in DIRS:
			var n: Vector2i = c + d
			if n.x < 0 or n.x >= COLS or n.y < 0 or n.y >= ROWS or seen.has(n) or ok & (1 << (n.y * COLS + n.x)) == 0:
				continue
			seen[n] = seen[c] + 1
			queue.append(n)
	return best >= 0


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	for tries in 60:
		var mines := 0
		while _pop[mines] < MINES[run.level - 1]:
			mines |= 1 << rng.int_range(0, COLS * ROWS - 1)
		var safe_cells := []
		for i in COLS * ROWS:
			if mines & (1 << i) == 0:
				safe_cells.append(i)
		var shown := 0
		var pool := rng.shuffle(safe_cells)
		for i in mini(CLUES[run.level - 1], pool.size()):
			shown |= 1 << int(pool[i])
		var cand := {"shown": shown, "sure": sure(mines, shown), "boomed": 0}
		# a strip worth crossing: it can be crossed, but not on the turned-over squares alone
		if crossable(cand) and not crossable({"shown": shown, "sure": 0, "boomed": 0}):
			mem.mines = mines
			mem.shown = shown
			mem.sure = cand.sure
			break
		mem.mines = mines
		mem.shown = shown
		mem.sure = cand.sure
	mem.boomed = 0
	mem.layout = int(mem.layout) + 1
	mem.ends = t + lay_ms(run)
	mem.phase = "cross"
	run.soul = START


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
			if t + lay_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"cross":
			if t >= mem.ends:
				mem.misses = int(mem.misses) + 1
				mem.boom_at = t
				mem.boom = -1
				run.hurt(t, events)
				mem.phase = "rest"
				mem.next = t + DONE_MS
				if mem.misses >= MISSES:
					run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "cross" or (d.x == 0 and d.y == 0):
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	if to.y == 0:
		mem.done_at = t
		mem.phase = "rest"
		mem.next = t + DONE_MS
		run.win(null, 2, "good")
	elif in_strip(to):
		var i: int = cell_of(to)
		if int(mem.mines) & (1 << i) != 0:
			mem.boomed = int(mem.boomed) | (1 << i)
			mem.boom = i
			mem.boom_at = t
			mem.owed = true # the hit lands with the next update
			run.soul = START
		else:
			mem.shown = int(mem.shown) | (1 << i)
			mem.safe_at = t
	return true
