## Safe square's bot: walk to the nearest square no queen reaches, round the queens, and stand there.
extends RefCounted

const MiniGrid = preload("res://src/rules/mini_grid.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "decide":
		return ""
	var walls := {}
	for q in mem.queens:
		walls[q] = true
	return MiniGrid.first_key(run.soul, mem.safe, walls)
