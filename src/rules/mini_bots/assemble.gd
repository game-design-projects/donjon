## Assemble's bot: to the part whose fetching and fitting is the shortest way (marks of other shapes kept off while it carries
## one), and with it in hand to its mark. Its slip (the WATCH card's mistake) carries a part to a mark that is not its own.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Assemble = preload("res://src/rules/minigames/assemble.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}
const INF_D := 1 << 20


## The squares a part is carried across: none of the marks still empty but `except`.
static func _blocked(run, except: Vector2i) -> Dictionary:
	var out := {}
	for i in run.mem.slots.size():
		var c: Vector2i = Assemble.SLOTS[run.mem.slots[i]]
		if not run.mem.placed[i] and c != except:
			out[c] = true
	return out


## {"d": steps from `a` to `b` round `avoid`, "key": the first step}; d is INF_D when there is none.
static func _go(a: Vector2i, b: Vector2i, avoid: Dictionary) -> Dictionary:
	if a == b:
		return {"d": 0, "key": ""}
	var seen := {a: ""}
	var depth := {a: 0}
	var queue := [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or seen.has(n) or (avoid.has(n) and n != b):
				continue
			seen[n] = seen[c] if seen[c] != "" else NAMES[d]
			depth[n] = depth[c] + 1
			if n == b:
				return {"d": depth[n], "key": seen[n]}
			queue.append(n)
	return {"d": INF_D, "key": ""}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("slots", []).is_empty() or mem.pending:
		return ""
	if mem.carry >= 0:
		var mark: Vector2i = Assemble.SLOTS[mem.slots[mem.carry]]
		return _go(run.soul, mark, _blocked(run, mark)).key
	var best := ""
	var best_d := INF_D
	for i in mem.parts.size():
		if mem.placed[i]:
			continue
		var mark: Vector2i = Assemble.SLOTS[mem.slots[i]]
		var there := _go(run.soul, mem.parts[i], {})
		var home := _go(mem.parts[i], mark, _blocked(run, mark))
		var d: int = there.d + home.d
		if d < best_d and there.key != "":
			best_d = d
			best = there.key
	return best


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("slots", []).is_empty() or mem.pending:
		return ""
	if mem.carry >= 0:
		var best := ""
		var best_d := INF_D
		for i in mem.slots.size():
			if i == mem.carry or mem.placed[i]:
				continue
			var mark: Vector2i = Assemble.SLOTS[mem.slots[i]]
			var r := _go(run.soul, mark, _blocked(run, mark))
			if r.d < best_d and r.key != "":
				best_d = r.d
				best = r.key
		return best
	var near := ""
	var near_d := INF_D
	for i in mem.parts.size():
		if mem.placed[i]:
			continue
		var r := _go(run.soul, mem.parts[i], {})
		if r.d < near_d and r.key != "":
			near_d = r.d
			near = r.key
	return near
