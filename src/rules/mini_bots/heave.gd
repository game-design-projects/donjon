## Heave's bot: the first step of the shortest pushing (Heave.solve). Its slip (the WATCH card's mistake) pushes a stone the
## wrong way when it can.
extends RefCounted

const Heave = preload("res://src/rules/minigames/heave.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("stones", []).is_empty() or mem.pending:
		return ""
	var id := "%s|%s|%s|%d" % [run.soul, str(mem.stones), str(mem.marks), hash(run.blocked.keys())]
	if not _memo.has(id):
		var steps := Heave.solve(run, run.soul, mem.stones)
		_memo[id] = NAMES[steps[0]] if not steps.is_empty() else ""
	return _memo[id]


static func slip(run, t: float) -> String:
	var right := key(run, t)
	return {"up": "down", "down": "up", "left": "right", "right": "left"}.get(right, "")
