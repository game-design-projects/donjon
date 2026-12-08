## Assemble (the golem's trump, docs/MONSTER_GAMES.md): the golem lies in pieces. Its body is a skeleton of marks on the floor
## (a head, a torso, two arms, legs), each mark the outline of the part that belongs there, and its parts lie scattered about
## the box, each a different shape. Step onto a part to pick it up and carry it (one at a time) to the mark of its shape: it
## fits and stays. Carried onto the wrong empty mark it is thrown back where it lay (a hit). All in place: something done right,
## and the golem is in pieces again. A higher level has more parts. The third part thrown back ends it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const PARTS := [2, 2, 3, 4, 5]
const SLOTS := [Vector2i(3, 1), Vector2i(1, 3), Vector2i(3, 3), Vector2i(5, 3), Vector2i(3, 5)] # head, arm, torso, arm, legs
const SHAPES := ["circle", "tri", "square", "bar", "cross"] # what belongs at each
const NEAR := [[2, 5], [2, 5], [2, 5], [2, 5], [2, 5]] # how far a part lies from its place, by level (squares, Manhattan)
const DONE_MS := 450.0
const THROWN := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	print_verbose("assemble: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "slots": [], "parts": [], "home": [], "placed": [], "carry": -1, "thrown": 0, "throw_at": -1e9,
		"placed_at": -1e9, "put": Vector2i(-1, -1), "done_at": -1e9, "pending": false, "owed": false, "charged": false}
	_lay(run)


## The pieces laid out: the marks of some of the body's parts (as many as the level asks), and each part somewhere not on a mark.
static func _lay(run) -> void:
	var mem: Dictionary = run.mem
	var n: int = PARTS[run.level - 1]
	for tries in 100:
		var order := []
		for i in SLOTS.size():
			order.append(i)
		order = mem.rng.shuffle(order)
		var slots: Array = order.slice(0, n)
		var parts := []
		var ok := true
		for s in slots:
			var found := false
			for k in 40:
				var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
				var d: int = absi(c.x - SLOTS[s].x) + absi(c.y - SLOTS[s].y)
				if d >= NEAR[run.level - 1][0] and d <= NEAR[run.level - 1][1] and not SLOTS.has(c) and not parts.has(c) and c != run.soul:
					parts.append(c)
					found = true
					break
			if not found:
				ok = false
				break
		if ok:
			mem.slots = slots
			mem.parts = parts
			mem.home = parts.duplicate()
			mem.placed = []
			for s in slots:
				mem.placed.append(false)
			mem.carry = -1
			mem.pending = false
			return


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending and t - float(mem.done_at) >= DONE_MS:
		_lay(run)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs and mem.thrown == 0:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


## Which of the laid-out parts has a mark at `c` (its index among them), or -1: the empty mark there.
static func mark_at(run, c: Vector2i) -> int:
	for i in run.mem.slots.size():
		if SLOTS[run.mem.slots[i]] == c and not run.mem.placed[i]:
			return i
	return -1


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.slots.is_empty() or mem.pending:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	if mem.carry < 0:
		var i: int = mem.parts.find(to)
		if i >= 0 and not mem.placed[i]:
			mem.carry = i
			mem.parts[i] = Vector2i(-1, -1)
			run.tell({"type": "sound", "name": "tick"})
		return true
	var m := mark_at(run, to)
	if m < 0:
		return true
	if m == mem.carry:
		mem.placed[m] = true
		mem.parts[m] = to
		mem.carry = -1
		mem.placed_at = t
		mem.put = to
		run.tell({"type": "sound", "name": "hit"})
		if mem.placed.all(func(x): return x):
			mem.pending = true
			mem.done_at = t
			run.win(null, 3, "good")
	else:
		mem.parts[mem.carry] = mem.home[mem.carry]
		mem.carry = -1
		mem.thrown += 1
		mem.throw_at = t
		mem.put = to
		mem.owed = true # the hit lands with the next update
		if mem.thrown >= THROWN:
			run.finish(t)
	return true
