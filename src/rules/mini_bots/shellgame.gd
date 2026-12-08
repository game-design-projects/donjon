## Shell game's bot: it has followed the coin's cup; it points at it and lifts it. Its slip (the WATCH card's mistake) lifts the
## cup beside it.
extends RefCounted

const ShellGame = preload("res://src/rules/minigames/shellgame.gd")


static func key(run, _t: float) -> String:
	return _toward(run, ShellGame.coin_place(run)) if run.mem.get("phase", "") == "choose" else ""


static func slip(run, _t: float) -> String:
	if run.mem.get("phase", "") != "choose":
		return ""
	var wrong: int = ShellGame.coin_place(run) + (1 if ShellGame.coin_place(run) == 0 else -1)
	return _toward(run, wrong)


static func _toward(run, place: int) -> String:
	var at: int = int(run.mem.point)
	if place < at:
		return "left"
	if place > at:
		return "right"
	return "up"
