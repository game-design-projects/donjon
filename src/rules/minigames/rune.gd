## Rune (the golem's game, docs/MONSTER_GAMES.md): a glyph is cut in the stone and you are to walk it, from the square you stand
## on to its end, line by line. Only the line you are on shows, glowing, and the squares you have walked; the next line lights as
## you reach the corner. Step along it (and back along it, if you like); step anywhere else and the rune bites (a hit) and you are
## back where the line began. A line that has glowed too long without you reaching its end goes dark (a hit, the same). The end of
## the glyph: something done right, and the golem cuts another. The third bite ends it. A higher level has longer glyphs and
## less time for each line.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const CELLS := [8, 10, 12, 14, 16] # squares of the glyph, by level
const STROKE_MS := [2600.0, 2400.0, 2200.0, 2000.0, 1900.0] # each line may glow this long, by level, divided by tempo()
const STROKE_LEAST_MS := 1200.0
const DONE_MS := 400.0
const BITES := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	print_verbose("rune: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "glyph": [], "ends": [], "i": 0, "lit_at": run.t0, "bites": 0, "bite_at": -1e9,
		"bit": Vector2i(-1, -1), "done_at": -1e9, "pending": false, "owed": false}
	_cut(run, run.t0)


static func stroke_ms(run) -> float:
	return maxf(STROKE_LEAST_MS, STROKE_MS[run.level - 1] / run.tempo())


## A glyph: lines of two to four squares, turning a corner at the end of each, none touching what came before.
static func _cut(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = CELLS[run.level - 1]
	for tries in 200:
		var path := [Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))]
		var horizontal: bool = mem.rng.chance(0.5)
		var ok := true
		while path.size() < n and ok:
			var len: int = mem.rng.int_range(2, 4)
			var sign: int = 1 if mem.rng.chance(0.5) else -1
			var d: Vector2i = Vector2i(sign, 0) if horizontal else Vector2i(0, sign)
			var added := 0
			for k in len:
				if path.size() >= n:
					break
				var c: Vector2i = path.back() + d
				if not Dodge.in_box(c.x, c.y) or path.has(c) or _touches(path, c):
					break
				path.append(c)
				added += 1
			if added == 0:
				ok = false
			horizontal = not horizontal
		if ok and path.size() == n:
			print_verbose("rune: a glyph of %d squares from %s" % [path.size(), path[0]])
			mem.glyph = path
			mem.ends = _ends(path)
			mem.i = 0
			mem.lit_at = t
			mem.pending = false
			run.soul = path[0]
			return


## Whether `c` lies against a square of `path` other than the last (which it follows).
static func _touches(path: Array, c: Vector2i) -> bool:
	for k in path.size() - 1:
		if absi(path[k].x - c.x) + absi(path[k].y - c.y) == 1:
			return true
	return false


## The index of the square each line of the glyph ends on (the corners, and the last square).
static func _ends(path: Array) -> Array:
	var out := []
	for k in range(1, path.size() - 1):
		if path[k + 1] - path[k] != path[k] - path[k - 1]:
			out.append(k)
	out.append(path.size() - 1)
	return out


## The line being walked: the index of its first square and of its last.
static func line(run) -> Array:
	var mem: Dictionary = run.mem
	var from := 0
	for e in mem.ends:
		if int(mem.i) < int(e):
			return [from, e]
		from = e
	return [from, mem.glyph.size() - 1]


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_cut(run, t)
		return
	if t - float(mem.lit_at) >= stroke_ms(run):
		_bite(run, t, Vector2i(-1, -1), events)


## The rune bites: you are back where the line began.
static func _bite(run, t: float, at: Vector2i, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.bite_at = t
	mem.bit = at
	mem.bites += 1
	mem.i = line(run)[0]
	mem.lit_at = t
	run.soul = mem.glyph[mem.i]
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a key's bite lands with the next update
	if mem.bites >= BITES:
		run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.glyph.is_empty() or mem.pending:
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	var i: int = mem.i
	if i + 1 < mem.glyph.size() and mem.glyph[i + 1] == to:
		var before: Array = line(run)
		mem.i = i + 1
		run.soul = to
		if line(run) != before:
			mem.lit_at = t # the next line lights
			run.tell({"type": "sound", "name": "tick"})
		if mem.i == mem.glyph.size() - 1:
			mem.pending = true
			mem.done_at = t
			run.win(null, 4, "good")
	elif i > 0 and mem.glyph[i - 1] == to:
		mem.i = i - 1
		run.soul = to
	else:
		_bite(run, t, to)
	return true
