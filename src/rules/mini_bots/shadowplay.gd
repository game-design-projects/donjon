## Shadow play's bot: walk the lamp to the nearest square that throws a pillar's shadow over the sleeper, and stay.
extends RefCounted

const MiniGrid = preload("res://src/rules/mini_grid.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	var walls := MiniGrid.walls_of(run)
	walls[mem.sleeper] = true
	return MiniGrid.first_key(run.soul, mem.good, walls)
