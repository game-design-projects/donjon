## Midpoint's bot: step toward the middle of its two heads whenever it is more than half a square off.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("m"):
		return ""
	var d: Vector2 = mem.m - Vector2(run.soul)
	if absf(d.x) >= absf(d.y) and absf(d.x) > 0.5:
		return "right" if d.x > 0.0 else "left"
	if absf(d.y) > 0.5:
		return "down" if d.y > 0.0 else "up"
	return ""
