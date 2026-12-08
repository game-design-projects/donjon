## Stepping stones' bot: it remembers the way: along it, stone after stone, from the near bank to the far one. Its slip (the WATCH
## card's mistake) steps off the way onto a stone that sinks.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Stepping = preload("res://src/rules/minigames/stepping.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("path") or Stepping.shown(mem, t):
		return ""
	var s: Vector2i = run.soul
	if s.y == Stepping.NEAR:
		var first: Vector2i = mem.path[0]
		if s.x == first.x:
			return "up"
		return "right" if first.x > s.x else "left"
	var i: int = mem.path.find(s)
	if i < 0:
		return ""
	if i + 1 >= mem.path.size():
		return "up"
	return NAMES.get(mem.path[i + 1] - s, "")


static func slip(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("path") or Stepping.shown(mem, t):
		return ""
	var s: Vector2i = run.soul
	if s.y == Stepping.NEAR:
		if not mem.set.has(Vector2i(s.x, 5)):
			return "up"
		return "left" if s.x > 0 else "right" # along the bank to a place with no way up
	for d in NAMES:
		var n: Vector2i = s + d
		if n.y >= 1 and n.y <= 5 and Dodge.in_box(n.x, n.y) and not mem.set.has(n):
			return NAMES[d]
	return ""
