## Switchyard's bot: the first key of the shortest walk that throws the switches so the boulders sort (Switchyard.solve); then it
## stands still. Its slip (the WATCH card's mistake) is to stand still.
extends RefCounted

const Switchyard = preload("res://src/rules/minigames/switchyard.gd")


static func key(run, _t: float) -> String:
	if run.mem.get("phase", "") != "set":
		return ""
	var plan: Array = Switchyard.solve(run)
	return plan[0] if not plan.is_empty() else ""
