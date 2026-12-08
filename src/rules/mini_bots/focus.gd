## Focus's bot: it sees only how blurred the eye is. It slides the lens on while the picture gets sharper, back when it gets worse, and
## holds when it is sharp. Its slip (the WATCH card's mistake) slides the other way from what it learnt.
extends RefCounted

const Focus = preload("res://src/rules/minigames/focus.gd")


static func _way(run) -> int:
	var mem: Dictionary = run.mem
	var p: int = mem.p
	var n: int = Focus.NOTCHES[run.level - 1]
	var way := 1
	if int(mem.prev_p) >= 0:
		way = signi(p - int(mem.prev_p))
		if Focus.blur(run, p) > int(mem.prev_b):
			way = -way
	if p + way < 0 or p + way >= n:
		way = -way
	return way


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or Focus.blur(run, mem.p) == 0:
		return ""
	return "right" if _way(run) > 0 else "left"


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or int(mem.prev_p) < 0:
		return "left" if mem.get("phase", "") == "play" and int(mem.p) > 0 else ""
	return "left" if _way(run) > 0 else "right"
