## Magnet (a mini-game, docs/MONSTER_GAMES.md): your soul is a magnet, and an iron ball lies in line with you in the box, a pad
## somewhere else. Each step you take that leaves the ball in line with you (same row or column, nothing between) moves the ball
## a square: a step toward it, or into its line, pulls it toward you; a step away pushes it away. Stand still too long in its line and
## it rolls toward you by itself. Get it onto the pad: something done right, and the next ball lies in your line. Let it reach
## you and it clamps on: a hit (the third ends it). A higher level has stones about, which block you and the ball and stop its line,
## a farther pad and a ball that comes by itself sooner.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const STONES := [0, 0, 1, 2, 3] # by level
const LEAST := [2, 3, 3, 4, 4] # the fewest steps a layout takes, by level
const MOST := [5, 6, 7, 8, 9] # and the most
const WAIT_MS := [900.0, 850.0, 800.0, 700.0, 650.0] # standing in its line this long, the ball rolls toward you, by level, divided by tempo()
const WAIT_LEAST_MS := 450.0
const WON_MS := 450.0 # the pad shines this long, then the next ball lies
const CLAMP_MS := 450.0
const MISSES := 3
const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.soul = Vector2i(rng.int_range(0, 6), rng.int_range(0, 6))
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "ball": Vector2i.ZERO, "pad": Vector2i.ZERO, "plan": {}, "moved_at": run.t0, "won_at": -1e9,
		"won": false, "clamp_at": -1e9, "clamped": false, "rolled": Vector2i.ZERO, "rolled_at": -1e9, "pull": true, "misses": 0, "wait": false}
	_lay(run, run.t0)


static func wait_ms(run) -> float:
	return maxf(WAIT_LEAST_MS, WAIT_MS[run.level - 1] / run.tempo())


