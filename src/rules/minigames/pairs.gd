## Pairs (the pickpocket's game, docs/MONSTER_GAMES.md): the things it stole lie face down on the floor, a square apart (you walk
## the lanes between). Step onto one and it turns over; step onto a second: the same shape, and both are yours (something done
## right); different, and they lie face up a moment and turn back (the next one you step onto turns them back at once). Turn
## over more pairs that don't match than there are pairs to find and the pickpocket snatches the lot and runs (a hit): another
## set is laid out, and the third time ends it. A higher level has more things, up to six pairs.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")
const Shapes = preload("res://src/view/mini_shapes.gd")

const LASTS_MS := 9000.0
const SPOTS := [
	[Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(1, 4), Vector2i(3, 4), Vector2i(5, 4)],
	[Vector2i(1, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(1, 4), Vector2i(3, 4), Vector2i(5, 4)],
	[Vector2i(0, 2), Vector2i(2, 2), Vector2i(4, 2), Vector2i(6, 2), Vector2i(0, 4), Vector2i(2, 4), Vector2i(4, 4), Vector2i(6, 4)],
	[Vector2i(2, 1), Vector2i(4, 1), Vector2i(6, 1), Vector2i(0, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(6, 3), Vector2i(0, 5), Vector2i(2, 5), Vector2i(4, 5)],
	[Vector2i(0, 1), Vector2i(2, 1), Vector2i(4, 1), Vector2i(6, 1), Vector2i(0, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(6, 3), Vector2i(0, 5), Vector2i(2, 5), Vector2i(4, 5), Vector2i(6, 5)],
]
const BACK_MS := [900.0, 800.0, 700.0, 620.0, 550.0] # an unmatched pair lies face up this long, by level, divided by tempo()
const BACK_LEAST_MS := 380.0
const REST_MS := 700.0 # a set done shines this long
const SNATCHED_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 6)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "tiles": [], "open": [], "seen": {}, "misses": 0, "snatched": 0, "mismatch_at": -1e9,
		"done_at": -1e9, "snatch_at": -1e9, "rest_until": -1e9, "pending": false, "pairs": 0}
	_deal(run)


static func allowed(run) -> int:
	return SPOTS[run.level - 1].size() / 2


static func back_ms(run) -> float:
	return maxf(BACK_LEAST_MS, BACK_MS[run.level - 1] / run.tempo())


static func _deal(run) -> void:
	var mem: Dictionary = run.mem
	var spots: Array = SPOTS[run.level - 1]
	var n: int = spots.size() / 2
	var shapes := []
	for s in Shapes.COUNT:
		shapes.append(s)
	mem.rng.shuffle(shapes)
	var faces := []
	for i in n:
		faces.append(shapes[i])
		faces.append(shapes[i])
	mem.rng.shuffle(faces)
	mem.tiles = []
	for i in spots.size():
		mem.tiles.append({"at": spots[i], "shape": faces[i], "state": 0, "up_at": -1e9})
	mem.open = []
	mem.seen = {}
	mem.misses = 0
	mem.pairs = 0
	mem.pending = false


static func tile_at(mem: Dictionary, c: Vector2i) -> int:
	for i in mem.tiles.size():
		if mem.tiles[i].at == c:
			return i
	return -1


static func _close(mem: Dictionary) -> void:
	for j in mem.open:
		if mem.tiles[j].state == 1:
			mem.tiles[j].state = 0
	mem.open = []


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t >= mem.rest_until:
			_deal(run)
		return
	if mem.open.size() == 2 and t >= float(mem.mismatch_at) + back_ms(run):
		_close(mem)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("tiles") or mem.pending:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		return true
	var i := tile_at(mem, to)
	if i >= 0 and mem.tiles[i].state == 0:
		_turn(run, t, i)
	run.move(d.x, d.y, t)
	return true


static func _turn(run, t: float, i: int) -> void:
	var mem: Dictionary = run.mem
	if mem.open.size() == 2:
		_close(mem) # the pair that did not match goes back as you reach for the next
	var tile: Dictionary = mem.tiles[i]
	tile.state = 1
	tile.up_at = t
	mem.seen[i] = tile.shape
	mem.open.append(i)
	run.tell({"type": "sound", "name": "tick"})
	if mem.open.size() < 2:
		return
	var a: Dictionary = mem.tiles[mem.open[0]]
	if a.shape == tile.shape:
		a.state = 2
		tile.state = 2
		a.found_at = t
		tile.found_at = t
		mem.open = []
		mem.pairs += 1
		run.win(null, 3, "good")
		var all := true
		for other in mem.tiles:
			all = all and other.state == 2
		if all:
			mem.done_at = t
			mem.pending = true
			mem.rest_until = t + REST_MS
	else:
		mem.mismatch_at = t
		mem.misses += 1
		if mem.misses > allowed(run):
			mem.snatch_at = t
			mem.owed = true
			mem.snatched += 1
			mem.pending = true
			mem.rest_until = t + REST_MS
			if mem.snatched >= SNATCHED_MOST:
				run.finish(t, REST_MS)
