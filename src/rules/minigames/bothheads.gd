## Both heads (the twinhead's game, docs/MONSTER_GAMES.md): you are its two heads, on one neck. One key moves both, mirrored: the
## left head goes the way you press, the right head the other way across (up and down are the same for both). A head that runs
## into a wall or the edge stays where it is while the other goes on, which is how you bring them to rest. Two lanterns burn on
## the floor: put one head on each (either way round) and the fire is carried: something done right, and a new floor is laid.
## A head that steps into a pit: a hit, and both are back where they began. Out of time: a hit too. The third miss ends it. A
## higher level has more walls and pits, a longer way home and less time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8800.0
const WALLS := [3, 4, 5, 6, 7]
const PITS := [1, 1, 1, 2, 2]
const WAY := [[3, 5], [4, 7], [5, 8], [6, 9], [7, 10]] # the fewest and most keys in the shortest way home, by level
const LAY_MS := [5200.0, 5000.0, 4800.0, 4600.0, 4400.0] # by level, divided by tempo()
const LAY_LEAST_MS := 3200.0
const DONE_MS := 400.0
const PIT_MS := 450.0
const MISSES := 3
const KEYS := {"up": Vector2i(0, -1), "right": Vector2i(1, 0), "down": Vector2i(0, 1), "left": Vector2i(-1, 0)}
static var _memo := {}


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 200.0, "a": Vector2i.ZERO, "b": Vector2i.ZERO, "start": [Vector2i.ZERO, Vector2i.ZERO],
		"homes": [], "pits": {}, "ends": 0.0, "done_at": -1e9, "pit_at": -1e9, "pit": Vector2i(-1, -1), "misses": 0, "layout": 0, "lid": 0}


static func lay_ms(run) -> float:
	return maxf(LAY_LEAST_MS, LAY_MS[run.level - 1] / run.tempo())


static func open_at(run, c: Vector2i) -> bool:
	return Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y))


## Where the two heads are after the key `d` from `a` and `b`: the first goes with it, the second mirrored across.
static func after(run, a: Vector2i, b: Vector2i, d: Vector2i) -> Array:
	var na: Vector2i = a + d
	var nb: Vector2i = b + Vector2i(-d.x, d.y)
	return [na if open_at(run, na) else a, nb if open_at(run, nb) else b]


static func home(homes: Array, a: Vector2i, b: Vector2i) -> bool:
	return a != b and homes.has(a) and homes.has(b)


const NAMES := ["up", "right", "down", "left"]
const MOVES := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


const MIRROR := [0, 3, 2, 1] # the move the second head makes for each of the first's (up, right, down, left)


## For each square and each of the four moves, the square it ends on (the same one when a wall or the edge is in the way).
static func _table(run) -> PackedInt32Array:
	var cells: int = Dodge.COLS * Dodge.ROWS
	var out := PackedInt32Array()
	out.resize(cells * 4)
	for k in cells:
		var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		for m in 4:
			var n: Vector2i = c + MOVES[m]
			out[k * 4 + m] = Dodge.index(n.x, n.y) if open_at(run, n) else k
	return out


