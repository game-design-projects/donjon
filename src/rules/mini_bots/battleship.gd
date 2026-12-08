## Battleship's bot: it fires where most of the ships that could still be there would lie, counting a ship that would explain
## a hit already scored far above the rest, nearest the sights first. Its slip (the WATCH card's mistake) fires and fires at the
## same square, wasting the shots.
extends RefCounted

const Battleship = preload("res://src/rules/minigames/battleship.gd")

static var _memo := {}


static func _placements() -> Array:
	var out := []
	var n: int = Battleship.SIDE
	for y in n:
		for x in n:
			if x + 1 < n:
				out.append([y * n + x, y * n + x + 1])
			if y + 1 < n:
				out.append([y * n + x, (y + 1) * n + x])
	return out


## The square worth firing at, by how many placements of a ship that fit what is known cover it; [] when nothing is left to find.
static func _target(run) -> int:
	var mem: Dictionary = run.mem
	var n: int = Battleship.SIDE
	var sunk_cells := {}
	for i in mem.ships.size():
		if mem.sunk[i]:
			for c in mem.ships[i]:
				sunk_cells[c] = true
	var weight := []
	weight.resize(n * n)
	weight.fill(0.0)
	for p in _placements():
		if p.any(func(c): return mem.board[c] == 1 or sunk_cells.has(c)):
			continue
		var hits := 0
		for c in p:
			hits += 1 if mem.board[c] == 2 else 0
		var w := 1.0 + 25.0 * hits
		for c in p:
			if mem.board[c] == 0:
				weight[c] += w
	var best := -1
	var best_v := 0.0
	var best_press := 99
	for k in n * n:
		if mem.board[k] != 0 or weight[k] <= 0.0:
			continue
		var press := _presses(int(mem.cx), int(mem.cy), k % n, k / n)
		if weight[k] > best_v + 0.01 or (absf(weight[k] - best_v) <= 0.01 and press < best_press):
			best = k
			best_v = weight[k]
			best_press = press
	return best


static func _presses(cx: int, cy: int, tx: int, ty: int) -> int:
	var n: int = Battleship.SIDE
	var right: int = posmod(tx - cx, n)
	return mini(right, n - right) + posmod(ty - cy, n)


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("board", []).is_empty() or mem.pending:
		return ""
	var id := "%s|%d|%d" % [str(mem.board), mem.cx, mem.cy]
	if not _memo.has(id):
		_memo[id] = _choose(run)
	return _memo[id]


static func _choose(run) -> String:
	var mem: Dictionary = run.mem
	var n: int = Battleship.SIDE
	var k := _target(run)
	if k < 0:
		return "up"
	var tx: int = k % n
	var ty: int = k / n
	if tx != mem.cx:
		return "right" if posmod(tx - int(mem.cx), n) <= n / 2 else "left"
	if ty != mem.cy:
		return "down"
	return "up"


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("board", []).is_empty() or mem.pending:
		return ""
	return "up"
