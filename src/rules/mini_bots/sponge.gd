## Sponge's bot: soak the nearest puddle; wring at the drain when the sponge is full, when the drain is nearer than any puddle, or
## when no puddle is left.
extends RefCounted

const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Sponge = preload("res://src/rules/minigames/sponge.gd")


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("puddles") or t < float(mem.ready_at):
		return ""
	var drain := {mem.drain: true}
	var goals := {}
	for p in mem.puddles:
		goals[p] = true
	var load: int = mem.load
	if load >= Sponge.CAPACITY or goals.is_empty():
		return MiniGrid.first_key(run.soul, drain, {})
	if load > 0 and MiniGrid.steps(run.soul, drain, {}) < MiniGrid.steps(run.soul, goals, {}) and load >= 2:
		return MiniGrid.first_key(run.soul, drain, {})
	return MiniGrid.first_key(run.soul, goals, {})
