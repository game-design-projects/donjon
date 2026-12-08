## Range's bot: set the marker on the figure, and fire. Its slip (the WATCH card's mistake) fires with the marker a good way off.
extends RefCounted

const RangeRule = preload("res://src/rules/minigames/range.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "aim":
		return ""
	var diff: float = float(mem.target) - float(mem.marker)
	if absf(diff) < 0.01:
		return "up"
	return "right" if diff > 0.0 else "left"


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "aim":
		return ""
	return "up"
