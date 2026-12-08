## Chain (the boulder's game, docs/MONSTER_GAMES.md): a boulder waits at the left end of a stone track across the box, with stones standing
## along it and gaps between them, and you carry exactly as many spare stones as there are gaps. Walk beside the track and push
## toward an empty square of it to set a stone there. When the last is set, or the fuse is out, the boulder rolls: it knocks the first stone,
## and a stone that falls knocks the one beside it. All of them down: something done right. Some left standing: a hit. A higher level has
## more gaps to fill, and less time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const STONES := [3, 3, 4, 3, 2] # stones standing at first, by level
const GAPS := [1, 2, 2, 3, 4] # gaps between them (and spares carried)
const FUSE_MS := [4500.0, 4300.0, 4100.0, 3800.0, 3500.0] # before it rolls anyway, by level, divided by tempo()
const ROLL_DELAY_MS := 450.0 # from the last stone set to the roll
const CELL_MS := 110.0 # the boulder takes this long a square
const NEXT_MS := 700.0
const STEP_MS := 130.0 # what a board is made fair for: a hand's step
const TRACKS := [2, 3, 4] # the rows the track may run along


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "row": 3, "stones": {}, "hand": 0, "phase": "set", "from": run.t0, "ready_at": -1.0,
		"rolled_at": -1e9, "fell": 0, "total": 0, "result": "", "ended_at": -1e9, "set_at": -1e9, "set_x": -1}
	_lay(run, run.t0)


static func fuse_ms(run) -> float:
	return FUSE_MS[run.level - 1] / run.tempo()


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = STONES[run.level - 1]
	var g: int = GAPS[run.level - 1]
	for tries in 100:
		var row: int = TRACKS[mem.rng.int_range(0, TRACKS.size() - 1)]
		var span: int = n + g
		var x0: int = mem.rng.int_range(1, 7 - span)
		var inner := range(x0 + 1, x0 + span - 1)
		mem.rng.shuffle(inner)
		var gaps: Array = inner.slice(0, g)
		var stones := {}
		for x in range(x0, x0 + span):
			if not gaps.has(x):
				stones[x] = true
		var from := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if from.y == row:
			continue
		var side: int = row - 1 if from.y < row else row + 1
		var total := 0
		var at: Vector2i = from
		var ordered := gaps.duplicate()
		ordered.sort()
		for x in ordered:
			total += MiniGrid.steps(at, {Vector2i(x, side): true}, {}) + 1
			at = Vector2i(x, side)
		if total * STEP_MS > 0.6 * FUSE_MS[run.level - 1]:
			continue
		mem.row = row
		mem.stones = stones
		mem.hand = g
		mem.total = n + g
		mem.phase = "set"
		mem.from = t
		mem.ready_at = -1.0
		mem.fell = 0
		mem.set_x = -1
		run.soul = from
		run.blocked = {}
		for x in 7:
			run.blocked[MiniGrid.idx(Vector2i(x, row))] = true # the track: walked beside, not on
		return
	push_error("chain: no board found")


## The empty squares of the track between its first and last stone.
static func gaps_of(run) -> Array:
	var xs: Array = run.mem.stones.keys()
	if xs.is_empty():
		return []
	var out := []
	for x in range(xs.min(), xs.max() + 1):
		if not run.mem.stones.has(x):
			out.append(x)
	return out


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	match mem.phase:
		"set":
			if (mem.hand == 0 and float(mem.ready_at) >= 0.0 and t >= float(mem.ready_at)) or t - float(mem.from) >= fuse_ms(run):
				_roll(run, t, events)
		"roll":
			if t - float(mem.rolled_at) >= (mem.stones.size() + 1) * CELL_MS + 250.0:
				mem.phase = "gap"
				mem.ended_at = t
		"gap":
			if t - float(mem.ended_at) >= NEXT_MS:
				_lay(run, t)


## The boulder rolls: it knocks the first stone, and each stone that falls knocks the one beside it.
static func _roll(run, t: float, events: Array) -> void:
	var mem: Dictionary = run.mem
	var xs: Array = mem.stones.keys()
	xs.sort()
	var fell := 0
	var x: int = xs[0]
	while mem.stones.has(x):
		fell += 1
		x += 1
	mem.fell = fell
	mem.rolled_at = t
	mem.phase = "roll"
	if fell >= xs.size() and gaps_of(run).is_empty():
		mem.result = "all"
		run.win(events, 2, "good")
	else:
		mem.result = "some"
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "set":
		return true
	var to: Vector2i = run.soul + d
	if to.y == int(mem.row) and Dodge.in_box(to.x, to.y):
		if to.x >= 1 and not mem.stones.has(to.x) and mem.hand > 0:
			mem.stones[to.x] = true
			mem.hand -= 1
			mem.set_at = t
			mem.set_x = to.x
			if mem.hand == 0:
				mem.ready_at = t + ROLL_DELAY_MS
			run.tell({"type": "sound", "name": "hit"})
		else:
			run.tell({"type": "sound", "name": "bump"})
		return true
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	return true
