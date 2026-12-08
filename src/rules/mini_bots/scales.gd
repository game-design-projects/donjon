## Scales' bot: what is left to the heap's weight decides: three or more, a big pebble; fewer, small ones; over, one off. Its slip
## (the WATCH card's mistake) keeps putting big ones on.
extends RefCounted

const Scales = preload("res://src/rules/minigames/scales.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	var left: int = int(mem.weight) - Scales.mine(mem)
	if left < 0:
		return "up"
	return "right" if left >= Scales.BIG else "left"


static func slip(run, _t: float) -> String:
	return "right" if run.mem.get("phase", "") == "play" else ""
