## Charm's bot: walk toward where the head is.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("x"):
		return ""
	var x: float = float(mem.x)
	if x < run.soul.x - 0.5:
		return "left"
	if x > run.soul.x + 0.5:
		return "right"
	return ""
