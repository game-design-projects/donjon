## What the party can see from where it stands, for the automap: every cell the camera has in its field of view with a clear
## line over the floor, and always the cells straight ahead, as far as the corridor runs. This is worked out on the floor
## plan, so it is the same with no window. The 3D set shows every monster and lets the walls hide them; it only asks here
## whether a monster's name tag has a line to it (sees_body).
extends RefCounted

const FloorMap = preload("res://src/rules/floor_map.gd")

const RANGE := 12 # the farthest a cell can be seen, along either axis: the classic floor fits inside it, so a big one costs no more
const STEP := 0.1 # how finely a line used to be sampled: tools check clear_line against that, cell by cell it is the same line
const SAMPLE_REACH := 0.57 # a sample point is at most this far from the middle of its cell (0.4 in each axis)
const BACK := 0.2 # how far behind the middle of your cell the camera stands, in cells (stage.gd stands it there)
const VIEW_TAN := 1.0493 # the camera's field of view: tan of half its width, for FOV 68 at 448:288 (tools/view_test.gd checks it)
static var view_tan := VIEW_TAN # how wide the camera sees now (the scene sets it, as wide as the picture is)

const SAMPLES := [Vector2(0, 0), Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, 0.4)] # where in a cell a line may end, from its middle
const BODY_SAMPLES := [Vector2(0, 0), Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(-0.2, 0.2), Vector2(0.2, 0.2)] # where a monster's body is, from the middle of its cell


## The cells straight ahead, nearest first, starting with your own, until a wall.
static func ahead(floor_map, from: Vector2i, facing: int) -> Array:
	var out := [from]
	var c: Vector2i = from
	while true:
		c += FloorMap.DIRS[facing]
		if not floor_map.is_open(c):
			break
		out.append(c)
	return out


## The cells the camera sees from `from`, your own among them: some sample point of the cell is inside its field of view, and
## a straight line from the middle of your cell reaches that point over open floor only.
static func sight(floor_map, from: Vector2i, facing: int) -> Array:
	var fwd := Vector2(FloorMap.DIRS[facing])
	var side := fwd.orthogonal()
	var mid := Vector2(from) + Vector2(0.5, 0.5)
	var eye := mid - fwd * BACK
	var grid: Array = floor_map.grid
	var out := [from]
	for y in range(maxi(0, from.y - RANGE), mini(grid.size(), from.y + RANGE + 1)):
		var row: Array = grid[y]
		for x in range(maxi(0, from.x - RANGE), mini(row.size(), from.x + RANGE + 1)):
			if row[x] != 1 or (x == from.x and y == from.y):
				continue
			var centre := Vector2(x + 0.5, y + 0.5)
			# the cell's middle decides first: no sample point (at most 0.4 off in each axis) can be in view when the middle is
			# farther out than that margin allows, so the five samples and their lines are only worked out for cells near the view
			var rel := centre - eye
			var zc := rel.dot(fwd)
			if zc + SAMPLE_REACH <= 0.0 or absf(rel.dot(side)) - SAMPLE_REACH > (zc + SAMPLE_REACH) * view_tan:
				continue
			for o in SAMPLES:
				var p: Vector2 = centre + o
				var z := (p - eye).dot(fwd)
				if z > 0.0 and absf((p - eye).dot(side)) <= z * view_tan and clear_line(floor_map, mid, p):
					out.append(Vector2i(x, y))
					break
	return out


## Whether a straight line from a point of the floor plan (a cell spans x..x+1, y..y+1) reaches any sample point of `cell`.
static func reaches(floor_map, from: Vector2, cell: Vector2i) -> bool:
	var centre := Vector2(cell) + Vector2(0.5, 0.5)
	for o in SAMPLES:
		if clear_line(floor_map, from, centre + o):
			return true
	return false


## Whether a straight line from a point of the floor plan reaches what stands in the middle of `cell`, which is less than the cell's
## far corner showing: a name over something asks this, so that no name hangs over a wall with nothing under it.
static func sees_body(floor_map, from: Vector2, cell: Vector2i) -> bool:
	var centre := Vector2(cell) + Vector2(0.5, 0.5)
	for o in BODY_SAMPLES:
		if clear_line(floor_map, from, centre + o):
			return true
	return false


## Whether open floor lies all the way between two points of the floor plan, with none of `blocked`'s cells on the way (a
## hunter's eye, rules/roaming.gd, cannot see across a pad; the camera's can).
static func clear_line(floor_map, a: Vector2, b: Vector2, blocked: Dictionary = {}) -> bool:
	# walks the grid cell by cell (Amanatides-Woo) instead of sampling every STEP: the same answer for a line that crosses a
	# cell, in a dozen steps instead of a hundred. A line that passes exactly through a corner goes on to the cell across it.
	var grid: Array = floor_map.grid
	var cx := floori(a.x)
	var cy := floori(a.y)
	var ex := floori(b.x)
	var ey := floori(b.y)
	var dx := b.x - a.x
	var dy := b.y - a.y
	var step_x := 1 if dx > 0.0 else -1
	var step_y := 1 if dy > 0.0 else -1
	var t_dx := absf(1.0 / dx) if dx != 0.0 else INF
	var t_dy := absf(1.0 / dy) if dy != 0.0 else INF
	var t_x := ((cx + 1 - a.x) if dx > 0.0 else (a.x - cx)) * t_dx if dx != 0.0 else INF
	var t_y := ((cy + 1 - a.y) if dy > 0.0 else (a.y - cy)) * t_dy if dy != 0.0 else INF
	var left := absi(ex - cx) + absi(ey - cy) + 1
	while true:
		if cy < 0 or cy >= grid.size():
			return false
		var row: Array = grid[cy]
		if cx < 0 or cx >= row.size() or row[cx] != 1:
			return false
		if not blocked.is_empty() and blocked.has(Vector2i(cx, cy)):
			return false
		if (cx == ex and cy == ey) or left <= 0:
			return true
		left -= 1
		if absf(t_x - t_y) < 1e-9:
			cx += step_x
			cy += step_y
			t_x += t_dx
			t_y += t_dy
		elif t_x < t_y:
			cx += step_x
			t_x += t_dx
		else:
			cy += step_y
			t_y += t_dy
	return true
