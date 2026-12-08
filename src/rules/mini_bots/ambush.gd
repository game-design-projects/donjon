## Ambush's bot: strike toward the side a mouse comes from the moment it is at your middle. Its slip (the WATCH card's mistake)
## strikes the other side.
extends RefCounted

const Ambush = preload("res://src/rules/minigames/ambush.gd")


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("mice") or t < float(mem.winded_until):
		return ""
	for m in mem.mice:
		var past: float = int(m.dir) * (Ambush.x_of(m, t) - Ambush.MID)
		if past >= -0.1:
			return "left" if int(m.dir) > 0 else "right"
	return ""


static func slip(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("mice") or mem.mice.is_empty() or t < float(mem.winded_until):
		return ""
	var m: Dictionary = mem.mice[0]
	return "right" if int(m.dir) > 0 else "left"
