## Grand tour's bot: the first slide of a shortest tour (GrandTour.solve), pressed as one arrow or as the two of a diagonal. Its slip
## (the WATCH card's mistake) slides about touching no new flag, until the board's moves run out.
extends RefCounted

const GrandTour = preload("res://src/rules/minigames/grandtour.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	var d: Vector2i = GrandTour.solve(mem.flags, run.soul, GrandTour.mask_of(run))[1]
	if d == Vector2i.ZERO:
		return ""
	var diagonal: bool = d.x != 0 and d.y != 0
	var p: Vector2i = mem.pending
	if p != Vector2i.ZERO:
		if diagonal and (p == Vector2i(d.x, 0) or p == Vector2i(0, d.y)):
			return MiniGrid.NAMES[d - p]
		return "" # a key is waiting to be told as a slide of its own
	if diagonal:
		return MiniGrid.NAMES[Vector2i(0, d.y)]
	return MiniGrid.NAMES[d]


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or mem.pending != Vector2i.ZERO:
		return ""
	for d in MiniGrid.DIRS:
		var sl: Array = GrandTour.slide(run.soul, d)
		if sl[0] != run.soul and not sl[1].any(func(c): return mem.flags.has(c) and not mem.got.has(c)):
			return MiniGrid.NAMES[d]
	return ""
