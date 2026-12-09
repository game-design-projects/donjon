## Divide (the ooze's trump): it splits in two and the halves close in on the square you stand on, one from each wall, a square
## at a time, the next few squares of each shown ahead. Where they meet they splash over three squares by three. Get off the
## line they run along, and off where they meet. Fierce, it splits again the other way and four halves close in.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 300.0 # a half's square
const SHOWS := 3 # squares of its way shown ahead
const SPLASH_WARN_MS := 620.0
const SPLASH_MS := 300.0
const GAP_MS := 450.0
const FIERCE := 1.3


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	if t < run.mem.next:
		return
	var step := Kit.ms(run, STEP_MS, 240.0)
	var shows := maxf(SHOWS * step, Kit.warn(run, 0.0, 1))
	var at: Vector2i = run.soul
	var across := _axes(at, rng, Kit.speed(run) >= FIERCE)
	var longest := 0
	for horizontal in across:
		longest = maxi(longest, maxi(_length(at, horizontal, -1), _length(at, horizontal, 1)))
	var meet := t + shows + longest * step
	for horizontal in across:
		for side in [-1, 1]:
			var dir := Vector2i(side, 0) if horizontal else Vector2i(0, side)
			var n := _length(at, horizontal, side)
			for i in n: # the half's i-th square, counting in from the wall it came from
				var c := at + dir * (n - i)
				var k := Dodge.index(c.x, c.y)
				var hit := meet - (n - i) * step
				Kit.later(run, hit - shows, hit, [k], step, "goo", {"at": k, "mark": "ball"})
	var warn := Kit.warn(run, SPLASH_WARN_MS, 2) # out of a 3x3 from its middle is two steps
	var k0 := Dodge.index(at.x, at.y)
	Kit.later(run, meet - warn, meet, Kit.square(at, 1), Kit.ms(run, SPLASH_MS, 220.0), "goo", {"at": k0, "mark": "ball"})
	Kit.flush(run, t)
	run.mem.next = meet + Kit.ms(run, SPLASH_MS, 220.0) + Kit.ms(run, GAP_MS, 250.0)
	print_verbose("divide: halves close on %s, %s, meet at %.0f" % [at, "both ways" if across.size() > 1 else ("along the row" if across[0] else "down the column"), meet])


## Which way the halves run: along the row (true) or down the column, whichever leaves more room on both sides of you; both
## when fierce.
static func _axes(at: Vector2i, rng: Rng, both: bool) -> Array:
	if both:
		return [true, false]
	var room_x := mini(at.x, Dodge.COLS - 1 - at.x)
	var room_y := mini(at.y, Dodge.ROWS - 1 - at.y)
	if room_x == room_y:
		return [rng.chance(0.5)]
	return [room_x > room_y]


## How many squares lie between the wall on `side` (-1 or 1) and you, along the row or the column.
static func _length(at: Vector2i, horizontal: bool, side: int) -> int:
	var c := at.x if horizontal else at.y
	var size := Dodge.COLS if horizontal else Dodge.ROWS
	return c if side < 0 else size - 1 - c
