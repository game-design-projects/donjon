## Beachcomb's bot: take the nearest shell it can fetch and be back from before the sea reaches any square of the way (its steps
## reckoned slower than a hand's); with none that is safe, keep what it carries on the strip. Its slip (the WATCH card's mistake)
## wades in.
extends RefCounted

const Beachcomb = preload("res://src/rules/minigames/beachcomb.gd")

const STEP_MS := 135.0 # what the bot reckons a step takes
const MARGIN_MS := 150.0


## The squares of the way from `a` to `b`: along the row first, then up or down the column.
static func _way(a: Vector2i, b: Vector2i) -> Array:
	var out := []
	var c := a
	while c.x != b.x:
		c.x += 1 if b.x > c.x else -1
		out.append(c)
	while c.y != b.y:
		c.y += 1 if b.y > c.y else -1
		out.append(c)
	return out


## Whether every square of `way`, walked from now, is dry when it is stepped on and a moment after.
static func _safe(run, way: Array, t: float, from_step: int) -> bool:
	for j in way.size():
		var at: float = (from_step + j + 1) * STEP_MS
		if Beachcomb.wet_in(run, way[j].x, t) < at + MARGIN_MS:
			return false
	return true


static func _go(run, to: Vector2i) -> String:
	var way := _way(run.soul, to)
	if way.is_empty():
		return ""
	var d: Vector2i = way[0] - run.soul
	return {Vector2i(1, 0): "right", Vector2i(-1, 0): "left", Vector2i(0, 1): "down", Vector2i(0, -1): "up"}[d]


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("shells"):
		return ""
	var best := Vector2i(-1, -1)
	var best_d := 1 << 20
	for s in mem.shells:
		var out := _way(run.soul, s)
		if out.size() >= best_d:
			continue
		var back := _way(s, Vector2i(0, s.y))
		if _safe(run, out + back, t, 0):
			best = s
			best_d = out.size()
	if best.x >= 0:
		return _go(run, best)
	if run.soul.x > 0:
		return _go(run, Vector2i(0, run.soul.y))
	return ""


static func slip(run, _t: float) -> String:
	return "right"
