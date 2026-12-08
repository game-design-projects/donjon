## Magnet's bot: the shortest run of steps that puts the ball on the pad without it clamping on (Magnet.solve), laid with the layout
## and searched afresh from a state off it.
extends RefCounted

const Magnet = preload("res://src/rules/minigames/magnet.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("plan") or mem.won or mem.clamped or mem.misses >= Magnet.MISSES:
		return ""
	var id := Magnet._id(run.soul, mem.ball)
	if not mem.plan.has(id):
		for p in Magnet.solve(run.blocked, mem.pad, run.soul, mem.ball, 12):
			mem.plan[p.key] = p.move
	return mem.plan.get(id, "")
