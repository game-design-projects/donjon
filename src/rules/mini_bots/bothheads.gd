## Both heads' bot: the first key of the shortest way home that keeps out of the pits (a search over where the two heads can be;
## every place along the way found is kept, so it is searched once). Its slip (the WATCH card's mistake) takes the shortest way
## into a pit.
extends RefCounted

const BothHeads = preload("res://src/rules/minigames/bothheads.gd")
static var _memo := {}


static func key(run, _t: float) -> String:
	return _first(run, false)


static func slip(run, _t: float) -> String:
	return _first(run, true)


static func _id(mem: Dictionary, tag: String, a: Vector2i, b: Vector2i) -> String:
	return "%s%d|%d|%d" % [tag, mem.lid, a.y * 7 + a.x, b.y * 7 + b.x]


static func _first(run, to_pit: bool) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	var tag := "p" if to_pit else "h"
	var id := _id(mem, tag, mem.a, mem.b)
	if not _memo.has(id):
		if _memo.size() > 30000:
			_memo.clear()
		var w: Dictionary = BothHeads.ways(run, mem.a, mem.b)
		var path: Array = w.pit if to_pit else w.home
		_memo[id] = str(path[0]) if not path.is_empty() else ""
		var a: Vector2i = mem.a
		var b: Vector2i = mem.b
		for k in path:
			_memo[_id(mem, tag, a, b)] = str(k)
			var r := BothHeads.after(run, a, b, BothHeads.KEYS[k])
			a = r[0]
			b = r[1]
	return _memo[id]
