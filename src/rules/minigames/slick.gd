## Slick (the ooze's third): a few strips of the floor are shiny. Step onto one and you glide on, in the way you were going,
## until you are off it. The strips are redrawn every few seconds, and drops fall on the square you stand on, so there is no
## staying put on a strip.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const PATCH_MS := 2200.0 # how long a set of strips stays
const STRIPS := 2
const LENGTH := 3
const DROP_MS := 1150.0 # between drops
const DROP_WARN_MS := 640.0
const DROP_HIT_MS := 260.0
const TRAP := 0.85 # how many drops shut the squares beside you first
const TRAP_MS := 260.0
const SHUT_GAP_MS := 60.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"slick": {}, "until": -1.0, "drop": run.t0 + 700.0, "now": run.t0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var mem: Dictionary = run.mem
	mem.now = t
	if t >= mem.until:
		_strips(run, t, rng)
	if t >= mem.drop:
		mem.drop = t + Kit.ms(run, DROP_MS, 600.0)
		var at: Vector2i = run.soul
		var warn := Kit.warn(run, DROP_WARN_MS, 1)
		var k := Dodge.index(at.x, at.y)
		var hit := t + warn
		if rng.chance(TRAP): # the squares beside you are lit until a moment before the drop, and the way off may be a glide
			var late := t + Kit.warn(run, 0.0, 1) + TRAP_MS
			if Kit.shut(run, t, late, at, [k], SHUT_GAP_MS, "goo"):
				hit = late
		Kit.land(run, t, hit, [k], DROP_HIT_MS, "goo", {"at": k})


## New strips: each a straight run of squares, drawn as shiny for as long as it lasts.
static func _strips(run, t: float, rng: Rng) -> void:
	var slick := {}
	for s in STRIPS:
		var along := Vector2i(1, 0) if rng.chance(0.5) else Vector2i(0, 1)
		var from := Vector2i(rng.int_range(0, Dodge.COLS - 1), rng.int_range(0, Dodge.ROWS - 1))
		for i in LENGTH:
			var c := from + along * i
			if Dodge.in_box(c.x, c.y):
				slick[Dodge.index(c.x, c.y)] = true
	run.mem.slick = slick
	run.mem.until = t + Kit.ms(run, PATCH_MS, 1200.0)
	for k in slick:
		run.add_hazard(t, [], 0.0, run.mem.until - t, "slick", {"at": k, "mark": "slick", "mark_warn": true})
	print_verbose("slick: %d shiny squares until %.0f" % [slick.size(), run.mem.until])


## A step onto a shiny square glides on in the same direction while the square you are on is shiny, and stops on the first
## square that is not, or at the wall.
static func key(run, d: Vector2i, t) -> bool:
	var slick: Dictionary = run.mem.get("slick", {})
	var c: Vector2i = run.soul + d
	if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)) or not slick.has(Dodge.index(c.x, c.y)):
		return false
	var end := c
	while slick.has(Dodge.index(end.x, end.y)):
		var n := end + d
		if not Dodge.in_box(n.x, n.y) or run.blocked.has(Dodge.index(n.x, n.y)):
			break
		end = n
	if t >= 0.0:
		run._close_call(Dodge.index(run.soul.x, run.soul.y), Dodge.index(end.x, end.y), t)
	run.soul = end
	return true
