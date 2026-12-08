## Watch's bot: it saw which figure changed; point at it and pick. Its slip (the WATCH card's mistake) picks the one beside it.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	return _toward(mem, int(mem.changed))


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	var c: int = mem.changed
	return _toward(mem, c + 1 if c + 1 < mem.figs.size() else c - 1)


static func _toward(mem: Dictionary, i: int) -> String:
	if i < int(mem.point):
		return "left"
	if i > int(mem.point):
		return "right"
	return "up"
