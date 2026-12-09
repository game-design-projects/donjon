## Mould (the ooze's second): a seed of mould grows a square at a time, each new square shown a step before it takes, and
## it grows toward you. When it has grown, it holds a moment and then dries all at once. Step off what is growing and keep
## ahead of its edge; it never grows a square with nowhere to step from. Now and then the square it takes is yours, and the
## squares beside you are mould until a moment before.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 300.0 # a square of growth
const LEAST := 8 # squares it grows to
const MOST := 14
const HOLD_MS := 600.0 # grown, before it dries
const GAP_MS := 300.0 # dry, before the next seed
const TOWARD := 0.8 # how often a new square is the one nearest you
const TRAP := 0.4 # how often a square that is yours shuts the squares beside you first
const TRAP_MS := 260.0
const SHUT_GAP_MS := 60.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "taken": [], "size": 0, "due": 0.0, "dry": 0.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var mem: Dictionary = run.mem
	var step := Kit.ms(run, STEP_MS, 240.0)
	var warn := Kit.warn(run, 0.0, 1)
	if mem.size == 0:
		if t < mem.next:
			return
		mem.size = rng.int_range(LEAST, MOST)
		mem.taken = []
		mem.due = t + warn + 40.0
		mem.dry = mem.due + (mem.size - 1) * step + Kit.ms(run, HOLD_MS, 300.0)
	while mem.size > 0 and t >= mem.due - warn:
		var k := _next(run, rng, mem.taken)
		if k < 0:
			mem.size = mem.taken.size()
		else:
			var soul_k := Dodge.index(run.soul.x, run.soul.y)
			var hit: float = mem.due
			if k == soul_k and rng.chance(TRAP):
				var lit_hit := t + warn + TRAP_MS # the mould over you comes a little later than its step
				if Kit.shut(run, t, lit_hit, run.soul, [k], SHUT_GAP_MS, "goo"):
					hit = lit_hit
			Kit.land(run, t, hit, [k], mem.dry - hit, "goo", {"at": k})
			mem.taken.append(k)
			mem.due += step
		if mem.taken.size() >= mem.size:
			mem.next = mem.dry + Kit.ms(run, GAP_MS, 250.0)
			mem.size = 0
			print_verbose("spread: %d squares, dries at %.0f" % [mem.taken.size(), mem.dry])
			return


## The next square the mould takes: a seed two or three squares from you to begin with, then one next to what it has, the nearest
## to you most of the time (yours too: it comes for you). A square is only taken while it leaves a neighbour that is not mould.
## -1 if there is none.
static func _next(run, rng: Rng, taken: Array) -> int:
	var soul: Vector2i = run.soul
	if taken.is_empty():
		var seeds := []
		for k in Dodge.COLS * Dodge.ROWS:
			var d := Kit.reach(Kit.cell(k), soul)
			if d >= 2 and d <= 3:
				seeds.append(k)
		return rng.pick(seeds)
	var edge := []
	for k in taken:
		for d in Kit.DIRS:
			var n: Vector2i = Kit.cell(k) + d
			var j := Dodge.index(n.x, n.y)
			if Dodge.in_box(n.x, n.y) and not taken.has(j) and not edge.has(j) and _open_after(j, taken):
				edge.append(j)
	if edge.is_empty():
		return -1
	if rng.chance(TOWARD):
		var pick: int = edge[0]
		for j in edge:
			if Kit.reach(Kit.cell(j), soul) < Kit.reach(Kit.cell(pick), soul):
				pick = j
		return pick
	return rng.pick(edge)


## Whether square `j` would still have two neighbours that are not mould, so no square is ever a dead end.
static func _open_after(j: int, taken: Array) -> bool:
	var free := 0
	for d in Kit.DIRS:
		var n: Vector2i = Kit.cell(j) + d
		if Dodge.in_box(n.x, n.y) and not taken.has(Dodge.index(n.x, n.y)):
			free += 1
	return free >= 2
