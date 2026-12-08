## Footwork's bot: keep at blade's length from her. Its slip (the WATCH card's mistake) walks into her blade.
extends RefCounted

const Footwork = preload("res://src/rules/minigames/footwork.gd")


static func key(run, _t: float) -> String:
	var want: int = int(run.mem.f) + Footwork.BLADE
	if run.soul.x < want:
		return "right"
	if run.soul.x > want:
		return "left"
	return ""


static func slip(_run, _t: float) -> String:
	return "left"
