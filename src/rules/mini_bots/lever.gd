## Lever's bot: slide the stone to a place where the throw lands on the ledge, then stamp. Its slip (the WATCH card's mistake)
## stamps with the stone one square too far from the boulder.
extends RefCounted

const Lever = preload("res://src/rules/minigames/lever.gd")


static func key(run, _t: float) -> String:
	return _to(run, _best(run))


static func slip(run, _t: float) -> String:
	var f := _best(run)
	return _to(run, mini(f + 1, Lever.BAR - 1) if f >= 0 else -1)


static func _best(run) -> int:
	var mem: Dictionary = run.mem
	if not mem.has("f") or mem.flying:
		return -1
	var best := -1
	for f in range(1, Lever.BAR):
		if Lever.lands(run, Lever.throw_of(f, mem.w)) and (best < 0 or absi(f - int(mem.f)) < absi(best - int(mem.f))):
			best = f
	return best


static func _to(run, f: int) -> String:
	if f < 0:
		return ""
	if f < int(run.mem.f):
		return "left"
	if f > int(run.mem.f):
		return "right"
	return "up"
