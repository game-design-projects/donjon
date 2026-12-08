## Crossing's picture (rules/minigames/crossing.gd): the yard as bands of dark ground where bolts fly (a pointed bolt in the
## monster's colour with a streak behind it, flying the way its row goes), the far bank a gold line along the top and the
## near bank a dim one along the foot. Hit, the square you were thrown from flashes red; across, the far bank shines.
extends RefCounted

const Crossing = preload("res://src/rules/minigames/crossing.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("lanes"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var over: float = MiniView.since(o, mem.over_at, 500.0)
	o.draw_rect(Rect2(b.position.x, b.position.y, b.size.x, cell * 0.12), Color(Palette.MERCY, 0.9 - 0.4 * over))
	o.draw_rect(Rect2(b.position.x, b.end.y - cell * 0.12, b.size.x, cell * 0.12), Palette.DIM)
	for lane in mem.lanes:
		var band: Rect2 = MiniView.cell(o, lane.row * 7)
		o.draw_rect(Rect2(b.position.x, band.position.y + 2.0, b.size.x, cell - 4.0), Color(0.1, 0.09, 0.09))
		for i in lane.offs.size():
			var x: float = Crossing.bolt_x(run, lane, i, now)
			if x < -0.35 or x > 6.35:
				continue # out of the yard, on its way round
			var at: Vector2 = MiniView.at(o, x, lane.row)
			var d := Vector2(int(lane.dir), 0)
			o.draw_line(at - d * cell * 0.9, at - d * cell * 0.2, Color(accent, 0.35), 3.0)
			o.draw_colored_polygon(PackedVector2Array([at + d * cell * 0.38, at + Vector2(0, -cell * 0.2) - d * cell * 0.18, at - d * cell * 0.3, at + Vector2(0, cell * 0.2) - d * cell * 0.18]), accent)
	var hit: float = MiniView.since(o, mem.hit_at, 450.0)
	if hit < 1.0:
		o.draw_rect(MiniView.cell(o, mem.hit_from.y * 7 + mem.hit_from.x), Color(Palette.WARN, 0.8 * (1.0 - hit)))
		o.draw_rect(b, Color(Palette.WARN, 0.12 * (1.0 - hit)))
