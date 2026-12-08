## Antidote's bot: the nearest herb of the shape the recipe wants next, round the others. Its slip (the WATCH card's mistake) walks to
## the nearest herb that is not wanted.
extends RefCounted

const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Antidote = preload("res://src/rules/minigames/antidote.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	var goals: Dictionary = Antidote.wanted_cells(run)
	var walls := {}
	for c in mem.herbs:
		if not goals.has(c):
			walls[c] = true
	return MiniGrid.first_key(run.soul, goals, walls)


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or mem.gathered >= mem.recipe.size():
		return ""
	var wanted: Dictionary = Antidote.wanted_cells(run)
	var goals := {}
	for c in mem.herbs:
		if not wanted.has(c):
			goals[c] = true
	var best := ""
	var best_d := 99
	for c in goals:
		var walls := goals.duplicate()
		walls.merge(wanted)
		walls.erase(c)
		var d: int = MiniGrid.steps(run.soul, {c: true}, walls)
		if d >= 0 and d < best_d:
			best_d = d
			best = MiniGrid.first_key(run.soul, {c: true}, walls)
	return best
