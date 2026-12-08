## Frog's bot: run at the frog, along whichever way is further to go first. Its slip (the WATCH card's mistake) runs from it.
extends RefCounted

const Frog = preload("res://src/rules/minigames/frog.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("frog") or mem.frog.x < 0:
		return ""
	return _toward(run.soul, mem.frog)


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("frog") or mem.frog.x < 0:
		return ""
	var f: Vector2i = mem.frog
	var s: Vector2i = run.soul
	if absi(f.x - s.x) >= absi(f.y - s.y):
		return "left" if (f.x > s.x and s.x > 0) or s.x == 6 else "right"
	return "up" if (f.y > s.y and s.y > 0) or s.y == 6 else "down"


static func _toward(s: Vector2i, f: Vector2i) -> String:
	if absi(f.x - s.x) >= absi(f.y - s.y) and f.x != s.x:
		return "right" if f.x > s.x else "left"
	if f.y != s.y:
		return "down" if f.y > s.y else "up"
	return "right" if f.x > s.x else "left"
