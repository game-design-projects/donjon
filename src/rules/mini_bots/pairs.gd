## Pairs' bot: someone who remembers every thing turned over so far. A first thing turned: go to its twin if it has been seen, else
## to the nearest thing not yet seen. None turned: go to a known twin pair if there is one, else to the nearest thing not yet
## seen. It never steps on a face-down thing it does not mean to turn. Its slip (the WATCH card's mistake) turns things it knows
## are no pair.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Pairs = preload("res://src/rules/minigames/pairs.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("tiles") or mem.pending:
		return ""
	var target := _target(run, false)
	return _step(run, target) if target >= 0 else ""


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("tiles") or mem.pending:
		return ""
	var target := _target(run, true)
	return _step(run, target) if target >= 0 else ""


## The tile to go to: the twin of the one turned (known), else the nearest unseen; `wrong` goes for one known to be no twin.
static func _target(run, wrong: bool) -> int:
	var mem: Dictionary = run.mem
	var first := -1
	if mem.open.size() == 1:
		first = mem.open[0]
	if first >= 0:
		var shape: int = mem.tiles[first].shape
		for j in mem.seen:
			if j != first and mem.tiles[j].state == 0 and (mem.tiles[j].shape == shape) != wrong:
				return j # its twin, or (slipping) one known to be no twin
		return _nearest_down(run) if wrong else _nearest_unseen(run)
	if not wrong:
		for a in mem.seen:
			for b in mem.seen:
				if a < b and mem.tiles[a].state == 0 and mem.tiles[b].state == 0 and mem.tiles[a].shape == mem.tiles[b].shape:
					return a
	return _nearest_down(run) if wrong else _nearest_unseen(run)


static func _nearest_unseen(run) -> int:
	var mem: Dictionary = run.mem
	var best := -1
	var best_d := 1 << 20
	for i in mem.tiles.size():
		if mem.tiles[i].state == 0 and not mem.seen.has(i):
			var d: int = absi(mem.tiles[i].at.x - run.soul.x) + absi(mem.tiles[i].at.y - run.soul.y)
			if d < best_d:
				best_d = d
				best = i
	return best if best >= 0 else _nearest_down(run)


static func _nearest_down(run) -> int:
	var mem: Dictionary = run.mem
	var best := -1
	var best_d := 1 << 20
	for i in mem.tiles.size():
		if mem.tiles[i].state == 0:
			var d: int = absi(mem.tiles[i].at.x - run.soul.x) + absi(mem.tiles[i].at.y - run.soul.y)
			if d < best_d:
				best_d = d
				best = i
	return best


## The first step of a shortest walk to tile `i` that turns nothing else over.
static func _step(run, i: int) -> String:
	var mem: Dictionary = run.mem
	var goal: Vector2i = mem.tiles[i].at
	var first := {run.soul: ""}
	var queue := [run.soul]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in NAMES:
			var n: Vector2i = c + d
			if not Dodge.in_box(n.x, n.y) or first.has(n):
				continue
			var k := Pairs.tile_at(mem, n)
			if k >= 0 and mem.tiles[k].state == 0 and n != goal:
				continue
			first[n] = first[c] if first[c] != "" else NAMES[d]
			if n == goal:
				return first[n]
			queue.append(n)
	return ""
