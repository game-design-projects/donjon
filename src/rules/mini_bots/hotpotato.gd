## Hot potato's bot: throw it to a side where nobody stands (nor is walking in). Its slip (the WATCH card's mistake) throws it at
## someone.
extends RefCounted

const HotPotato = preload("res://src/rules/minigames/hotpotato.gd")
const NAMES := ["up", "right", "down", "left"]


static func key(run, t: float) -> String:
	if run.mem.get("phase", "") != "fuse":
		return ""
	for side in 4:
		if not HotPotato.there(run, side, t + HotPotato.WALK_MS) and not HotPotato.there(run, side, t):
			return NAMES[side]
	return ""


static func slip(run, t: float) -> String:
	if run.mem.get("phase", "") != "fuse":
		return ""
	for side in 4:
		if HotPotato.there(run, side, t):
			return NAMES[side]
	return ""
