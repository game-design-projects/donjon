## Bridge's bot: the first step of the way over that needs the fewest planks (a bridged crack costs none). Its slip is the usual
## one: standing still while the time runs out.
extends RefCounted

const Bridge = preload("res://src/rules/minigames/bridge.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "cross":
		return ""
	return Bridge.step(mem, run.soul)
