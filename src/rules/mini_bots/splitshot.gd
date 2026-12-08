## Split shot's bot: walk to the nearest square where all four pieces land on a target (laid out with the blob), and wait there.
## Its slip (the WATCH card's mistake) is to stand still: the blob lands where you started.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "aim" or mem.goals.is_empty():
		return ""
	var best := Vector2i(-1, -1)
	var best_d := 1000
	for g in mem.goals:
		var d: int = absi(g.x - run.soul.x) + absi(g.y - run.soul.y)
		if d < best_d:
			best_d = d
			best = g
	if best_d == 0:
		return ""
	if best.x != run.soul.x:
		return "right" if best.x > run.soul.x else "left"
	return "down" if best.y > run.soul.y else "up"
