## Keyring's bot: point at the key whose teeth are the lock's, and try it. Its slip (the WATCH card's mistake) tries the key beside it.
extends RefCounted


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	return _toward(mem, int(mem.right))


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return ""
	var right: int = mem.right
	return _toward(mem, right + 1 if right + 1 < mem.keys.size() else right - 1)


static func _toward(mem: Dictionary, i: int) -> String:
	if i < int(mem.point):
		return "left"
	if i > int(mem.point):
		return "right"
	return "up"
