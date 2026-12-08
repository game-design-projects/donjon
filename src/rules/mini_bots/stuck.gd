## Stuck's bot: while it is stuck, wriggle the other way from the last wriggle.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "stuck":
		return ""
	return "right" if int(mem.last) < 0 else "left"
