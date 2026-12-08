## High water's bot: it has worked out the pattern; it slides the mark to the next high and sets it. Its slip (the WATCH card's
## mistake) sets it one off.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	if mem.marker < mem.answer:
		return "up"
	return "down" if mem.marker > mem.answer else "right"


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	if mem.marker != mem.answer:
		return "right"
	return "up" if mem.marker < 6 else "down"
