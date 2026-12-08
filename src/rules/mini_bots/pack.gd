## Pack's bot: the first press of the shortest turning and sliding that puts the block over the gap right (Pack.plan, kept for each
## place the block is in). Its slip is the usual one: it lets the block fall as it hangs.
extends RefCounted

const Pack = preload("res://src/rules/minigames/pack.gd")
static var _memo := {}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "fall":
		return ""
	var id := "%d|%s|%d" % [mem.lid, str(mem.cells), mem.x]
	if not _memo.has(id):
		if _memo.size() > 20000:
			_memo.clear()
		var way: Array = Pack.plan(mem)
		_memo[id] = str(way[0]) if not way.is_empty() else ""
	return _memo[id]
