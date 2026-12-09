## A fold seam joins two corridors that already have a safe walk between them.
## The Old Stone's three marks and the later folding survey give players a way to read it.
extends RefCounted

const FloorMap = preload("res://src/rules/floor_map.gd")
const Investigation = preload("res://src/rules/investigation.gd")

## Touching a joint changes only run state. The view and log decide how to tell it.
static func touch(s) -> Dictionary:
	var joint: Dictionary = s.floor_map.seam
	var result := {"first": not joint.heard, "evidence": false, "crew": "", "rock": "", "opened": false}
	if result.first:
		joint.heard = true
		if s.depth == 2:
			result.evidence = Investigation.collect(s, "three_knocks")
		for ally in s.allies:
			if ally.species == "bandit" and ally.loyalty >= 25.0:
				result.crew = ally.name
				ally.loyalty = maxf(0.0, ally.loyalty - 2.0)
				break
	for ally in s.allies:
		if ally.species == "rock" and ally.loyalty >= 45.0:
			result.rock = ally.name
			ally.loyalty = minf(100.0, ally.loyalty + 3.0)
			s.floor_map.break_wall(joint.cell)
			result.opened = true
			return result
	joint.knocks += 1
	var need := 2 if s.evidence.has("fold_diagram") else 3
	if joint.knocks >= need:
		s.floor_map.break_wall(joint.cell)
		result.opened = true
	return result

static func place(f, depth: int) -> void:
	if depth not in [2, 4, 5]:
		return
	var reach := _reachable(f, f.start)
	var best := -1
	var chosen := Vector2i.ZERO
	for y in range(2, f.size - 2):
		for x in range(2, f.size - 2):
			var wall := Vector2i(x, y)
			if f.grid[y][x] != 0:
				continue
			for axis in [0, 1]:
				var a: Vector2i = wall + FloorMap.DIRS[axis]
				var b: Vector2i = wall + FloorMap.DIRS[axis + 2]
				if not reach.has(a) or not reach.has(b):
					continue
				if a == f.stairs or b == f.stairs or a == f.start or b == f.start:
					continue
				if f.in_the_way(a) or f.in_the_way(b):
					continue
				if f.monster_at(a) != null or f.monster_at(b) != null:
					continue
				var distance := _distance(f, a, b)
				if distance < 8:
					continue
				var score: int = distance * 100 + posmod(x * 47 + y * 31 + f.seed_value, 97)
				if score > best:
					best = score
					chosen = wall
	if best >= 0:
		f.seam = {"cell": chosen, "knocks": 0, "heard": false}

static func _reachable(f, origin: Vector2i) -> Dictionary:
	var seen := {origin: true}
	var queue: Array[Vector2i] = [origin]
	var index := 0
	while index < queue.size():
		var at: Vector2i = queue[index]
		index += 1
		for d in FloorMap.DIRS:
			var next: Vector2i = at + d
			if f.is_open(next) and not f.in_the_way(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen

static func _distance(f, origin: Vector2i, target: Vector2i) -> int:
	var distance := {origin: 0}
	var queue: Array[Vector2i] = [origin]
	var index := 0
	while index < queue.size():
		var at: Vector2i = queue[index]
		index += 1
		if at == target:
			return int(distance[at])
		for d in FloorMap.DIRS:
			var next: Vector2i = at + d
			if f.is_open(next) and not f.in_the_way(next) and not distance.has(next):
				distance[next] = int(distance[at]) + 1
				queue.append(next)
	return -1
