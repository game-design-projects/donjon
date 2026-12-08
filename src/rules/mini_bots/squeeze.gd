## Squeeze's bot: it takes the shape of the window in the next wall to arrive, as soon as the one before has gone by. Its slip (the
## WATCH card's mistake) goes the other way.
extends RefCounted


static func _want(run, t: float) -> int:
	var mem: Dictionary = run.mem
	if not mem.has("walls"):
		return -1
	var k: int = mem.passed
	if k >= mem.walls.size() or t < float(mem.walls[k].launch):
		return -1
	return int(mem.walls[k].shape)


static func key(run, t: float) -> String:
	var want := _want(run, t)
	if want < 0 or want == int(run.mem.shape):
		return ""
	return "left" if want < int(run.mem.shape) else "right"


static func slip(run, t: float) -> String:
	var want := _want(run, t)
	if want < 0:
		return ""
	var cur: int = run.mem.shape
	if want == cur:
		return "left" if cur > 0 else "right"
	return "right" if want < cur else "left"
