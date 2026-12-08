## Tug's bot: pull while the rope is clearly slack. Its slip (the WATCH card's mistake) pulls whatever the rope does.
extends RefCounted

const Tug = preload("res://src/rules/minigames/tug.gd")


static func key(run, t: float) -> String:
	if not run.mem.has("segs"):
		return ""
	return "left" if Tug.tension(run, t) < 0.4 else ""


static func slip(_run, _t: float) -> String:
	return "left"
