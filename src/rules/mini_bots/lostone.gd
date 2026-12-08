## Lost one's bot: down the maze's distances to the baby, then to the door. Its slip (the WATCH card's mistake) wanders away from
## where it is going, burning the thread.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func _walk(run, sign: int) -> String:
	var mem: Dictionary = run.mem
	if mem.get("dist_exit", []).is_empty() or mem.pending:
		return ""
	var table: Array = mem.dist_exit if mem.found else mem.dist_baby
	var best := ""
	var best_v := 1 << 20
	for d in NAMES:
		var to: Vector2i = run.soul + d
		if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
			continue
		var v: int = int(table[Dodge.index(to.x, to.y)]) * sign
		if v < best_v:
			best_v = v
			best = NAMES[d]
	return best


static func key(run, _t: float) -> String:
	return _walk(run, 1)


static func slip(run, _t: float) -> String:
	return _walk(run, -1)
