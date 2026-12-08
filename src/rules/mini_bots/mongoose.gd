## Mongoose's bot: while the cobra follows and rears, stand behind a rock; while it reels, walk round the rock and bite its head.
extends RefCounted

const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Mongoose = preload("res://src/rules/minigames/mongoose.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("rocks"):
		return ""
	var walls := {}
	for r in mem.rocks:
		walls[r] = true
	match str(mem.phase):
		"track", "lock":
			var cells: Dictionary = Mongoose.shield_cells(mem.rocks)
			return MiniGrid.first_key(run.soul, cells, walls)
		"stun":
			return MiniGrid.first_key(run.soul, {Mongoose.head_cell(run): true}, walls)
	return ""
