## Disguise's bot: before the eye reaches it, step to the nearest place where those either side wear one hat, and change its hat
## to theirs by the shorter way round.
extends RefCounted

const Disguise = preload("res://src/rules/minigames/disguise.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("x") or mem.sweep.is_empty() or mem.sweep.checked:
		return ""
	var x: int = mem.x
	var want: int = Disguise.need(mem.crowd, x)
	if want < 0:
		var best := -1
		for c in 7:
			if Disguise.need(mem.crowd, c) >= 0 and (best < 0 or absi(c - x) < absi(best - x)):
				best = c
		return "left" if best < x else "right"
	if want == mem.hat:
		return ""
	var hats: int = Disguise.HATS[run.level - 1]
	return "up" if posmod(want - int(mem.hat), hats) <= hats / 2 else "down"
