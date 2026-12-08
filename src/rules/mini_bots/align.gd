## Align's bot: turn the ring it is at when that gets the mechanism nearer to set (Align.table counts the turns left), and
## otherwise go to a ring where a turn does. Nothing it does can hurt the mechanism, so a slip is not wanted: the WATCH card
## shows the clock running out (the usual idle slip).
extends RefCounted

const Align = preload("res://src/rules/minigames/align.gd")

static var _memo := {}


## Every turn that gets nearer to set, as [ring, dir].
static func _better(run) -> Array:
	var mem: Dictionary = run.mem
	var geared: int = Align.GEARED[run.level - 1]
	var here: int = mem.dist[str(mem.gems)]
	var out := []
	for r in mem.gems.size():
		for dir in [-1, 1]:
			if mem.dist[str(Align.turn(mem.gems, r, dir, geared))] < here:
				out.append([r, dir])
	return out


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("gems", []).is_empty() or mem.pending:
		return ""
	var id := "%s|%d|%d" % [str(mem.gems), mem.sel, run.level]
	if not _memo.has(id):
		var best := []
		var best_cost := 99
		for o in _better(run):
			var cost: int = absi(int(o[0]) - int(mem.sel))
			if cost < best_cost:
				best_cost = cost
				best = o
		if best.is_empty():
			_memo[id] = ""
		elif best[0] < mem.sel:
			_memo[id] = "up"
		elif best[0] > mem.sel:
			_memo[id] = "down"
		else:
			_memo[id] = "right" if best[1] > 0 else "left"
	return _memo[id]
