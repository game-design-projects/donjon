## Antidote (the cobra's game, docs/MONSTER_GAMES.md): herbs of four shapes grow about the box, and the recipe is in the top row: the herbs
## it wants, in order. Walk onto the one it wants next and you gather it; onto any other and it stings (a hit; it stays where it grows).
## The whole recipe in order: something done right, and another recipe is laid. Out of time: a hit. Longer recipes, and more herbs
## that are not wanted, at a higher level.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const SHAPES := [3, 3, 4, 4, 4] # kinds of herb on the board, by level
const RECIPE := [3, 3, 4, 4, 5]
const SPARE := [2, 3, 3, 4, 4] # herbs that are not wanted
const ROUND_MS := [4800.0, 5000.0, 5400.0, 5600.0, 5800.0] # a recipe's time, by level, divided by tempo()
const NEXT_MS := 600.0
const STEP_MS := 130.0 # what a board is made fair for: a hand's step


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "herbs": {}, "recipe": [], "gathered": 0, "phase": "play", "from": run.t0,
		"ended_at": -1e9, "result": "", "got_at": -1e9, "got_cell": Vector2i(-1, -1), "stung_at": -1e9}
	_lay(run, run.t0)


static func round_ms(run) -> float:
	return ROUND_MS[run.level - 1] / run.tempo()


## The herbs wanted next and not yet gathered: the cells of the right shape.
static func wanted_cells(run) -> Dictionary:
	var mem: Dictionary = run.mem
	var out := {}
	if mem.gathered >= mem.recipe.size():
		return out
	for c in mem.herbs:
		if mem.herbs[c] == mem.recipe[mem.gathered]:
			out[c] = true
	return out


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var shapes: int = SHAPES[run.level - 1]
	var n: int = RECIPE[run.level - 1]
	for tries in 100:
		var recipe := []
		var pool := range(shapes)
		mem.rng.shuffle(pool)
		for i in n:
			if i < shapes:
				recipe.append(pool[i])
			else:
				var s: int = mem.rng.int_range(0, shapes - 1)
				while s == recipe.back():
					s = mem.rng.int_range(0, shapes - 1)
				recipe.append(s)
		var herbs := {}
		var kinds := recipe.duplicate()
		for i in SPARE[run.level - 1]:
			kinds.append(mem.rng.int_range(0, shapes - 1))
		var cells := []
		while cells.size() < kinds.size() + 1:
			var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(1, 6))
			if not cells.has(c):
				cells.append(c)
		var from: Vector2i = cells.pop_back()
		for i in kinds.size():
			herbs[cells[i]] = kinds[i]
		# the same walk as the bot's: nearest wanted herb each time, round the others
		var at: Vector2i = from
		var left := herbs.duplicate()
		var total := 0
		var ok := true
		for want in recipe:
			var goals := {}
			var walls := {}
			for c in left:
				if left[c] == want:
					goals[c] = true
				else:
					walls[c] = true
			var d: int = MiniGrid.steps(at, goals, walls)
			if d < 0:
				ok = false
				break
			total += d
			var nearest: Vector2i = _nearest(at, goals, walls)
			left.erase(nearest)
			at = nearest
		if not ok or total * STEP_MS > 0.6 * ROUND_MS[run.level - 1]:
			continue
		mem.herbs = herbs
		mem.recipe = recipe
		mem.gathered = 0
		mem.phase = "play"
		mem.from = t
		run.soul = from
		return
	push_error("antidote: no board found")


## The goal a shortest walk from `from` reaches first.
static func _nearest(from: Vector2i, goals: Dictionary, walls: Dictionary) -> Vector2i:
	var seen := {from: true}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in MiniGrid.DIRS:
			var n: Vector2i = c + d
			if seen.has(n) or not Dodge.in_box(n.x, n.y) or (walls.has(n) and not goals.has(n)):
				continue
			if goals.has(n):
				return n
			seen[n] = true
			queue.append(n)
	return from


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.phase == "gap":
		if t - float(mem.ended_at) >= NEXT_MS:
			_lay(run, t)
		return
	if t - float(mem.from) >= round_ms(run):
		mem.phase = "gap"
		mem.ended_at = t
		mem.result = "late"
		run.hurt(t, events)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	if mem.herbs.has(to):
		if mem.herbs[to] == mem.recipe[mem.gathered]:
			mem.herbs.erase(to)
			mem.gathered += 1
			mem.got_at = t
			mem.got_cell = to
			if mem.gathered >= mem.recipe.size():
				mem.phase = "gap"
				mem.ended_at = t
				mem.result = "done"
				run.win(null, 2, "good")
			else:
				run.tell({"type": "sound", "name": "tick"})
		else:
			mem.stung_at = t
			mem.owed = true # the hit lands with the next update
	return true
