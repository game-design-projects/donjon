## Defuse's bot: it has traced the wire from the bomb back to its start; it moves the cutters there and cuts. Its slip (the WATCH
## card's mistake) cuts the wire beside it.
extends RefCounted


static func key(run, _t: float) -> String:
	return _to(run, int(run.mem.get("answer", 0)))


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	return _to(run, (int(mem.get("answer", 0)) + 1) % maxi(1, int(mem.get("n", 3))))


static func _to(run, lane: int) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "pick":
		return ""
	if lane < int(mem.pick):
		return "up"
	if lane > int(mem.pick):
		return "down"
	return "right"
