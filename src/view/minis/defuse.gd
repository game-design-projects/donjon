## Defuse's picture (rules/minigames/defuse.gd): wires of one look from a row of terminals on the left, crossing one another in
## diagonals, to a bomb (black, a lit fuse in the monster's colour) at the right end of one of them. The cutters wait at the
## left end of the wire you have picked. A cut shows a gap in the wire; the bomb fizzles, or goes off. A bar runs down for the fuse.
extends RefCounted

const Defuse = preload("res://src/rules/minigames/defuse.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func _row(mem: Dictionary, lane: float) -> float:
	return float(Defuse.base_row(int(mem.n))) + lane


## The points of the wire that starts in lane `start`, in squares (x across, y down).
static func _wire(mem: Dictionary, start: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var lane := start
	pts.append(Vector2(0.45, _row(mem, lane)))
	for r in mem.rungs:
		var to := lane
		if lane == int(r.i):
			to = lane + 1
		elif lane == int(r.i) + 1:
			to = lane - 1
		pts.append(Vector2(float(r.x) - Defuse.X_HALF, _row(mem, lane)))
		pts.append(Vector2(float(r.x) + Defuse.X_HALF, _row(mem, to)))
		lane = to
	pts.append(Vector2(5.55, _row(mem, lane)))
	return pts


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("rungs", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for s in int(mem.n):
		var pts := _wire(mem, s)
		var screen := PackedVector2Array()
		for p in pts:
			screen.append(MiniView.at(o, p.x, p.y))
		var col := Color("#b8b8c0")
		if mem.phase == "reveal" and int(mem.cut) == s:
			col = Color(Palette.WARN, 0.9) if not mem.good else Color(Palette.MERCY, 0.9)
			var cut_at: Vector2 = screen[1].lerp(screen[0], 0.5)
			o.draw_polyline(screen.slice(1), Color(col, 0.35), 3.0)
			o.draw_line(screen[0], cut_at, col, 3.0)
			o.draw_line(cut_at + Vector2(6, -6), cut_at + Vector2(14, -14), Palette.INK, 2.0)
			continue
		o.draw_polyline(screen, col, 3.0)
		o.draw_circle(screen[0], 4.0, Color("#6a6a74"))
	var bomb: Vector2 = MiniView.at(o, 6.0, _row(mem, mem.bomb))
	var boom: float = MiniView.since(o, mem.cut_at, Defuse.REVEAL_MS)
	if mem.phase == "reveal" and boom < 1.0:
		if mem.good:
			o.draw_circle(bomb, cell * 0.32, Color(0.1, 0.1, 0.1))
			o.draw_arc(bomb, cell * (0.4 + 0.4 * boom), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - boom), 2.0)
		else:
			o.draw_circle(bomb, cell * (0.4 + 1.0 * boom), Color(Palette.WARN, 0.6 * (1.0 - boom)))
			o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.15 * (1.0 - boom)))
	else:
		o.draw_circle(bomb, cell * 0.32, Color(0.08, 0.08, 0.1))
		o.draw_arc(bomb, cell * 0.32, 0.0, TAU, 20, Palette.DIM, 1.5)
		var spark: float = 0.5 + 0.5 * sin(now / 60.0)
		o.draw_line(bomb + Vector2(cell * 0.1, -cell * 0.3), bomb + Vector2(cell * 0.2, -cell * 0.46), Palette.DIM, 2.0)
		o.draw_circle(bomb + Vector2(cell * 0.22, -cell * 0.5), 3.0 + spark * 1.5, accent)
	if mem.phase == "pick":
		var pick := MiniView.at(o, 0.45, _row(mem, float(mem.pick)))
		o.draw_line(pick + Vector2(-8, -8), pick + Vector2(10, 4), Palette.INK, 2.0)
		o.draw_line(pick + Vector2(-8, 8), pick + Vector2(10, -4), Palette.INK, 2.0)
		var left: float = clampf((float(mem.fuse_by) - now) / maxf(1.0, Defuse.pick_ms(run)), 0.0, 1.0)
		var b: Rect2 = MiniView.box(o)
		o.draw_rect(Rect2(b.position.x + 8.0, b.position.y + 5.0, (b.size.x - 16.0) * left, 3.0), Color(accent, 0.85))
