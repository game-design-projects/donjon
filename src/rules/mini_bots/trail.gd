## Slime trail's bot: walk a path over every square once (Trail.cover_path) from where this go began, square by square.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Trail = preload("res://src/rules/minigames/trail.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
static var _plans := {}


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("patch") or t - float(mem.shone_at) < Trail.SHINE_MS:
		return ""
	var stones := {}
	for k in run.blocked:
		stones[k] = true
	var plan_key := "%s %s" % [str(mem.patch.keys()), mem.from]
	if not _plans.has(plan_key):
		_plans[plan_key] = Trail.cover_path(mem.patch, stones, mem.from)
	var path: Array = _plans[plan_key]
	var i := path.find(run.soul)
	if i < 0 or i + 1 >= path.size():
		return ""
	return NAMES.get(path[i + 1] - run.soul, "")


## The WATCH card's mistake: step back the way it came, onto its own wet trail.
static func slip(run, t: float) -> String:
	var right := key(run, t)
	return {"up": "down", "down": "up", "left": "right", "right": "left"}.get(right, "")
