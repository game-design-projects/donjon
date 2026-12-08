## Epicenter's bot: once the last stone has shaken, it works out from when each shook where the stomp was (Epicenter.locate) and
## walks there. Its slip is the usual one: standing still.
extends RefCounted

const Epicenter = preload("res://src/rules/minigames/epicenter.gd")
static var _memo := {}


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "quake" or mem.arr.is_empty():
		return ""
	for a in mem.arr:
		if t < float(a):
			return "" # not every stone has shaken yet
	var id := "%d|%d" % [hash(mem.stones), hash(mem.arr)]
	if not _memo.has(id):
		if _memo.size() > 20000:
			_memo.clear()
		_memo[id] = Epicenter.locate(mem.stones, mem.arr, Epicenter.SPEED[run.level - 1])
	var goal: Vector2i = _memo[id]
	if Epicenter.near(run, run.soul, goal):
		return ""
	if goal.x != run.soul.x:
		return "right" if goal.x > run.soul.x else "left"
	return "down" if goal.y > run.soul.y else "up"
