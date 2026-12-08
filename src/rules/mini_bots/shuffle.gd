## Shuffle's bot: it knows how far every state is from the picture (Shuffle.left) and slides to a neighbour one nearer.
extends RefCounted

const Shuffle = preload("res://src/rules/minigames/shuffle.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _memo := {}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("tiles") or mem.solved:
		return ""
	var id := Shuffle.text_of(mem.tiles)
	if not _memo.has(id):
		_memo[id] = _best(mem.tiles)
	return _memo[id]


static func _best(tiles: Array) -> String:
	var here := Shuffle.left(tiles)
	var g: int = tiles.find(0)
	for d in NAMES:
		var to: Vector2i = Vector2i(g % 3, g / 3) + d
		if to.x < 0 or to.y < 0 or to.x > 2 or to.y > 2:
			continue
		var next: Array = tiles.duplicate()
		next[g] = next[to.y * 3 + to.x]
		next[to.y * 3 + to.x] = 0
		if Shuffle.left(next) == here - 1:
			return NAMES[d]
	return ""
