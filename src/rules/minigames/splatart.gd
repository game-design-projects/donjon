## Splat art (the spitter's game, docs/MONSTER_GAMES.md): a small picture is shown above a canvas of squares, and you are the
## spit: left and right move you along the canvas, down to the next row (and from the last row to the first), up spits a glob on
## the square you are over. Spit the squares of the picture, none besides: a glob on a square the picture leaves empty is a hit
## (it is wiped off). The picture done is something done right, and another is shown; one not done in time dries up (a hit),
## and the third that dries up ends it. A higher level has a bigger canvas, more squares and less time.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const SIDE := [3, 3, 4, 4, 4] # the canvas's side, by level
const SQUARES := [[4, 5], [5, 6], [6, 8], [8, 10], [10, 12]] # the picture's squares, fewest and most, by level
const STEP_MS := [430.0, 390.0, 350.0, 320.0, 290.0] # what a person is given for a press, by level, divided by tempo()
const SLACK_MS := 1500.0 # and this much over
const BETWEEN_MS := 550.0 # the picture shines this long before the next is shown
const DRIED_MOST := 3 # the third picture dried up ends it


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "n": SIDE[run.level - 1], "target": {}, "splats": {}, "cur": Vector2i.ZERO, "from": run.t0,
		"by": run.t0, "done_at": -1e9, "rest_until": -1e9, "stray": -1, "stray_at": -1e9, "dried_at": -1e9, "dried": 0, "pending": false}
	_lay(run, run.t0)


static func cell(n: int, c: int, r: int) -> int:
	return r * n + c


## A new picture: left and right mirrored, so it reads as a thing and not as noise.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = mem.n
	var want: Array = SQUARES[run.level - 1]
	var target := {}
	for tries in 60:
		target = {}
		for r in n:
			for c in (n + 1) / 2:
				if mem.rng.chance(0.55):
					target[cell(n, c, r)] = true
					target[cell(n, n - 1 - c, r)] = true
		if target.size() >= want[0] and target.size() <= want[1]:
			break
	if target.size() < want[0] or target.size() > want[1]:
		target = {}
		for k in want[0]:
			target[(k * 5) % (n * n)] = true
	mem.target = target
	mem.splats = {}
	mem.cur = Vector2i(n / 2, 0)
	mem.from = t
	mem.pending = false
	var presses := solve_len(n, target, {}, mem.cur)
	mem.by = t + presses * STEP_MS[run.level - 1] / run.tempo() + SLACK_MS


## The press the one who knows the picture would make now: spit where the picture lacks a glob, else on to the nearest of them
## in this row, else down a row.
static func next_key(n: int, target: Dictionary, splats: Dictionary, cur: Vector2i) -> String:
	var here := cell(n, cur.x, cur.y)
	if target.has(here) and not splats.has(here):
		return "up"
	var best := -1
	for c in n:
		if target.has(cell(n, c, cur.y)) and not splats.has(cell(n, c, cur.y)):
			if best < 0 or absi(c - cur.x) < absi(best - cur.x):
				best = c
	if best >= 0:
		return "left" if best < cur.x else "right"
	for k in target:
		if not splats.has(k):
			return "down"
	return ""


## How many presses that takes from `cur`.
static func solve_len(n: int, target: Dictionary, splats: Dictionary, cur: Vector2i) -> int:
	var done := splats.duplicate()
	var at := cur
	var count := 0
	while count < 120:
		var k := next_key(n, target, done, at)
		if k == "":
			break
		count += 1
		match k:
			"up": done[cell(n, at.x, at.y)] = true
			"left": at.x -= 1
			"right": at.x += 1
			"down": at.y = (at.y + 1) % n
	return count


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t >= mem.rest_until:
			_lay(run, t)
		return
	if t >= mem.by:
		mem.dried_at = t
		mem.dried += 1
		run.hurt(t, events)
		if mem.dried >= DRIED_MOST:
			run.finish(t)
			mem.pending = true
			mem.rest_until = INF
		else:
			_lay(run, t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("n") or mem.pending:
		return true
	var n: int = mem.n
	if d.y < 0:
		var k := cell(n, mem.cur.x, mem.cur.y)
		if mem.splats.has(k):
			run.tell({"type": "sound", "name": "bump"})
		elif mem.target.has(k):
			mem.splats[k] = t
			run.tell({"type": "sound", "name": "tick"})
			if mem.splats.size() >= mem.target.size():
				mem.done_at = t
				mem.pending = true
				mem.rest_until = t + BETWEEN_MS
				run.win(null, 2, "good")
		else:
			mem.stray = k # a glob where the picture has none: wiped, and a hit
			mem.stray_at = t
			mem.owed = true
	elif d.y > 0:
		mem.cur.y = (mem.cur.y + 1) % n
		run.tell({"type": "sound", "name": "tick"})
	else:
		mem.cur.x = clampi(mem.cur.x + d.x, 0, n - 1)
		run.tell({"type": "sound", "name": "tick"})
	return true
