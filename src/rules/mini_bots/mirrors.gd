## Mirrors' bot: the first key of the shortest walk that turns the mirrors right (Mirrors.solve). Its slip (the WATCH card's mistake)
## is to stand still.
extends RefCounted

const Mirrors = preload("res://src/rules/minigames/mirrors.gd")


static func key(run, _t: float) -> String:
	if run.mem.get("phase", "") != "play":
		return ""
	var plan: Array = Mirrors.solve(run)
	return plan[0] if not plan.is_empty() else ""
