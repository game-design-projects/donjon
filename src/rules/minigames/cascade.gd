## Cascade (the rock's trump): stones fall one after another in a chain that winds across the box from an edge, heading your way.
## The cracks in the ceiling show the next few squares of the chain before the stones come down there, and a stone lies a moment
## where it fell. Step off the path, to the side. When it presses, two chains fall at once from opposite edges.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LINK_MS := 150.0 # from one stone to the next
const SHOWS := 4 # links of the chain that show ahead of where it falls
const STAYS_MS := 420.0
const LENGTH := 6
const AIM := 0.6 # once it has passed where you stood, how often a link still heads your way
const GAP_MS := 150.0 # after a chain, before the next one starts
const FIERCE := 1.35
const HOLD_GAP_MS := Vector2(95.0, 140.0) # how long before the stone that falls on you lands the squares round it clear (Kit.hold)


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var link := Kit.ms(run, LINK_MS, 90.0)
	var shows := maxf(SHOWS * link, Kit.warn(run, 0.0, 1))
	var chains := 2 if Kit.speed(run) >= FIERCE else 1
	var first_side := rng.int_range(0, 3)
	var taken := {}
	var longest := 0
	for c in chains:
		var side: int = first_side if c == 0 else [1, 0, 3, 2][first_side]
		var path := _path(run, rng, side, taken)
		longest = maxi(longest, path.size())
		var start := t + shows
		for i in path.size():
			var p: Vector2i = path[i]
			var k := Dodge.index(p.x, p.y)
			var hit := start + i * link
			Kit.later(run, hit - shows, hit, [k], STAYS_MS, "crack", {"at": k, "mark": "rock"})
			if p == run.soul:
				var gap := Kit.squeeze_gap(run, HOLD_GAP_MS.x + (HOLD_GAP_MS.y - HOLD_GAP_MS.x) * rng.real())
				Kit.hold(run, t, [k], hit - gap, "crack", 160.0)
	Kit.flush(run, t)
	run.mem.next = t + shows + longest * link + Kit.ms(run, GAP_MS, 250.0)


## A winding chain from edge `side` (0 top, 1 bottom, 2 left, 3 right) that heads for the soul, then winds on, never crossing
## itself or a square in `taken` (another chain's), which it adds its own squares to.
static func _path(run, rng: Rng, side: int, taken: Dictionary) -> Array:
	var p: Vector2i
	var spot: int = clampi((run.soul.x if side < 2 else run.soul.y) + rng.int_range(-2, 2), 0, 6) # it sets off from about level with you
	match side:
		0: p = Vector2i(spot, 0)
		1: p = Vector2i(spot, Dodge.ROWS - 1)
		2: p = Vector2i(0, spot)
		_: p = Vector2i(Dodge.COLS - 1, spot)
	var path := []
	var reached := false # it heads straight for where you stand, then winds on
	for i in LENGTH:
		if not Dodge.in_box(p.x, p.y) or taken.has(p):
			break
		path.append(p)
		taken[p] = true
		var options := []
		for d in Kit.DIRS:
			var n: Vector2i = p + d
			if Dodge.in_box(n.x, n.y) and not taken.has(n) and _free_round(n, p, taken):
				options.append(n)
		if options.is_empty():
			break
		var far := absi(p.x - run.soul.x) + absi(p.y - run.soul.y)
		var closer := options.filter(func(n): return absi(n.x - run.soul.x) + absi(n.y - run.soul.y) < far)
		if p == run.soul:
			reached = true
		p = rng.pick(closer) if not closer.is_empty() and (not reached or rng.chance(AIM)) else rng.pick(options)
	return path


## A chain only moves on to a square none of whose other neighbours it has already fallen on, so it never curls round a square
## and shuts it in.
static func _free_round(n: Vector2i, from: Vector2i, taken: Dictionary) -> bool:
	for d in Kit.DIRS:
		var m: Vector2i = n + d
		if m != from and taken.has(m):
			return false
	return true
