## Outguess's bot: it has read the habit; it holds the guard on the side of the next real bite that has not landed. Its slip (the
## WATCH card's mistake) holds it on the other side.
extends RefCounted

const Outguess = preload("res://src/rules/minigames/outguess.gd")


static func _next(run) -> int:
	var mem: Dictionary = run.mem
	return Outguess.side_of(run, maxi(int(mem.show), int(mem.landed)))


static func key(run, _t: float) -> String:
	if not run.mem.has("habit"):
		return ""
	var want := _next(run)
	if int(run.mem.guard) == want:
		return ""
	return "left" if want == 0 else "right"


static func slip(run, _t: float) -> String:
	if not run.mem.has("habit"):
		return ""
	var want := 1 - _next(run)
	if int(run.mem.guard) == want:
		return ""
	return "left" if want == 0 else "right"