## Whether `a` and `b` stand in one row or column with no stone between.
static func in_line(stones: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	if a == b or (a.x != b.x and a.y != b.y):
		return false
	var u := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
	var c: Vector2i = a + u
	while c != b:
		if stones.has(Dodge.index(c.x, c.y)):
			return false
		c += u
	return true


## What a step `d` from `soul` does with the ball at `ball`: {ok (the step can be taken), soul, ball, clamp (the ball reached you), win (it is on `pad`)}.
static func step(stones: Dictionary, pad: Vector2i, soul: Vector2i, ball: Vector2i, d: Vector2i) -> Dictionary:
	var to: Vector2i = soul + d
	if not Dodge.in_box(to.x, to.y) or stones.has(Dodge.index(to.x, to.y)) or to == ball:
		return {"ok": false}
	var out := {"ok": true, "soul": to, "ball": ball, "clamp": false, "win": false, "moved": false, "pull": true}
	if in_line(stones, to, ball):
		var closer: bool = absi(to.x - ball.x) + absi(to.y - ball.y) < absi(soul.x - ball.x) + absi(soul.y - ball.y)
		var pull: bool = closer or not in_line(stones, soul, ball)
		out.pull = pull
		_roll(stones, out, to, pull)
		out.win = out.ball == pad
	return out


## The ball rolls a square toward `soul` (`pull`) or away from it, if nothing is in the way; `out` is a `step`'s answer.
static func _roll(stones: Dictionary, out: Dictionary, soul: Vector2i, pull: bool) -> void:
	var ball: Vector2i = out.ball
	var u := Vector2i(signi(soul.x - ball.x), signi(soul.y - ball.y))
	var n: Vector2i = ball + (u if pull else -u)
	if not Dodge.in_box(n.x, n.y) or stones.has(Dodge.index(n.x, n.y)):
		return
	out.ball = n
	out.moved = true
	out.clamp = n == soul


## The shortest run of steps that puts the ball on the pad without it clamping on: [{key, move}] for each state along it ([] for none
## within `limit` steps).
static func solve(stones: Dictionary, pad: Vector2i, soul: Vector2i, ball: Vector2i, limit: int) -> Array:
	var seen := {_id(soul, ball): [null, ""]}
	var depth := {_id(soul, ball): 0}
	var queue := [[soul, ball]]
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		var here := _id(s[0], s[1])
		if depth[here] >= limit:
			continue
		for d in DIRS:
			var r := step(stones, pad, s[0], s[1], d)
			if not r.ok or r.clamp:
				continue
			var id := _id(r.soul, r.ball)
			if seen.has(id):
				continue
			seen[id] = [here, NAMES[d]]
			depth[id] = depth[here] + 1
			if r.win:
				return _path(seen, id)
			queue.append([r.soul, r.ball])
	return []


static func _id(soul: Vector2i, ball: Vector2i) -> String:
	return "%d,%d,%d,%d" % [soul.x, soul.y, ball.x, ball.y]


static func _path(seen: Dictionary, last: String) -> Array:
	var out := []
	var id := last
	while seen[id][0] != null:
		var from: String = seen[id][0]
		out.push_front({"key": from, "move": seen[id][1]})
		id = from
	return out


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var here := Dodge.index(run.soul.x, run.soul.y)
	var best := []
	for tries in 150:
		var stones := {}
		while stones.size() < STONES[run.level - 1]:
			var k: int = mem.rng.int_range(0, 48)
			if k != here:
				stones[k] = true
		var balls := []
		for d in DIRS:
			for far in range(3, 6):
				var c: Vector2i = run.soul + d * far
				if Dodge.in_box(c.x, c.y) and not stones.has(Dodge.index(c.x, c.y)) and in_line(stones, run.soul, c):
					balls.append(c)
		if balls.is_empty():
			continue
		var ball: Vector2i = balls[mem.rng.int_range(0, balls.size() - 1)]
		var pad := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if pad == ball or pad == run.soul or stones.has(Dodge.index(pad.x, pad.y)):
			continue
		var path := solve(stones, pad, run.soul, ball, MOST[run.level - 1])
		if path.is_empty() or path.size() < LEAST[run.level - 1]:
			continue
		_place(run, t, stones, pad, ball, path)
		return
	# a bare floor, the ball three squares along the row, the pad one pull from it
	var ball := Vector2i(run.soul.x + 3 if run.soul.x < 3 else run.soul.x - 3, run.soul.y)
	var pad := Vector2i(run.soul.x + 2 if run.soul.x < 3 else run.soul.x - 2, run.soul.y)
	var path := solve({}, pad, run.soul, ball, 12)
	_place(run, t, {}, pad, ball, path)


static func _place(run, t: float, stones: Dictionary, pad: Vector2i, ball: Vector2i, path: Array) -> void:
	var mem: Dictionary = run.mem
	run.blocked = stones
	mem.ball = ball
	mem.pad = pad
	mem.plan = {}
	for p in path:
		mem.plan[p.key] = p.move
	mem.moved_at = t
	mem.won = false
	mem.clamped = false
	print_verbose("magnet: level %d, %d stones, %d steps to the pad" % [run.level, stones.size(), path.size()])


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.misses >= MISSES:
		return
	if mem.won:
		if t - float(mem.won_at) >= WON_MS:
			_lay(run, t)
		return
	if mem.clamped:
		if t - float(mem.clamp_at) >= CLAMP_MS:
			_lay(run, t)
		return
	if in_line(run.blocked, run.soul, mem.ball) and t - float(mem.moved_at) >= wait_ms(run):
		var out := {"ball": mem.ball, "moved": false, "clamp": false}
		_roll(run.blocked, out, run.soul, true)
		mem.moved_at = t
		_after(run, t, out, true, events)


## What a roll of the ball came to: it moved (the picture), it clamped on you (a hit), or it came to the pad.
static func _after(run, t: float, out: Dictionary, pull: bool, events = null) -> void:
	var mem: Dictionary = run.mem
	if not out.moved:
		return
	mem.rolled = mem.ball
	mem.rolled_at = t
	mem.pull = pull
	mem.ball = out.ball
	if out.clamp:
		mem.clamped = true
		mem.clamp_at = t
		mem.misses += 1
		if events != null:
			run.hurt(t, events)
		else:
			mem.owed = true
		if mem.misses >= MISSES:
			run.finish(t)
	elif mem.ball == mem.pad:
		mem.won = true
		mem.won_at = t
		run.win(events, 3, "good")


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("plan") or mem.won or mem.clamped or mem.misses >= MISSES:
		return true
	var r := step(run.blocked, mem.pad, run.soul, mem.ball, d)
	if not r.ok:
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = r.soul
	mem.moved_at = t
	_after(run, t, r, r.pull)
	return true
