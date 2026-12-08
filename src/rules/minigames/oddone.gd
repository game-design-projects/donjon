## Odd one (a mini-game, docs/MONSTER_GAMES.md): shapes stand about the box, all alike but one, which is smaller, or turned, or has
## a notch bitten out of it. Walk onto the odd one: something done right, and the next set stands. Walk onto any other: it
## pops, and that is a hit. Not found in time: a hit too, and a fresh set. The third hit ends it. A higher level has more shapes
## and the odd one differs less.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const COUNT := [4, 5, 6, 7, 8] # shapes, by level
const TIME_MS := [3600.0, 3400.0, 3200.0, 3000.0, 2800.0] # to find it, by level, divided by tempo()
const TIME_LEAST_MS := 1800.0
const SMALLER := [0.55, 0.62, 0.7, 0.78, 0.84] # the odd one's size against the others', when it is the smaller
const TURNED := [60.0, 60.0, 60.0, 40.0, 25.0] # degrees the odd one is turned, when it is
const BITTEN := [0.45, 0.4, 0.33, 0.27, 0.22] # the notch's size against the shape's, when there is one
const MODES := [["size"], ["size", "notch"], ["size", "turn", "notch"], ["size", "turn", "notch"], ["size", "turn", "notch"]]
const SIDES := [3, 4, 5] # what the shapes of a set may be
const WON_MS := 450.0 # the odd one shines this long, then the next set stands
const MISSES := 3
const SPOTS := [Vector2i(1, 1), Vector2i(3, 1), Vector2i(5, 1), Vector2i(1, 3), Vector2i(3, 3), Vector2i(5, 3), Vector2i(1, 5), Vector2i(3, 5), Vector2i(5, 5)]
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 3)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "shapes": [], "odd": -1, "look": {}, "lay_at": run.t0, "won_at": -1e9, "won": false,
		"pop_cell": -1, "pop_at": -1e9, "missed_at": -1e9, "misses": 0}
	_lay(run, run.t0)


static func time_ms(run) -> float:
	return maxf(TIME_LEAST_MS, TIME_MS[run.level - 1] / run.tempo())


## A new set: shapes on the spots (never the one you stand on), one of them odd.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var spots := []
	for s in SPOTS:
		if s != run.soul:
			spots.append(Dodge.index(s.x, s.y))
	mem.rng.shuffle(spots)
	mem.shapes = spots.slice(0, COUNT[run.level - 1])
	mem.odd = mem.shapes[0]
	mem.shapes.sort()
	var modes: Array = MODES[run.level - 1]
	var mode: String = modes[mem.rng.int_range(0, modes.size() - 1)]
	var sides: int = SIDES[mem.rng.int_range(0, SIDES.size() - 1)]
	mem.look = {"sides": sides, "mode": mode, "size": SMALLER[run.level - 1], "turn": TURNED[run.level - 1], "notch": BITTEN[run.level - 1],
		"bite": mem.rng.int_range(0, sides - 1)}
	mem.lay_at = t
	mem.won = false
	print_verbose("oddone: level %d, %d shapes of %d sides, the odd one %s" % [run.level, mem.shapes.size(), sides, mode])


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.won:
		if t - float(mem.won_at) >= WON_MS:
			_lay(run, t)
		return
	if t - float(mem.lay_at) >= time_ms(run):
		_miss(run, t, events)
		mem.missed_at = t
		if mem.misses < MISSES:
			_lay(run, t)


## A hit from the set's own rule; the third ends it.
static func _miss(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.misses += 1
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true
	if mem.misses >= MISSES:
		run.finish(t)
		mem.won = true # nothing more is laid
		mem.won_at = 1e12


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	var to: Vector2i = run.soul + d
	if not mem.has("shapes") or mem.won or not Dodge.in_box(to.x, to.y):
		return false
	var k := Dodge.index(to.x, to.y)
	if not mem.shapes.has(k):
		return false
	if k == mem.odd:
		mem.won = true
		mem.won_at = t
		run.win(null, 3, "good")
	else:
		mem.shapes.erase(k)
		mem.pop_cell = k
		mem.pop_at = t
		_miss(run, t)
		run.tell({"type": "sound", "name": "bump"})
	return false
