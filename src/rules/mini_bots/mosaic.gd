## Mosaic's bot: it has seen the rule: walk under the shape that fills the marked place, and send it up. Its slip (the WATCH
## card's mistake) sends the next shape of the tray instead.
extends RefCounted

const Mosaic = preload("res://src/rules/minigames/mosaic.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	return _go(run, Mosaic.answer(mem))


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play":
		return ""
	return _go(run, (Mosaic.answer(mem) + 1) % int(mem.k))


static func _go(run, shape: int) -> String:
	var col: int = Mosaic.tray_col(shape, run.mem.k)
	if run.soul.x < col:
		return "right"
	if run.soul.x > col:
		return "left"
	return "up"
