## Getaway's bot: a search over its steps and the guards' answers (Getaway.chase, every EVERY steps) for the shortest way to the
## door that no guard reaches first; it steps the first step of it. Without one it keeps as far from the guards as it can.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Getaway = preload("res://src/rules/minigames/getaway.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
const MOST := 2500 # states looked at, at the most
static var _memo := {}


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("guards") or t - float(mem.away_at) < Getaway.AWAY_MS or mem.get("pending_lay", false):
		return ""
	var steps := int(mem.get("steps", 0))
	var id := "%s|%s|%s|%d|%d" % [run.soul, str(mem.guards), mem.door, steps % Getaway.EVERY, hash(run.blocked.keys())]
	if not _memo.has(id):
		_memo[id] = _search(run, steps)
	return _memo[id]


static func _search(run, steps: int) -> String:
	var mem: Dictionary = run.mem
	var start := [run.soul, mem.guards.duplicate(), steps % Getaway.EVERY, ""]
	var queue := [start]
	var seen := {"%s%s%d" % [run.soul, str(mem.guards), steps % Getaway.EVERY]: true}
	var looked := 0
	while not queue.is_empty() and looked < MOST:
		var s: Array = queue.pop_front()
		looked += 1
		for d in NAMES:
			var to: Vector2i = s[0] + d
			if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)) or s[1].has(to):
				continue
			var first: String = s[3] if s[3] != "" else NAMES[d]
			if to == mem.door:
				return first
			var parity: int = (s[2] + 1) % Getaway.EVERY
			var guards: Array = s[1]
			if parity == 0:
				var moved := []
				for g in guards:
					var n := Getaway.chase(run, g, to)
					moved.append(n if not moved.has(n) else g)
				guards = moved
			if guards.has(to):
				continue
			var k := "%s%s%d" % [to, str(guards), parity]
			if seen.has(k):
				continue
			seen[k] = true
			queue.append([to, guards, parity, first])
	# no way through found: the step that keeps furthest from the guards
	var best := ""
	var best_v := -INF
	for d in NAMES:
		var to: Vector2i = run.soul + d
		if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)) or mem.guards.has(to):
			continue
		var v := 0.0
		for g in mem.guards:
			v += minf(6.0, float(Getaway.dist(run, g, to)))
		if v > best_v:
			best_v = v
			best = NAMES[d]
	return best


## The WATCH card's mistake: walk toward the nearest guard.
static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("guards") or mem.guards.is_empty() or mem.get("pending_lay", false):
		return ""
	var g: Vector2i = mem.guards[0]
	if g.x != run.soul.x:
		return "right" if g.x > run.soul.x else "left"
	return "down" if g.y > run.soul.y else "up"
