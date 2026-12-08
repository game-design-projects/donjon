## Burrows' bot: the burrows that must be stamped are worked out from the board (Burrows.solution); go to the nearest by the
## lanes (never stepping on a burrow it does not mean to stamp) and step onto it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Burrows = preload("res://src/rules/minigames/burrows.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("board") or mem.pending or int(mem.board) == 0:
		return ""
	var set: int = Burrows.solution(mem.board)
	var goals := {}
	for b in 9:
		if set & (1 << b):
			goals[Burrows.square_of(b)] = true
	var first := {run.soul: ""}
	var queue := [run.soul]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or first.has(n):
				continue
			if Burrows.burrow_at(n) >= 0 and not goals.has(n):
				continue
			first[n] = first[c] if first[c] != "" else NAMES[d]
			if goals.has(n):
				return first[n]
			queue.append(n)
	return ""
