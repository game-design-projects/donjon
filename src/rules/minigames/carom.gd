## Carom (the boulder's third): a stone rests in the box, and a boulder rolls in from a wall and strikes it. The stone rolls off
## at a right angle, toward you, and its path shows as a thin line from the start. The boulder's lane is not the danger, the
## stone's is: step out of its line, not out of the boulder's. Fierce, two stones at once.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const CELL_MS := 210.0 # a square of rolling
const SHOWS := 2.4 # squares of a roll shown ahead
const GAP_MS := 300.0
const CHAIN := 4.0 # squares of rolling before the next one starts
const FIERCE := 1.3


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var step := Kit.ms(run, CELL_MS, 150.0)
	var lead := maxf(SHOWS * step, Kit.warn(run, 0.0, 1))
	var end := t
	var used := {}
	for n in (2 if Kit.speed(run) >= FIERCE else 1):
		var plan := _plan(run, rng, used)
		if plan.is_empty():
			continue
		end = maxf(end, _roll(run, t, step, lead, plan))
	Kit.flush(run, t)
	run.mem.next = t + lead + CHAIN * step + Kit.ms(run, GAP_MS, 150.0) # the next one starts while this one is still rolling


## Where the stone rests, which way the boulder comes from and which way the stone goes: the stone rests two squares or more from
## your row (or column), and rolls toward it. {} if there is no such place.
static func _plan(run, rng: Rng, used: Dictionary) -> Dictionary:
	var soul: Vector2i = run.soul
	var horizontal := rng.chance(0.5) # the boulder rolls along a row, the stone along a column
	var options := []
	for lane in (Dodge.ROWS if horizontal else Dodge.COLS):
		var gap := lane - (soul.y if horizontal else soul.x)
		if absi(gap) >= 2 and not used.has(lane):
			options.append(lane)
	if options.is_empty():
		return {}
	var lane: int = rng.pick(options)
	var gap := (soul.y if horizontal else soul.x) - lane
	used[lane] = true
	var stone := Vector2i(soul.x, lane) if horizontal else Vector2i(lane, soul.y)
	var out := Vector2i(0, signi(gap)) if horizontal else Vector2i(signi(gap), 0)
	var from_low := rng.chance(0.5)
	var came := Vector2i(1, 0) if horizontal else Vector2i(0, 1)
	if not from_low:
		came = -came
	return {"stone": stone, "out": out, "came": came}


## The boulder's squares up to the stone, then the stone's on to the wall; returns when the last lands.
static func _roll(run, t: float, step: float, lead: float, plan: Dictionary) -> float:
	var stone: Vector2i = plan.stone
	var came: Vector2i = plan.came
	var out: Vector2i = plan.out
	var ways := []
	var c := stone - came
	while Dodge.in_box(c.x, c.y): # from the wall to the stone's neighbour
		ways.append(c)
		c -= came
	ways.reverse()
	ways.append(stone)
	var first := t + lead
	var hit := first
	for p in ways:
		var k := Dodge.index(p.x, p.y)
		Kit.later(run, hit - lead, hit, [k], step, "rock", {"at": k, "mark": "rock", "shows": lead})
		hit += step
	var strike := hit - step # when the boulder reaches the stone
	var path := []
	c = stone + out
	while Dodge.in_box(c.x, c.y):
		path.append(c)
		c += out
	for p in path:
		var k := Dodge.index(p.x, p.y)
		Kit.later(run, hit - lead, hit, [k], step, "rock", {"at": k, "mark": "rock", "shows": lead})
		hit += step
	var ks := Dodge.index(stone.x, stone.y)
	# the stone at rest until it is struck, and the path it will take as a thin line
	run.add_hazard(t, [], 0.0, strike - t, "rock", {"at": ks, "mark": "rock", "mark_warn": true})
	if not path.is_empty():
		var cells := path.map(func(p): return Dodge.index(p.x, p.y))
		Kit.land(run, t, strike, cells, 0.0, "rock", {"line": true, "demo": true, "dir": out})
	return hit
