## Heave's picture (rules/minigames/heave.gd): the marks on the ground as rings in the monster's colour, the stones as boulders
## (filled in that colour when they sit on a mark), the walls as the box's grey blocks. A cracked stone splits and flashes.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("stones", []).is_empty():
		return
	var cell: float = MiniView.cell_size(o)
	for m in mem.marks:
		o.draw_arc(MiniView.at(o, m.x, m.y), cell * 0.36, 0.0, TAU, 24, accent, 2.0)
	for s in mem.stones:
		var at: Vector2 = MiniView.at(o, s.x, s.y)
		var home: bool = mem.marks.has(s)
		var pts := PackedVector2Array()
		for i in 8:
			var a := TAU * i / 8.0 + 0.3
			pts.append(at + Vector2(cos(a), sin(a)) * cell * (0.34 if i % 2 == 0 else 0.29))
		o.draw_colored_polygon(pts, accent.darkened(0.2) if home else MiniView.ROCK)
		pts.append(pts[0])
		o.draw_polyline(pts, MiniView.ROCK_LINE, 1.5)
	var crack: float = MiniView.since(o, mem.cracked_at, 450.0)
	if crack < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.18 * (1.0 - crack)))
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		for m in mem.marks:
			o.draw_arc(MiniView.at(o, m.x, m.y), cell * (0.4 + 0.4 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
