## Cairn's bot: drop when the sliding stone lies right over the stone below (or, narrower, wholly over it).
extends RefCounted


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("layers") or t < float(mem.wait) or mem.get("restart", false):
		return ""
	var top: Dictionary = mem.layers.back()
	if int(mem.x) >= int(top.x) and int(mem.x) + int(mem.w) <= int(top.x) + int(top.w):
		return "down"
	return ""
