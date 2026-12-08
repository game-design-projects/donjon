## Brace's bot: it reads the shake of the next tremor and takes the stance for it. Its slip (the WATCH card's mistake) takes the
## other one.
extends RefCounted

const Brace = preload("res://src/rules/minigames/brace.gd")


static func _want(run, t: float) -> int:
	var mem: Dictionary = run.mem
	var k: int = mem.get("landed", 0)
	if not mem.has("sizes") or k >= mem.sizes.size() or t < float(mem.warn_at[k]):
		return -1
	return int(mem.sizes[k])


static func key(run, t: float) -> String:
	var want := _want(run, t)
	if want < 0 or want == int(run.mem.stance):
		return ""
	return "up" if want == 0 else "down"


static func slip(run, t: float) -> String:
	var want := _want(run, t)
	if want < 0 or 1 - want == int(run.mem.stance):
		return ""
	return "down" if want == 0 else "up"
