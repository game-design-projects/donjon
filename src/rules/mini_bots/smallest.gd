## Smallest first's bot: walk to the smallest bubble left, round the others. Its slip (the WATCH card's mistake) walks to the
## largest.
extends RefCounted

const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Smallest = preload("res://src/rules/minigames/smallest.gd")


static func key(run, _t: float) -> String:
	return _to(run, Smallest.smallest_cell(run))


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	var left: Array = mem.order.filter(func(c): return not mem.popped.has(c))
	return _to(run, left.back()) if not left.is_empty() else ""


static func _to(run, target: Vector2i) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or target.x < 0:
		return ""
	var walls: Dictionary = {}
	for c in mem.bubbles:
		if not mem.popped.has(c) and c != target:
			walls[c] = true
	return MiniGrid.first_key(run.soul, {target: true}, walls)
