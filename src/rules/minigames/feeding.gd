## Feeding time (the brood mother's third): a morsel drops somewhere near you and the babies dash at it down its row and its
## column, from three sides, one after another, then crowd round it. The lanes show as wires from the start; stand in none of
## them, and not near the food, where they all end.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_MS := 560.0 # from the food dropping to the first baby setting off
const DASH_MS := 70.0 # a square of a dash
const GAP_MS := 260.0 # from one baby to the next
const HIT_MS := 150.0
const FEAST_MS := 280.0 # the crowd round the food
const REST_MS := 380.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var beside: Vector2i = rng.pick(Kit.DIRS) # it lands right next to you
	var food := Vector2i(clampi(run.soul.x + beside.x, 1, Dodge.COLS - 2), clampi(run.soul.y + beside.y, 1, Dodge.ROWS - 2))
	var lead := Kit.warn(run, LEAD_MS, 2)
	var dash := Kit.ms(run, DASH_MS, 50.0)
	var gap := Kit.ms(run, GAP_MS, 190.0)
	var sides: Array = Kit.DIRS.duplicate()
	rng.shuffle(sides)
	var last := 0.0
	for i in 3:
		var from: Vector2i = sides[i] # the side the baby comes in from
		var lane: Array = Kit.ray(food, from)
		lane.reverse() # edge first, the food last
		var start := t + lead + i * gap
		for j in lane.size():
			var c: Vector2i = lane[j]
			var k := Dodge.index(c.x, c.y)
			Kit.land(run, t, start + j * dash, [k], HIT_MS, "bolt", {"at": k, "mark": "ball", "line": true, "dir": -from})
			last = maxf(last, start + j * dash)
	var feast := last + 120.0
	var k_food := Dodge.index(food.x, food.y)
	Kit.land(run, t, feast, Kit.square(food, 1), FEAST_MS, "blast", {"at": k_food, "mark": "drop", "mark_warn": true})
	run.mem.next = feast + FEAST_MS + Kit.ms(run, REST_MS, 280.0)
