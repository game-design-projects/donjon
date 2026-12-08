## Roundup's bot: the first step of a way that drives them all into the pen (Roundup.solve, found once and kept). Its slip (the
## WATCH card's mistake) is the usual one: it stands still, the little ones stay out and the time runs out.
extends RefCounted

const Roundup = preload("res://src/rules/minigames/roundup.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or mem.babies.is_empty():
		return ""
	return Roundup.solve(run, run.soul, mem.babies)
