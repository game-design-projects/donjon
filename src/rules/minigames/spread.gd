## Mould (the ooze's second): a seed of mould grows a square at a time, each new square shown a step before it takes, and
## it grows toward you. When it has grown, it holds a moment and then dries all at once. Step off what is growing and keep
## ahead of its edge; it never grows a square with nowhere to step from.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 300.0 # a square of growth
const WARN_MS := 640.0 # how long before it takes a square shows
const LEAST := 8 # squares it grows to
const MOST := 14
const HOLD_MS := 600.0 # grown, before it dries
const GAP_MS := 450.0 # dry, before the next seed
const TOWARD := 0.7 # how often a new square is the one nearest you


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var step := Kit.ms(run, STEP_MS, 240.0)
	var warn := Kit.warn(run, WARN_MS, 1)
	var order := _grow(run, rng, rng.int_range(LEAST, MOST))
	var first := t + warn
	var dry := first + (order.size() - 1) * step + Kit.ms(run, HOLD_MS, 300.0)
	for i in order.size():
		var k: int = order[i]
		var hit := first + i * step
		Kit.later(run, hit - warn, hit, [k], dry - hit, "goo", {"at": k})
	Kit.flush(run, t)
	run.mem.next = dry + Kit.ms(run, GAP_MS, 250.0)
	print_verbose("spread: %d squares from %s, dries at %.0f" % [order.size(), Kit.cell(order[0]), dry])


## The squares a mould takes, in order: a seed two or three squares from you, then one next to what it has, nearest you most of
## the time. A square is only taken while it leaves a neighbour that is not mould, to step to.
static func _grow(run, rng: Rng, size: int) -> Array:
	var soul: Vector2i = run.soul
	var seeds := []
	for k in Dodge.COLS * Dodge.ROWS:
		var d := Kit.reach(Kit.cell(k), soul)
		if d >= 2 and d <= 3:
			seeds.append(k)
	var order := [rng.pick(seeds)]
	var taken := {order[0]: true}
	while order.size() < size:
		var edge := []
		for k in order:
			for d in Kit.DIRS:
				var n: Vector2i = Kit.cell(k) + d
				var j := Dodge.index(n.x, n.y)
				if Dodge.in_box(n.x, n.y) and not taken.has(j) and not edge.has(j) and _open_after(j, taken):
					edge.append(j)
		if edge.is_empty():
			break
		var pick: int
		if rng.chance(TOWARD):
			pick = edge[0]
			for j in edge:
				if Kit.reach(Kit.cell(j), soul) < Kit.reach(Kit.cell(pick), soul):
					pick = j
		else:
			pick = rng.pick(edge)
		order.append(pick)
		taken[pick] = true
	return order


## Whether square `j` would still have a neighbour that is not mould (or a second one, so no square is ever a dead end).
static func _open_after(j: int, taken: Dictionary) -> bool:
	var free := 0
	for d in Kit.DIRS:
		var n: Vector2i = Kit.cell(j) + d
		if Dodge.in_box(n.x, n.y) and not taken.has(Dodge.index(n.x, n.y)):
			free += 1
	return free >= 2
