## Currents (the tide's trump, docs/MONSTER_GAMES.md): you swim from the bottom of the box to the shore along its top. Rivers run
## along some rows and columns of the water, and a step that ends in one is carried one square further the way it flows (only
## the one, a river does not carry you on into the next). A whirlpool takes you if you step into it or are carried into it (a
## hit, and you are back at the start). The shore, in the top row: something done right, and the tide lays the rivers out
## again. A higher level has more rivers and whirlpools, a longer way, and from level 4 the rivers turn round every few seconds.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const LANES := [2, 3, 3, 4, 4]
const WHIRLS := [1, 2, 2, 3, 3]
const WAY := [[5, 7], [5, 8], [6, 9], [7, 10], [8, 11]] # the fewest and most steps of the shortest way, by level
const FLIP_MS := [0.0, 0.0, 0.0, 5000.0, 3800.0] # rivers turn round this often, by level, divided by tempo() (0: never)
const FLIP_LEAST_MS := 2300.0
const FLIP_WARN_MS := 700.0
const DONE_MS := 400.0
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	print_verbose("currents: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "flow": {}, "whirl": {}, "start": Vector2i.ZERO, "sign": 1, "layout": 0, "flip_at": INF,
		"flipped_at": -1e9, "caught_at": -1e9, "caught": Vector2i(-1, -1), "done_at": -1e9, "pending": false, "owed": false, "charged": false}
	_lay(run, run.t0)


static func flip_ms(run) -> float:
	var base: float = FLIP_MS[run.level - 1]
	return 0.0 if base <= 0.0 else maxf(FLIP_LEAST_MS, base / run.tempo())


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	for tries in 120:
		var flow := {}
		for i in LANES[run.level - 1]:
			var dir: Vector2i = DIRS[mem.rng.int_range(0, 3)]
			var lane: int = mem.rng.int_range(1, 5) if dir.y == 0 else mem.rng.int_range(0, 6)
			for k in 7:
				var c := Vector2i(k, lane) if dir.y == 0 else Vector2i(lane, k)
				flow[Dodge.index(c.x, c.y)] = dir
		var start := Vector2i(mem.rng.int_range(0, 6), 6)
		var whirl := {}
		while whirl.size() < WHIRLS[run.level - 1]:
			var w := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(1, 5))
			whirl[Dodge.index(w.x, w.y)] = true
		mem.flow = flow
		mem.whirl = whirl
		mem.start = start
		mem.sign = 1
		var way: int = shortest(run, start)
		mem.sign = -1
		var back: int = shortest(run, start)
		mem.sign = 1
		if way >= WAY[run.level - 1][0] and way <= WAY[run.level - 1][1] and back >= 0:
			run.soul = start
			mem.pending = false
			mem.layout = hash(str([flow, whirl]))
			mem.flip_at = t + flip_ms(run) if flip_ms(run) > 0.0 else INF
			return


## What a step from `c` the way `d` comes to: {"at": where you end, "caught": a whirlpool has you, "bump": you did not move}.
static func step(run, c: Vector2i, d: Vector2i) -> Dictionary:
	var mem: Dictionary = run.mem
	var to: Vector2i = c + d
	if not Dodge.in_box(to.x, to.y):
		return {"at": c, "caught": false, "bump": true}
	if mem.whirl.has(Dodge.index(to.x, to.y)):
		return {"at": to, "caught": true, "bump": false}
	if mem.flow.has(Dodge.index(to.x, to.y)):
		var pushed: Vector2i = to + mem.flow[Dodge.index(to.x, to.y)] * int(mem.sign)
		if Dodge.in_box(pushed.x, pushed.y):
			to = pushed
			if mem.whirl.has(Dodge.index(to.x, to.y)):
				return {"at": to, "caught": true, "bump": false}
	return {"at": to, "caught": false, "bump": false}


## The fewest steps from `from` to the shore without a whirlpool, -1 when there is no way (rivers as they run now).
static func shortest(run, from: Vector2i) -> int:
	var seen := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c.y == 0:
			return seen[c]
		for d in DIRS:
			var r := step(run, c, d)
			if r.caught or r.bump or seen.has(r.at):
				continue
			seen[r.at] = seen[c] + 1
			queue.append(r.at)
	return -1


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_lay(run, t)
		return
	if t >= mem.flip_at:
		mem.sign = -int(mem.sign)
		mem.flipped_at = t
		mem.flip_at = t + flip_ms(run)
		events.append({"type": "sound", "name": "tick"})
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.flow.is_empty() or mem.pending:
		return true
	var r := step(run, run.soul, d)
	if r.bump:
		run.tell({"type": "sound", "name": "bump"})
		return true
	if r.caught:
		mem.caught_at = t
		mem.caught = r.at
		mem.owed = true # the hit lands with the next update
		run.soul = mem.start
		return true
	run.soul = r.at
	if r.at.y == 0:
		mem.pending = true
		mem.done_at = t
		run.win(null, 3, "good")
	return true
