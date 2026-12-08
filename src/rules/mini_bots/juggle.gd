## Juggle's bot: go to the square of the next gumdrop to come down.
extends RefCounted


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("drops"):
		return ""
	var next = null
	for d in mem.drops:
		if not d.out and d.land >= t and (next == null or d.land < next.land):
			next = d
	if next == null:
		return ""
	if int(next.at) < run.soul.x:
		return "left"
	if int(next.at) > run.soul.x:
		return "right"
	return ""
