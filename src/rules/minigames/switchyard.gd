## Switchyard (the boulder's trump, docs/MONSTER_GAMES.md): boulders wait at the top of the box, each over a track that runs down. A track runs
## straight down until it meets a switch, which sends it a square to the left or the right (a small mark shows which) and on down.
## Holes wait at the foot, each as big as one boulder. Walk onto a switch to throw it. When every boulder is on a track to a hole its own
## size (no two to one) and you stand still a moment, or when the fuse is out, they roll: all in their holes is something done
## right, any that isn't is a hit. More boulders and switches at a higher level.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const BOULDERS := [2, 2, 3, 3, 4]
const SWITCHES := [2, 3, 3, 4, 4]
const FUSE_MS := [3000.0, 3000.0, 3200.0, 3300.0, 3400.0] # before they roll anyway, by level, divided by tempo()
const STILL_MS := 500.0 # sorted and still this long: they roll
const ROW_MS := 100.0 # a boulder takes this long a row
const NEXT_MS := 500.0
const STEP_MS := 130.0 # what a board is made fair for: a hand's step
const FOOT := 6
static var _memo := {}


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "switches": {}, "starts": [], "sizes": [], "holes": {}, "phase": "set", "from": run.t0,
		"moved_at": run.t0, "rolled_at": -1e9, "result": "", "ended_at": -1e9, "thrown_at": -1e9, "thrown": Vector2i(-1, -1), "id": 0}
	_lay(run, run.t0)


static func fuse_ms(run) -> float:
	return FUSE_MS[run.level - 1] / run.tempo()


## The squares boulder `i` rolls through, top to foot, with the switches as they stand now (`state`: square -> true to send it right).
static func route(mem: Dictionary, i: int, state: Dictionary) -> Array:
	var x: int = mem.starts[i]
	var cells := [Vector2i(x, 0)]
	for y in range(0, FOOT):
		var c := Vector2i(x, y)
		if state.has(c):
			x += 1 if state[c] else -1
		cells.append(Vector2i(x, y + 1))
	return cells


## Whether every boulder ends in a hole of its own size, no two in one.
static func sorted(mem: Dictionary, state: Dictionary) -> bool:
	var used := {}
	for i in mem.starts.size():
		var end: Vector2i = route(mem, i, state).back()
		if not mem.holes.has(end.x) or mem.holes[end.x] != mem.sizes[i] or used.has(end.x):
			return false
		used[end.x] = true
	return true


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = BOULDERS[run.level - 1]
	for tries in 300:
		var cols := range(0, 7)
		mem.rng.shuffle(cols)
		var starts: Array = cols.slice(0, n)
		var sizes := []
		for i in n:
			sizes.append(i % 2)
		mem.rng.shuffle(sizes)
		var cells := []
		while cells.size() < SWITCHES[run.level - 1]:
			var c := Vector2i(mem.rng.int_range(1, 5), mem.rng.int_range(1, 5))
			if not cells.has(c):
				cells.append(c)
		var solved := {}
		for c in cells:
			solved[c] = mem.rng.chance(0.5)
		var draft := {"starts": starts}
		var ends := {}
		var ok := true
		for i in n:
			var end: Vector2i = route(draft, i, solved).back()
			if ends.has(end.x):
				ok = false
				break
			ends[end.x] = sizes[i]
		if not ok:
			continue
		var state: Dictionary = solved.duplicate()
		for k in 6:
			for c in cells:
				if mem.rng.chance(0.4):
					state[c] = not state[c]
			mem.starts = starts
			mem.sizes = sizes
			mem.holes = ends
			if not sorted(mem, state):
				break
		if sorted(mem, state):
			continue
		mem.switches = state
		var from := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if state.has(from):
			continue
		run.soul = from
		mem.id += 1
		var plan: Array = solve(run)
		if plan.is_empty() or plan.size() * STEP_MS > 0.6 * FUSE_MS[run.level - 1]:
			continue
		mem.phase = "set"
		mem.from = t
		mem.moved_at = t
		return
	push_error("switchyard: no board found")


## The shortest walk (as keys) that throws the switches so the boulders sort, [] if there is none (or they are already sorted).
static func solve(run) -> Array:
	var mem: Dictionary = run.mem
	var cells: Array = mem.switches.keys()
	var bits0 := 0
	for i in cells.size():
		if mem.switches[cells[i]]:
			bits0 |= 1 << i
	if sorted(mem, mem.switches):
		return []
	var id := "%d|%d|%d|%d" % [mem.id, hash(str(cells)), MiniGrid.idx(run.soul), bits0]
	if _memo.has(id):
		return _memo[id]
	var seen := {"%s|%d" % [run.soul, bits0]: true}
	var queue := [[run.soul, bits0, []]]
	var found := []
	var looked := 0
	while not queue.is_empty() and looked < 5000:
		var s: Array = queue.pop_front()
		looked += 1
		for d in MiniGrid.DIRS:
			var n: Vector2i = s[0] + d
			if not Dodge.in_box(n.x, n.y):
				continue
			var bits: int = s[1]
			var i: int = cells.find(n)
			if i >= 0:
				bits ^= 1 << i
			var keys: Array = s[2] + [MiniGrid.NAMES[d]]
			var state := {}
			for j in cells.size():
				state[cells[j]] = (bits >> j) & 1 == 1
			if sorted(mem, state):
				_memo[id] = keys
				return keys
			var k := "%s|%d" % [n, bits]
			if not seen.has(k):
				seen[k] = true
				queue.append([n, bits, keys])
	_memo[id] = found
	return found


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	match mem.phase:
		"set":
			var ready: bool = sorted(mem, mem.switches) and t - float(mem.moved_at) >= STILL_MS
			if ready or t - float(mem.from) >= fuse_ms(run):
				mem.phase = "roll"
				mem.rolled_at = t
				if sorted(mem, mem.switches):
					mem.result = "sorted"
					run.win(events, 2, "good")
				else:
					mem.result = "jammed"
					run.hurt(t, events)
		"roll":
			if t - float(mem.rolled_at) >= (FOOT + 1) * ROW_MS + 300.0:
				mem.phase = "gap"
				mem.ended_at = t
		"gap":
			if t - float(mem.ended_at) >= NEXT_MS:
				_lay(run, t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "set":
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	mem.moved_at = t
	if mem.switches.has(to):
		mem.switches[to] = not mem.switches[to]
		mem.thrown_at = t
		mem.thrown = to
		run.tell({"type": "sound", "name": "tick"})
	return true
