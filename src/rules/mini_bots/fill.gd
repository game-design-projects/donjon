## Fill's bot: walk to the spout's lane, stay under it until the jar is a little over its line, and step away. Its slip (the WATCH
## card's mistake) never steps away: the jar spills.
extends RefCounted

const Fill = preload("res://src/rules/minigames/fill.gd")


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("col"):
		return ""
	var lane: int = mem.col if Fill.flowing(mem, t) else mem.to
	if run.soul.x == lane and Fill.flowing(mem, t):
		if float(mem.level) >= float(mem.line) + 0.02:
			return "left" if run.soul.x > 0 else "right"
		return ""
	return _toward(run, lane)


static func slip(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("col"):
		return ""
	var lane: int = mem.col if Fill.flowing(mem, t) else mem.to
	return _toward(run, lane)


static func _toward(run, lane: int) -> String:
	if run.soul.x < lane:
		return "right"
	if run.soul.x > lane:
		return "left"
	return ""
