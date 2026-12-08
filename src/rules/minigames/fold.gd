## Fold (the crusher's trump, docs/MONSTER_GAMES.md): the press has a sheet in it, five squares by five, with marks (filled dots) on
## some squares and holes (rings) on others. It will fold the sheet along a line and press it flat, and the marks land on the
## squares they mirror to. Lines are drawn across the sheet: left and right pick between them, up lets the press fold along the one
## you picked. The right fold puts every mark on a hole: something done right. Any other: a hit. Not choosing in time folds it on the
## line picked. The third miss ends it. A higher level has more lines to choose from, more marks and spare holes that fit nothing.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8600.0
const LINES := 4 # vertical, horizontal, and the two diagonals
const CHOICES := [2, 2, 3, 3, 4] # how many lines are drawn, by level
const MARKS := [2, 2, 3, 3, 4]
const SPARE := [0, 0, 0, 1, 2] # holes that no mark fits
const PICK_MS := [3400.0, 3200.0, 3000.0, 2800.0, 2600.0] # to choose, by level, divided by tempo()
const PICK_LEAST_MS := 1800.0
const FOLD_MS := 600.0 # the press closing
const REST_MS := 200.0
const MISSES := 3


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "rest", "next": run.t0 + 200.0, "lines": [], "marks": [], "holes": [], "right": 0, "sel": 0,
		"by": 0.0, "folded": -1, "folded_at": -1e9, "good": false, "misses": 0, "round": 0}


static func pick_ms(run) -> float:
	return maxf(PICK_LEAST_MS, PICK_MS[run.level - 1] / run.tempo())


## Where a square (in the sheet's own squares, -2 to 2 across and down from its middle) goes when folded along `line`: 0 the vertical
## one, 1 the horizontal, 2 the one down from top left, 3 the one up from bottom left.
static func mirror(line: int, c: Vector2i) -> Vector2i:
	match line:
		0: return Vector2i(-c.x, c.y)
		1: return Vector2i(c.x, -c.y)
		2: return Vector2i(c.y, c.x)
		_: return Vector2i(-c.y, -c.x)


static func on_line(line: int, c: Vector2i) -> bool:
	return mirror(line, c) == c


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var rng: Rng = mem.rng
	for tries in 80:
		var all := [0, 1, 2, 3]
		var order: Array = rng.shuffle(all)
		var lines: Array = order.slice(0, CHOICES[run.level - 1])
		var right: int = lines[rng.int_range(0, lines.size() - 1)]
		var marks := []
		var holes := []
		var guard := 0
		while marks.size() < MARKS[run.level - 1] and guard < 60:
			guard += 1
			var c := Vector2i(rng.int_range(-2, 2), rng.int_range(-2, 2))
			var m := mirror(right, c)
			if on_line(right, c) or marks.has(c) or marks.has(m) or holes.has(c) or holes.has(m):
				continue
			marks.append(c)
			holes.append(m)
		if marks.size() < MARKS[run.level - 1]:
			continue
		var spare: int = SPARE[run.level - 1]
		guard = 0
		while spare > 0 and guard < 60:
			guard += 1
			var c := Vector2i(rng.int_range(-2, 2), rng.int_range(-2, 2))
			if not marks.has(c) and not holes.has(c):
				holes.append(c)
				spare -= 1
		# every other line must put some mark on something that is not a hole
		var ok := true
		for l in lines:
			if l != right and marks.all(func(c): return holes.has(mirror(l, c))):
				ok = false
		if not ok:
			continue
		mem.lines = lines
		mem.right = right
		mem.marks = marks
		mem.holes = holes
		mem.sel = (lines.find(right) + 1 + rng.int_range(0, lines.size() - 2)) % lines.size()
		break
	mem.round = int(mem.round) + 1
	mem.by = t + pick_ms(run)
	mem.folded = -1
	mem.phase = "pick"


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
			if t + pick_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"pick":
			if t >= mem.by:
				_fold(run, t, events)
		"fold":
			if t >= float(mem.folded_at) + FOLD_MS + REST_MS:
				mem.phase = "rest"
				mem.next = t


## The press folds along the line picked. With `events` (the time ran out) the hit lands now; from a key it waits for the next update.
static func _fold(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.folded = mem.lines[mem.sel]
	mem.folded_at = t
	mem.good = mem.folded == mem.right
	mem.phase = "fold"
	if mem.good:
		run.win(events, 2, "good")
	elif events != null:
		mem.misses = int(mem.misses) + 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t)
	else:
		mem.owed = true


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "pick":
		return true
	if d.x != 0:
		var to: int = clampi(int(mem.sel) + d.x, 0, mem.lines.size() - 1)
		if to != int(mem.sel):
			mem.sel = to
			run.tell({"type": "sound", "name": "tick"})
	elif d.y < 0:
		_fold(run, t)
	return true
