## Divide (the ooze's trump): it splits in two and the halves close in on you from either side, a square at a time, each turning
## toward where you are as it goes, the next square of each shown ahead. When they are two squares apart they meet and splash over
## three squares by three. Keep off the line they run along, and away from where they meet. A half next to you throws
## itself onto the square you stand on, and the squares beside you may be shut until a moment before. Fierce, four halves close in.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 280.0 # a half's square
const SPLASH_WARN_MS := 520.0
const SPLASH_MS := 300.0
const GAP_MS := 300.0
const FIERCE := 1.3
const PHASE_MS := 80.0 # a half's square shows this much longer than the least
const TRAP := 0.5 # how often a half on your square shuts the squares beside you first
const TRAP_MS := 260.0
const SHUT_GAP_MS := 60.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "halves": [], "due": 0.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var mem: Dictionary = run.mem
	var step := Kit.ms(run, STEP_MS, 240.0)
	var warn := Kit.warn(run, 0.0, 1) + PHASE_MS
	if mem.halves.is_empty():
		if t < mem.next:
			return
		mem.halves = _split(run, rng)
		mem.due = t + warn
	while not mem.halves.is_empty() and t >= mem.due - warn:
		var next := []
		for h in mem.halves:
			next.append(Kit.toward(h, run.soul))
		var close := false
		for i in next.size():
			for j in range(i + 1, next.size()):
				close = close or (Kit.reach(next[i], next[j]) <= 2 and Kit.reach(mem.halves[i], mem.halves[j]) <= 3)
		if close:
			_splash(run, t, mem, next, step)
			return
		for i in next.size():
			var c: Vector2i = next[i]
			if Kit.reach(c, run.soul) <= 1: # next to you: it throws itself onto your square
				c = run.soul
				next[i] = c
			var k := Dodge.index(c.x, c.y)
			var hit: float = mem.due
			if c == run.soul and rng.chance(TRAP):
				var late := t + Kit.warn(run, 0.0, 1) + TRAP_MS # it lands a moment later, and the squares beside you are lit till just before
				if Kit.shut(run, t, late, run.soul, [k], SHUT_GAP_MS, "goo"):
					hit = late
					mem.due = maxf(mem.due, late)
			Kit.land(run, t, hit, [k], step, "goo", {"at": k, "mark": "ball"})
		mem.halves = next
		mem.due += step


## The halves, from the walls on either side of you: along your row or your column, whichever leaves more room, both when fierce.
static func _split(run, rng: Rng) -> Array:
	var at: Vector2i = run.soul
	var room_x := mini(at.x, Dodge.COLS - 1 - at.x)
	var room_y := mini(at.y, Dodge.ROWS - 1 - at.y)
	var across := [room_x > room_y or (room_x == room_y and rng.chance(0.5))]
	if Kit.speed(run) >= FIERCE:
		across = [true, false]
	var halves := []
	for horizontal in across:
		if horizontal:
			halves.append(Vector2i(0, at.y))
			halves.append(Vector2i(Dodge.COLS - 1, at.y))
		else:
			halves.append(Vector2i(at.x, 0))
			halves.append(Vector2i(at.x, Dodge.ROWS - 1))
	return halves


## They meet: a splash over three squares by three where they are, a little later than the step they would have taken.
static func _splash(run, t: float, mem: Dictionary, next: Array, step: float) -> void:
	var sum := Vector2i.ZERO
	for c in next:
		sum += c
	var mid := Vector2i(sum.x / next.size(), sum.y / next.size())
	if Kit.reach(mid, run.soul) <= 1: # they meet on you
		mid = run.soul
	var hit := maxf(mem.due, t + Kit.warn(run, SPLASH_WARN_MS, 2))
	var hit_ms := Kit.ms(run, SPLASH_MS, 220.0)
	Kit.land(run, t, hit, Kit.square(mid, 1), hit_ms, "goo", {"at": Dodge.index(mid.x, mid.y), "mark": "ball"})
	mem.halves = []
	mem.next = hit + hit_ms + Kit.ms(run, GAP_MS, 250.0)
	print_verbose("divide: the halves meet at %s" % mid)
