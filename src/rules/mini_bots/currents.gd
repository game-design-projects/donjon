## Currents' bot: the first step of the shortest way to the shore that no whirlpool takes (Currents.step over the rivers as they
## run now). Its slip (the WATCH card's mistake) takes the shortest way into a whirlpool.
extends RefCounted

const Currents = preload("res://src/rules/minigames/currents.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


## The first step of the shortest way to a square where `goal.call(result)` says so; "" when there is none.
static func _search(run, goal: Callable) -> String:
	var seen := {run.soul: ""}
	var queue := [run.soul]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var r: Dictionary = Currents.step(run, c, d)
			if r.bump:
				continue
			var first: String = seen[c] if seen[c] != "" else NAMES[d]
			if goal.call(r):
				return first
			if r.caught or seen.has(r.at):
				continue
			seen[r.at] = first
			queue.append(r.at)
	return ""


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("flow", {}).is_empty() or mem.pending:
		return ""
	var id := "%d|%d|%s" % [mem.layout, mem.sign, run.soul]
	if not _memo.has(id):
		_memo[id] = _search(run, func(r): return not r.caught and r.at.y == 0)
	return _memo[id]


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("flow", {}).is_empty() or mem.pending:
		return ""
	return _search(run, func(r): return r.caught)
