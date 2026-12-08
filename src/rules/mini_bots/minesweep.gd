## Minesweep's bot: a shortest way across over the squares that are turned over or sure to be safe (found from the dots, as a
## person would); it steps the first step of it. Its slip (the WATCH card's mistake) walks the shortest way to a mine instead.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Minesweep = preload("res://src/rules/minigames/minesweep.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(1, 0): "right", Vector2i(0, 1): "down", Vector2i(-1, 0): "left"}
static var _memo := {}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "cross":
		return ""
	var id := "%d|%d|%d|%d|%s" % [mem.layout, mem.shown, mem.boomed, mem.sure, run.soul]
	if not _memo.has(id):
		if _memo.size() > 20000:
			_memo.clear()
		_memo[id] = _step(run, Minesweep.passable(mem), false)
	return _memo[id]


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "cross":
		return ""
	return _step(run, ((1 << 15) - 1) & ~int(mem.boomed), true)


## The first step of the shortest way from you to the far edge over squares in `ok` (or, when `to_mine`, to a mine over any of them).
static func _step(run, ok: int, to_mine: bool) -> String:
	var mem: Dictionary = run.mem
	var start: Vector2i = run.soul
	var seen := {start: ""}
	var queue := [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or run.blocked.has(Dodge.index(n.x, n.y)) or seen.has(n):
				continue
			var first: String = seen[c] if seen[c] != "" else NAMES[d]
			if Minesweep.in_strip(n):
				var i: int = Minesweep.cell_of(n)
				if to_mine and int(mem.mines) & (1 << i) != 0:
					return first
				if ok & (1 << i) == 0:
					continue
			elif n.y == 0 and not to_mine:
				return first
			elif n.y == 0:
				continue
			seen[n] = first
			queue.append(n)
	return ""
