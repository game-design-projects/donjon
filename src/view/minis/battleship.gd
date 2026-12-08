## Battleship's picture (rules/minigames/battleship.gd): a square of sea four by four in the middle of the box, each square
## a patch of water in the monster's colour; a miss a ring of splash, a hit a burst of sparks, a sunk ship laid dark over its
## squares with the monster's colour round it; your sights, brackets round the square with your soul in it; the shots you have
## left as a row of balls along the foot.
extends RefCounted

const Battleship = preload("res://src/rules/minigames/battleship.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const SQUARE := 1.5 # a sea square's side, in the box's squares
const FROM := 0.5 # the sea's corner, in the box's squares


static func _rect(o, k: int) -> Rect2:
	var b: Rect2 = MiniView.box(o)
	var cell: float = MiniView.cell_size(o)
	var n: int = Battleship.SIDE
	return Rect2(b.position + Vector2(FROM + (k % n) * SQUARE, FROM + (k / n) * SQUARE) * cell, Vector2(SQUARE, SQUARE) * cell)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("board", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	for k in mem.board.size():
		var r := _rect(o, k).grow(-1.5)
		o.draw_rect(r, Color(accent, 0.16))
		var y: float = r.position.y + r.size.y * 0.5 + sin(now / 320.0 + k) * 1.5
		o.draw_line(Vector2(r.position.x + 3, y), Vector2(r.end.x - 3, y), Color(accent, 0.3), 1.0)
		o.draw_rect(r, Color(accent, 0.45), false, 1.0)
	for i in mem.ships.size():
		if mem.sunk[i]:
			var a: Rect2 = _rect(o, mem.ships[i][0]).grow(-5.0)
			var z: Rect2 = _rect(o, mem.ships[i][1]).grow(-5.0)
			var hull: Rect2 = a.merge(z)
			o.draw_rect(hull, Color(0.05, 0.05, 0.08, 0.9))
			o.draw_rect(hull, accent, false, 2.0)
	for k in mem.board.size():
		var mid: Vector2 = _rect(o, k).get_center()
		if mem.board[k] == 1:
			o.draw_arc(mid, cell * 0.22, 0.0, TAU, 14, Color(Palette.INK, 0.8), 1.5)
			o.draw_circle(mid, cell * 0.05, Color(Palette.INK, 0.8))
		elif mem.board[k] == 2:
			for j in 8:
				var ang: float = TAU * j / 8.0
				var reach: float = cell * (0.34 if j % 2 == 0 else 0.2)
				o.draw_line(mid, mid + Vector2(cos(ang), sin(ang)) * reach, Palette.WARN if j % 2 == 0 else Palette.MERCY, 2.0)
	if mem.shot >= 0:
		var shot: float = MiniView.since(o, mem.shot_at, 380.0)
		if shot < 1.0:
			o.draw_arc(_rect(o, mem.shot).get_center(), cell * (0.2 + 0.7 * shot), 0.0, TAU, 20, Color(Palette.INK, 1.0 - shot), 2.0)
	if not mem.pending:
		var at: Rect2 = _rect(o, int(mem.cy) * Battleship.SIDE + int(mem.cx))
		var arm: float = cell * 0.3
		for corner in [[at.position, Vector2(1, 1)], [Vector2(at.end.x, at.position.y), Vector2(-1, 1)], [Vector2(at.position.x, at.end.y), Vector2(1, -1)], [at.end, Vector2(-1, -1)]]:
			o.draw_line(corner[0], corner[0] + Vector2(corner[1].x * arm, 0), Palette.MERCY, 2.0)
			o.draw_line(corner[0], corner[0] + Vector2(0, corner[1].y * arm), Palette.MERCY, 2.0)
		MiniView.soul(o, run, at.get_center(), 5.0)
	for i in mem.left:
		o.draw_circle(Vector2(b.position.x + cell * 0.5 + i * cell * 0.34, b.end.y - cell * 0.22), cell * 0.1, Color(Palette.INK, 0.75))
	var out: float = MiniView.since(o, mem.out_at, 450.0)
	if out < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - out)))
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0 and mem.sunk.all(func(x): return x):
		o.draw_arc(b.get_center(), cell * (1.0 + 2.0 * done), 0.0, TAU, 28, Color(Palette.MERCY, 1.0 - done), 2.5)
