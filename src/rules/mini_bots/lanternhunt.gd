## Lantern hunt's bot: walk to an egg it can see; with none in sight, to the nearest square its light has not passed over.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const LanternHunt = preload("res://src/rules/minigames/lanternhunt.gd")


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("eggs"):
		return ""
	var goal := Vector2i(-1, -1)
	var best := 1 << 20
	for e in mem.eggs:
		if LanternHunt.lit(run, e, t):
			var d: int = absi(e.x - run.soul.x) + absi(e.y - run.soul.y)
			if d < best:
				best = d
				goal = e
	if goal.x < 0:
		for k in Dodge.COLS * Dodge.ROWS:
			if mem.seen.has(k):
				continue
			var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
			var d: int = absi(c.x - run.soul.x) + absi(c.y - run.soul.y)
			if d < best:
				best = d
				goal = c
	if goal.x < 0:
		return ""
	if goal.x != run.soul.x:
		return "right" if goal.x > run.soul.x else "left"
	if goal.y != run.soul.y:
		return "down" if goal.y > run.soul.y else "up"
	return ""
