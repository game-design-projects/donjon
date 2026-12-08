## More or less' bot: step toward the bigger heap. Its slip (the WATCH card's mistake) steps toward the smaller.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	return "left" if mem.big == 0 else "right"


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	return "right" if mem.big == 0 else "left"
