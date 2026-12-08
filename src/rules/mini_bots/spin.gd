## Spin's bot: the first key of the shortest run to the goal round the holes, over where the keys will be turned to after each step
## (a search over the squares, the turn and the steps to the next). Its slip (the WATCH card's mistake) takes the shortest run
## into a hole.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Spin = preload("res://src/rules/minigames/spin.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


## The first key of the shortest run to a square where `goal.call(c)` says so, over the squares, the keys' turn and the steps to
## the next; holes are not walked through. "" when there is none.
static func _first(run, goal: Callable) -> String:
	var mem: Dictionary = run.mem
	var every: int = Spin.EVERY[run.level - 1]
	var start := [run.soul, int(mem.rot), int(mem.phase)]
	var seen := {str(start): ""}
	var queue := [start]
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		var from: String = seen[str(s)]
		for k in NAMES:
			var to: Vector2i = s[0] + Spin.turned(k, s[1])
			if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
				continue
			var first: String = from if from != "" else NAMES[k]
			if goal.call(to):
				return first
			if mem.holes.has(Dodge.index(to.x, to.y)):
				continue
			var phase: int = s[2] + 1
			var rot: int = s[1]
			if phase >= every:
				phase = 0
				rot = (rot + 1) % 4
			var n := [to, rot, phase]
			if not seen.has(str(n)):
				seen[str(n)] = first
				queue.append(n)
	return ""


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("holes", {}).is_empty() or mem.pending:
		return ""
	var id := "%d|%s|%d|%d" % [mem.layout, run.soul, mem.rot, mem.phase]
	if not _memo.has(id):
		_memo[id] = _first(run, func(c): return c == mem.goal)
	return _memo[id]


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("holes", {}).is_empty() or mem.pending:
		return ""
	return _first(run, func(c): return mem.holes.has(Dodge.index(c.x, c.y)))
