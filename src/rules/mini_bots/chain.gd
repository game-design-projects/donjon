## Chain's bot: stand beside the leftmost gap of the track and push toward it, gap after gap. Its slip (the WATCH card's mistake) sets
## a stone where it does no good: on the track, clear of the stones.
extends RefCounted

const Chain = preload("res://src/rules/minigames/chain.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "set" or mem.hand == 0:
		return ""
	var gaps: Array = Chain.gaps_of(run)
	if gaps.is_empty():
		return ""
	return _set_at(run, int(gaps.min()))


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "set" or mem.hand == 0:
		return ""
	var xs: Array = mem.stones.keys()
	var inside: Array = Chain.gaps_of(run)
	for x in range(1, 7):
		if not mem.stones.has(x) and not inside.has(x) and (x < xs.min() - 1 or x > xs.max() + 1):
			return _set_at(run, x)
	for x in range(1, 7):
		if not mem.stones.has(x) and not inside.has(x):
			return _set_at(run, x)
	return ""


## The key toward setting a stone at column `x` of the track: walk to the square beside it (on your side), then push.
static func _set_at(run, col: int) -> String:
	var row: int = run.mem.row
	var side: int = row - 1 if run.soul.y < row else row + 1
	var stand := Vector2i(col, side)
	if run.soul == stand:
		return "down" if side < row else "up"
	var walls := {}
	for c in 7:
		walls[Vector2i(c, row)] = true # the track: walked beside, not on
	return MiniGrid.first_key(run.soul, {stand: true}, walls)
