## Which is me's bot: it knows which one it is, and takes the first step of the shortest way to the door round the others and the
## rocks.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const WhichIsMe = preload("res://src/rules/minigames/whichisme.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("figs", []).is_empty() or mem.pending:
		return ""
	var me: Vector2i = mem.figs[mem.me]
	var others: Array = mem.figs.filter(func(c): return c != me)
	var seen := {me: ""}
	var queue := [me]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or run.blocked.has(Dodge.index(n.x, n.y)) or others.has(n) or seen.has(n):
				continue
			var first: String = seen[c] if seen[c] != "" else NAMES[d]
			if n == mem.door:
				return first
			seen[n] = first
			queue.append(n)
	return ""
