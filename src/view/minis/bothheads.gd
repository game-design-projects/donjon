## Both heads' picture (rules/minigames/bothheads.gd): two snake heads (the monster's colour, two eyes, a flame on the brow) joined
## by a line, two lanterns burning on the floor (rings with a flame), and pits (dark, with a ragged rim). The box's blocks are the
## walls. A head in a pit's mouth flashes; a lantern carried home bursts.
extends RefCounted

const BothHeads = preload("res://src/rules/minigames/bothheads.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if int(mem.get("layout", 0)) == 0:
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for k in mem.pits:
		var at: Vector2 = MiniView.at(o, int(k) % 7, int(k) / 7)
		var pts := PackedVector2Array()
		for i in 10:
			var a := TAU * i / 10.0
			pts.append(at + Vector2(cos(a), sin(a)) * cell * (0.4 if i % 2 == 0 else 0.3))
		o.draw_colored_polygon(pts, Color(0.02, 0.02, 0.03))
		pts.append(pts[0])
		o.draw_polyline(pts, Palette.DIM, 1.5)
	for h in mem.homes:
		var at: Vector2 = MiniView.at(o, h.x, h.y)
		o.draw_arc(at, cell * 0.36, 0.0, TAU, 24, Color(Palette.MERCY, 0.9), 2.0)
		var flick: float = 0.6 + 0.4 * sin(now / 90.0 + h.x * 2.0)
		o.draw_colored_polygon(PackedVector2Array([at + Vector2(-cell * 0.1, cell * 0.1), at + Vector2(0, -cell * (0.1 + 0.2 * flick)), at + Vector2(cell * 0.1, cell * 0.1)]), Color(Palette.MERCY, 0.85))
	var pa: Vector2 = MiniView.at(o, mem.a.x, mem.a.y)
	var pb: Vector2 = MiniView.at(o, mem.b.x, mem.b.y)
	o.draw_line(pa, pb, Color(accent, 0.25), 2.0)
	for p in [pa, pb]:
		var left: bool = p == pa
		o.draw_circle(p, cell * 0.3, accent)
		o.draw_circle(p + Vector2(-cell * 0.1, -cell * 0.05), 2.2, Color.BLACK)
		o.draw_circle(p + Vector2(cell * 0.1, -cell * 0.05), 2.2, Color.BLACK)
		o.draw_circle(p + Vector2(0, -cell * 0.34), 2.5 + 1.0 * sin(now / 70.0 + (0.0 if left else 1.5)), Palette.MERCY)
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		for h in mem.homes:
			o.draw_arc(MiniView.at(o, h.x, h.y), cell * (0.4 + 0.5 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
	var pit: float = MiniView.since(o, mem.pit_at, BothHeads.PIT_MS)
	if pit < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - pit)))
	if mem.phase == "play":
		var b: Rect2 = MiniView.box(o)
		var f: float = clampf((float(mem.ends) - now) / maxf(1.0, BothHeads.lay_ms(run)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 4.0, (b.size.x - 16.0) * f, 3.0), Color(Palette.WARN, 0.7))

