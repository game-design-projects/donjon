## Dam's bot: walk the way that walls the pocket in, square by square, and stop when the ooze can spread no more.
extends RefCounted

const MiniGrid = preload("res://src/rules/mini_grid.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	var path: Array = mem.path
	var i: int = path.find(run.soul)
	if i < 0 or i >= path.size() - 1:
		return ""
	return MiniGrid.NAMES[path[i + 1] - run.soul]

