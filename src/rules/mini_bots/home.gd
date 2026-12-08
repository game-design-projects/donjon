## Home's bot: the first step of the shortest way home (Home.solve).
extends RefCounted

const Home = preload("res://src/rules/minigames/home.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("body", []).is_empty() or mem.pending:
		return ""
	var id := "%s|%s|%d" % [str(mem.body), str(mem.burrow), hash(run.blocked.keys())]
	if not _memo.has(id):
		var steps := Home.solve(run, mem.body)
		_memo[id] = NAMES[steps[0]] if not steps.is_empty() else ""
	return _memo[id]
