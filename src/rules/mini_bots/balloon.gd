## Balloon's bot: it knows where the balloon pops. It pumps to two sizes past the ring, or one short of the pop if that is nearer,
## and cashes in. Its slip (the WATCH card's mistake) is to keep pumping.
extends RefCounted

const Balloon = preload("res://src/rules/minigames/balloon.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("size") or mem.phase != "live":
		return ""
	var target: int = mini(int(mem.pop) - 1, Balloon.line(run) + 2)
	return "up" if mem.size < target else "down"


static func slip(run, _t: float) -> String:
	return "up" if run.mem.get("phase", "") == "live" else ""
