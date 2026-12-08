## Heave (the rock's game, docs/MONSTER_GAMES.md): stones lie about the box, and a mark for each on the ground. Walk into a stone
## to push it a square, if nothing is behind it; you can't pull. All stones on marks: something done right, and the rock lays out
## another. A stone pushed into a corner off its mark is stuck for good: it cracks (a hit) and the stones go back to where they
## were. Time up with stones off their marks: a hit. One stone at level 1 and 2, two from level 3, laid further from their marks
## the higher the level.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const STONES := [1, 1, 2, 2, 2]
const PULLS := [3, 5, 7, 9, 11] # how far from solved a layout is made, by level
const WALLS := [3, 3, 4, 4, 5]
const DONE_MS := 300.0
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "stones": [], "marks": [], "start": [], "you": Vector2i.ZERO, "done_at": -1e9,
		"cracked_at": -1e9, "cracked": Vector2i(-1, -1), "pending": false, "charged": false}
	_lay(run)


static func free_at(run, c: Vector2i, stones: Array) -> bool:
	return Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y)) and not stones.has(c)


## A layout made by pulling the stones off their marks: it can always be pushed back.
static func _lay(run) -> void:
	var mem: Dictionary = run.mem
	for tries in 80:
		run.blocked = {}
		for i in WALLS[run.level - 1]:
			run.blocked[Dodge.index(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))] = true
		var marks := []
		while marks.size() < STONES[run.level - 1]:
			var m := Vector2i(mem.rng.int_range(1, 5), mem.rng.int_range(1, 5))
			if free_at(run, m, marks):
				marks.append(m)
		var stones: Array = marks.duplicate()
		var you := Vector2i(-1, -1)
		for k in 30:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
			if free_at(run, c, stones):
				you = c
				break
		if you.x < 0:
			continue
		var pulled := 0
		for step in 200:
			if pulled >= PULLS[run.level - 1]:
				break
			var d: Vector2i = DIRS[mem.rng.int_range(0, 3)]
			var to: Vector2i = you + d
			if not free_at(run, to, stones):
				continue
			var behind: Vector2i = you - d
			var i := stones.find(behind)
			if i >= 0 and mem.rng.chance(0.7):
				stones[i] = you
				pulled += 1
			you = to
		if stones.all(func(s): return not marks.has(s)) and not _stuck(run, stones, marks):
			mem.marks = marks
			mem.stones = stones
			mem.start = stones.duplicate()
			mem.you = you
			mem.you_start = you
			run.soul = you
			return


## Whether a stone off its mark sits in a corner (two walls or edges at right angles): it can never be pushed out.
static func _stuck(run, stones: Array, marks: Array) -> bool:
	for s in stones:
		if marks.has(s):
			continue
		var up: bool = not free_at(run, s + Vector2i(0, -1), [])
		var down: bool = not free_at(run, s + Vector2i(0, 1), [])
		var left: bool = not free_at(run, s + Vector2i(-1, 0), [])
		var right: bool = not free_at(run, s + Vector2i(1, 0), [])
		if (up or down) and (left or right):
			return true
	return false


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.pending and t - float(mem.done_at) >= DONE_MS:
		mem.pending = false
		_lay(run)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("stones", []).is_empty() or mem.pending:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
		run.tell({"type": "sound", "name": "bump"})
		return true
	var i: int = mem.stones.find(to)
	if i >= 0:
		var beyond: Vector2i = to + d
		if not free_at(run, beyond, mem.stones):
			run.tell({"type": "sound", "name": "bump"})
			return true
		mem.stones[i] = beyond
		run.tell({"type": "sound", "name": "hit"})
	run.soul = to
	if mem.stones.all(func(s): return mem.marks.has(s)):
		mem.done_at = t
		mem.pending = true
		run.win(null, 2, "good")
	elif _stuck(run, mem.stones, mem.marks):
		mem.cracked_at = t
		mem.cracked = mem.stones[i] if i >= 0 else Vector2i(-1, -1)
		mem.owed = true # the hit lands with the next update
		mem.stones = mem.start.duplicate()
		run.soul = mem.you_start
	return true


## The shortest pushing from here (`you`, `stones`), as steps; [] when none is found.
static func solve(run, you: Vector2i, stones: Array) -> Array:
	var marks: Array = run.mem.marks
	var seen := {str([you, stones]): true}
	var queue := [[you, stones, []]]
	var looked := 0
	while not queue.is_empty() and looked < 6000:
		var s: Array = queue.pop_front()
		looked += 1
		for d in DIRS:
			var to: Vector2i = s[0] + d
			if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
				continue
			var st: Array = s[1].duplicate()
			var i := st.find(to)
			if i >= 0:
				if not free_at(run, to + d, st):
					continue
				st[i] = to + d
				if _stuck(run, st, marks):
					continue
			var steps: Array = s[2] + [d]
			if st.all(func(c): return marks.has(c)):
				return steps
			var key_s := str([to, st])
			if seen.has(key_s):
				continue
			seen[key_s] = true
			queue.append([to, st, steps])
	return []
