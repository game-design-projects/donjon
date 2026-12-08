## Shuffle's picture (rules/minigames/shuffle.gd): the shuffled 3x3 on the left, its tiles in the monster's colour each with a shape
## of its own, you the gap; the picture whole on the right, fainter. A tile you slide glides into the square you left; a whole picture
## shines. The time left is a bar under the box.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Shuffle = preload("res://src/rules/minigames/shuffle.gd")

const SLIDE_MS := 110.0


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("tiles"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var shine: float = 1.0 - MiniView.since(o, mem.solved_at, Shuffle.SHINE_MS)
	var board: Vector2i = Shuffle.BOARD
	var frame := Rect2(MiniView.cell(o, board.y * 7 + board.x).position, Vector2(cell * 3.0, cell * 3.0))
	o.draw_rect(frame.grow(2.0), Color(0.05, 0.05, 0.05))
	for i in 9:
		var at := Vector2i(i % 3, i / 3)
		var id: int = mem.tiles[i]
		if id == 0:
			continue
		var from := Vector2(at)
		var slid: Dictionary = mem.get("slid", {})
		if not slid.is_empty() and slid.tile == id and slid.to == at:
			var p: float = clampf((now - float(slid.at)) / SLIDE_MS, 0.0, 1.0)
			from = Vector2(slid.from).lerp(Vector2(at), p)
		var centre: Vector2 = MiniView.at(o, board.x + from.x, board.y + from.y)
		_tile(o, centre, cell, id, accent, 1.0, shine)
	for i in 8:
		var centre: Vector2 = MiniView.at(o, Shuffle.BOARD.x + Shuffle.SHOWN + i % 3, Shuffle.BOARD.y + i / 3)
		_tile(o, centre, cell, i + 1, accent, 0.45, 0.0)
	var b: Rect2 = MiniView.box(o)
	var left: float = clampf(1.0 - (now - float(mem.lay_at)) / maxf(1.0, Shuffle.time_ms(run)), 0.0, 1.0)
	if not mem.solved:
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	var missed: float = MiniView.since(o, mem.missed_at, 450.0)
	if missed < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - missed)))


## One tile: a square with a shape of its own on it (`id` 1 to 8), at `alpha` (the whole picture is fainter).
static func _tile(o, centre: Vector2, cell: float, id: int, accent: Color, alpha: float, shine: float) -> void:
	var r := Rect2(centre - Vector2(cell, cell) * 0.46, Vector2(cell, cell) * 0.92)
	o.draw_rect(r, Color(0.1, 0.09, 0.09, alpha))
	o.draw_rect(r, Color(Palette.DIM, alpha), false, 1.0)
	var col := Color(accent, alpha)
	var u: float = cell * 0.3
	match id:
		1:
			o.draw_circle(centre, u, col)
		2:
			o.draw_rect(Rect2(centre - Vector2(u, u) * 0.85, Vector2(u, u) * 1.7), col)
		3:
			o.draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -u), centre + Vector2(u, u * 0.8), centre + Vector2(-u, u * 0.8)]), col)
		4:
			MiniView.diamond(o, centre, u * 1.1, col)
		5:
			o.draw_rect(Rect2(centre - Vector2(u, u * 0.28), Vector2(u * 2.0, u * 0.56)), col)
			o.draw_rect(Rect2(centre - Vector2(u * 0.28, u), Vector2(u * 0.56, u * 2.0)), col)
		6:
			o.draw_arc(centre, u * 0.85, 0.0, TAU, 20, col, 2.5)
		7:
			o.draw_rect(Rect2(centre - Vector2(u, u * 0.3), Vector2(u * 2.0, u * 0.6)), col)
		8:
			o.draw_colored_polygon(PackedVector2Array([centre + Vector2(0, u), centre + Vector2(u, -u * 0.8), centre + Vector2(-u, -u * 0.8)]), col)
	if shine > 0.0:
		o.draw_rect(r, Color(Palette.MERCY, 0.5 * shine))
