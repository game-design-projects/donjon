## Nursery's bot: along the way to the beds and along them, never getting further ahead than the babies may lag. Its slip (the
## WATCH card's mistake) runs on regardless, and the line snaps.
extends RefCounted

const Nursery = preload("res://src/rules/minigames/nursery.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func _next(run) -> String:
	var mem: Dictionary = run.mem
	if mem.get("route", []).is_empty() or mem.pending:
		return ""
	var i: int = mem.route.find(run.soul)
	if i < 0 or i + 1 >= mem.route.size():
		return ""
	return NAMES.get(mem.route[i + 1] - run.soul, "")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	var go := _next(run)
	if go == "":
		return ""
	for i in mem.p.size():
		if not mem.tucked[i] and Nursery.lag(run, i) + 1 > Nursery.may(i):
			return ""
	return go


static func slip(run, _t: float) -> String:
	return _next(run)
