## Sleepwalk's bot: from where its waiting steps will leave it, the first step of the shortest way to the bed round the holes.
## Its slip (the WATCH card's mistake) walks the shortest way into a hole.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Sleepwalk = preload("res://src/rules/minigames/sleepwalk.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


## The first key of the shortest way from `from` to a square where `goal.call(c)` says so, never through a hole.
static func _first(run, from: Vector2i, goal: Callable) -> String:
	var mem: Dictionary = run.mem
	var seen := {from: ""}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or run.blocked.has(Dodge.index(n.x, n.y)) or seen.has(n):
				continue
			var first: String = seen[c] if seen[c] != "" else NAMES[d]
			if goal.call(n):
				return first
			if mem.holes.has(Dodge.index(n.x, n.y)):
				continue
			seen[n] = first
			queue.append(n)
	return ""


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("holes", {}).is_empty() or mem.pending or mem.queue.size() >= Sleepwalk.MOST_PENDING:
		return ""
	var at: Vector2i = Sleepwalk.projected(run)
	var id := "%d|%s" % [mem.layout, at]
	if not _memo.has(id):
		_memo[id] = _first(run, at, func(c): return c == mem.goal)
	return _memo[id]


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("holes", {}).is_empty() or mem.pending or not mem.queue.is_empty():
		return ""
	return _first(run, run.soul, func(c): return mem.holes.has(Dodge.index(c.x, c.y)))
