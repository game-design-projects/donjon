## Ricochet's bot: find the nearest square of the floor with a throw that hits the purse, walk there, throw. Its slip (the
## WATCH card's mistake) throws the other way.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Ricochet = preload("res://src/rules/minigames/ricochet.gd")


static func key(run, t: float) -> String:
	var plan := _plan(run, t)
	return "" if plan.is_empty() else plan[0]


static func slip(run, t: float) -> String:
	var plan := _plan(run, t)
	if plan.is_empty():
		return ""
	if plan[0] == "up":
		return "down"
	if plan[0] == "down":
		return "up"
	return plan[0]


static func _plan(run, t: float) -> Array:
	var mem: Dictionary = run.mem
	if not mem.has("purse") or mem.lands < INF or t - float(mem.thrown_at) < Ricochet.REST_MS:
		return []
	var best := -1
	var best_way := 0
	for c in Dodge.COLS:
		for way in [1, -1]:
			if Ricochet.path(Vector2i(c, Ricochet.ROW), way, mem.crates).has(mem.purse):
				var p: Array = Ricochet.path(Vector2i(c, Ricochet.ROW), way, mem.crates)
				if p.back() != mem.purse and p.find(mem.purse) < 0:
					continue
				if best < 0 or absi(c - run.soul.x) < absi(best - run.soul.x):
					best = c
					best_way = way
	if best < 0:
		return []
	if best < run.soul.x:
		return ["left"]
	if best > run.soul.x:
		return ["right"]
	return ["up" if best_way > 0 else "down"]
