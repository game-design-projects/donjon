## Gangplank's bot: toward the nearest crewman, which shoves him once he is next to it (the one about to shove first, if two). Its
## slip (the WATCH card's mistake) walks off the plank's end.
extends RefCounted

const Gangplank = preload("res://src/rules/minigames/gangplank.gd")


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("crew") or mem.crew.is_empty():
		return ""
	var best = null
	var best_v := 1 << 20
	for c in mem.crew:
		var dx: int = c.x - run.soul.x
		var v: int = absi(dx) * 1000
		if absi(dx) == 1:
			v = 0 if c.wind_end < 0.0 else -100000 + int(clampf(float(c.wind_end) - t, 0.0, 90000.0)) # the one nearest to shoving first (read from now: the clock of a long run is large)
		if v < best_v:
			best_v = v
			best = c
	if best == null:
		return ""
	return "right" if best.x > run.soul.x else "left"


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("crew"):
		return ""
	if Gangplank.crew_at(run, run.soul.x - 1) >= 0:
		return "right"
	return "left"
