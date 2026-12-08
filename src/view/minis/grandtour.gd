## Grand tour's picture (rules/minigames/grandtour.gd): the flags as pennants on poles in the monster's colour (a touched one is a
## ring round a dot), your trail through the squares you slid across, you gliding from square to square. Pips in the corner are the
## board's moves, filled as they go; a bar along the bottom is the time.
extends RefCounted

const GrandTour = preload("res://src/rules/minigames/grandtour.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("flags"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var pts := PackedVector2Array()
	for c in mem.trail:
		pts.append(MiniView.at(o, c.x, c.y))
	if pts.size() >= 2:
		o.draw_polyline(pts, Color(Palette.YOU, 0.25), 2.0)
	for c in mem.flags:
		var at: Vector2 = MiniView.at(o, c.x, c.y)
		if mem.got.has(c):
			o.draw_arc(at, cell * 0.3, 0.0, TAU, 16, Palette.MERCY, 2.0)
			o.draw_circle(at, cell * 0.09, Palette.MERCY)
		else:
			var base: Vector2 = at + Vector2(-cell * 0.08, cell * 0.34)
			o.draw_line(base, base + Vector2(0, -cell * 0.68), Palette.INK, 2.0)
			o.draw_colored_polygon(PackedVector2Array([base + Vector2(0, -cell * 0.68), base + Vector2(cell * 0.42, -cell * 0.5), base + Vector2(0, -cell * 0.32)]), accent)
	var glide: float = MiniView.since(o, mem.moved_at, 150.0)
	var from: Vector2 = MiniView.at(o, mem.from_cell.x, mem.from_cell.y)
	var to: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	MiniView.soul(o, run, from.lerp(to, glide))
	if mem.pending != Vector2i.ZERO and mem.phase == "play":
		MiniView.arrow(o, to + Vector2(mem.pending) * cell * 0.55, Vector2(mem.pending), cell * 0.35, Color(Palette.YOU, 0.7), true)
	for i in mem.budget:
		var at := Vector2(b.position.x + 8.0 + i * 8.0, b.position.y + 6.0)
		var used: bool = i < mem.moves
		o.draw_rect(Rect2(at - Vector2(2.5, 2.5), Vector2(5, 5)), Palette.YOU if used else Color(Palette.DIM, 0.8), used)
	var missed: float = MiniView.since(o, mem.missed_at, 400.0)
	if missed < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - missed)))
	var got: float = MiniView.since(o, mem.got_at, 350.0)
	if got < 1.0 and mem.got.size() > 0:
		var c: Vector2i = mem.got.back()
		o.draw_arc(MiniView.at(o, c.x, c.y), cell * (0.3 + 0.4 * got), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - got), 2.0)
	if mem.phase == "play":
		var left: float = clampf(1.0 - (now - float(mem.from)) / (GrandTour.ROUND_MS[run.level - 1] / run.tempo()), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