## One search over where the two heads can be from `a`, `b`: {"home": the shortest way home as key names, never into a pit ([] when
## none), "pit": the shortest way into a pit ([] when none)}.
static func ways(run, a: Vector2i, b: Vector2i) -> Dictionary:
	var mem: Dictionary = run.mem
	var cells: int = Dodge.COLS * Dodge.ROWS
	var nxt: PackedInt32Array = _table(run)
	var h0: int = Dodge.index(mem.homes[0].x, mem.homes[0].y)
	var h1: int = Dodge.index(mem.homes[1].x, mem.homes[1].y)
	var par := PackedInt32Array()
	par.resize(cells * cells)
	par.fill(-2)
	var how := PackedInt32Array()
	how.resize(cells * cells)
	var start: int = Dodge.index(a.x, a.y) * cells + Dodge.index(b.x, b.y)
	par[start] = -1
	var queue := PackedInt32Array([start])
	var head := 0
	var home_at := -1
	var pit_from := -1
	var pit_move := -1
	while head < queue.size() and (home_at < 0 or pit_from < 0):
		var s: int = queue[head]
		head += 1
		var ca: int = s / cells
		var cb: int = s % cells
		for m in 4:
			var ka: int = nxt[ca * 4 + m]
			var kb: int = nxt[cb * 4 + MIRROR[m]]
			if mem.pits.has(ka) or mem.pits.has(kb):
				if pit_from < 0:
					pit_from = s
					pit_move = m
				continue
			var n: int = ka * cells + kb
			if par[n] != -2:
				continue
			par[n] = s
			how[n] = m
			queue.append(n)
			if home_at < 0 and ka != kb and ((ka == h0 and kb == h1) or (ka == h1 and kb == h0)):
				home_at = n
	var out := {"home": [], "pit": []}
	if home_at >= 0:
		var n: int = home_at
		while par[n] >= 0:
			out.home.push_front(NAMES[how[n]])
			n = par[n]
	if pit_from >= 0:
		var n: int = pit_from
		out.pit.append(NAMES[pit_move])
		while par[n] >= 0:
			out.pit.push_front(NAMES[how[n]])
			n = par[n]
	return out


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	var lo: int = WAY[run.level - 1][0]
	var hi: int = WAY[run.level - 1][1]
	for tries in 120:
		run.blocked = {}
		for i in WALLS[run.level - 1]:
			run.blocked[Dodge.index(rng.int_range(0, 6), rng.int_range(0, 6))] = true
		mem.pits = {}
		while mem.pits.size() < PITS[run.level - 1]:
			var p := Vector2i(rng.int_range(0, 6), rng.int_range(0, 6))
			if open_at(run, p):
				mem.pits[Dodge.index(p.x, p.y)] = true
		var cells := []
		for k in 4:
			var c := Vector2i(rng.int_range(0, 6), rng.int_range(0, 6))
			if open_at(run, c) and not mem.pits.has(Dodge.index(c.x, c.y)) and not cells.has(c):
				cells.append(c)
		if cells.size() < 4:
			continue
		var a: Vector2i = cells[0]
		var b: Vector2i = cells[1]
		mem.homes = [cells[2], cells[3]]
		if a == b or home(mem.homes, a, b):
			continue
		var w := ways(run, a, b)
		if w.home.size() < lo or w.home.size() > hi or w.pit.is_empty():
			continue
		mem.a = a
		mem.b = b
		mem.start = [a, b]
		break
	mem.layout = int(mem.layout) + 1
	mem.lid = hash([mem.homes, mem.pits.keys(), run.blocked.keys()])
	mem.ends = t + lay_ms(run)
	mem.phase = "play"


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		mem.misses = int(mem.misses) + 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t)
	match mem.phase:
		"rest":
			if t < mem.next:
				return
			if t + lay_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"play":
			if t >= mem.ends:
				mem.misses = int(mem.misses) + 1
				mem.pit_at = t
				mem.pit = Vector2i(-1, -1)
				run.hurt(t, events)
				mem.phase = "rest"
				mem.next = t + DONE_MS
				if mem.misses >= MISSES:
					run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or (d.x == 0 and d.y == 0):
		return true
	var r := after(run, mem.a, mem.b, d)
	if r[0] == mem.a and r[1] == mem.b:
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.a = r[0]
	mem.b = r[1]
	for head in r:
		if mem.pits.has(Dodge.index(head.x, head.y)):
			mem.pit = head
			mem.pit_at = t
			mem.owed = true # the hit lands with the next update
			mem.a = mem.start[0]
			mem.b = mem.start[1]
			return true
	if home(mem.homes, mem.a, mem.b):
		mem.done_at = t
		mem.phase = "rest"
		mem.next = t + DONE_MS
		run.win(null, 2, "good")
	return true
