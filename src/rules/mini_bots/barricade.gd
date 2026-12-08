## Barricade's bot: for the glob that comes down first over a lane without a crate, the crate that costs least (the walk to stand
## behind it, and the pushes) and no lane of another glob's is taken from: stand behind it and push. Its slip (the WATCH card's
## mistake) walks away from the crates and lets the globs by.
extends RefCounted

const Barricade = preload("res://src/rules/minigames/barricade.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("crates"):
		return ""
	var lanes: Array = mem.lanes.duplicate()
	lanes.sort_custom(func(a, b): return a.hit_at < b.hit_at)
	var lane_cols: Array = lanes.map(func(l): return l.col)
	for l in lanes:
		if mem.crates.has(l.col):
			continue
		var best := -1
		var best_cost := 1 << 20
		for cx in mem.crates:
			if lane_cols.has(cx) or not Barricade.can_push(run, mem.crates, cx, l.col):
				continue
			var dir: int = signi(l.col - cx)
			var stand := Vector2i(cx - dir, Barricade.ROW)
			var walk := _walk(mem.crates, run.soul, stand)
			if walk < 0:
				continue
			var cost: int = walk + absi(l.col - cx)
			if cost < best_cost:
				best_cost = cost
				best = cx
		if best < 0:
			continue
		var dir2: int = signi(l.col - best)
		var stand2 := Vector2i(best - dir2, Barricade.ROW)
		if run.soul == stand2:
			return "right" if dir2 > 0 else "left"
		return Barricade.step_toward(mem.crates, run.soul, stand2)
	return ""


static func slip(run, _t: float) -> String:
	if run.soul.x < 3:
		return "down" if run.soul.y < 6 else "left"
	return "down" if run.soul.y < 6 else "right"


static func _walk(crates: Dictionary, from: Vector2i, to: Vector2i) -> int:
	if from == to:
		return 0
	var dist := {from: 0}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x > 6 or n.y > 6 or dist.has(n) or (n.y == Barricade.ROW and crates.has(n.x)):
				continue
			dist[n] = dist[c] + 1
			if n == to:
				return dist[n]
			queue.append(n)
	return -1
