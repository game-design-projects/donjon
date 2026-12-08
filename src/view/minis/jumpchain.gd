## Jump chain's picture (rules/minigames/jumpchain.gd): the captain's pawns as dark chess pawns ringed in the monster's colour,
## the rocks the box's own; the jump you made as a gold arc from square to square, with a burst where the pawn went; the time
## you have for the next jump as a bar along the foot. A broken chain flashes the box.
extends RefCounted

const JumpChain = preload("res://src/rules/minigames/jumpchain.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func _pawn(o, at: Vector2, cell: float, accent: Color) -> void:
	o.draw_colored_polygon(PackedVector2Array([at + Vector2(-cell * 0.2, cell * 0.28), at + Vector2(-cell * 0.1, -cell * 0.04), at + Vector2(cell * 0.1, -cell * 0.04), at + Vector2(cell * 0.2, cell * 0.28)]), Color(0.05, 0.05, 0.08))
	o.draw_circle(at + Vector2(0, -cell * 0.14), cell * 0.12, Color(0.05, 0.05, 0.08))
	o.draw_arc(at + Vector2(0, -cell * 0.14), cell * 0.12, 0.0, TAU, 14, accent, 1.5)
	o.draw_line(at + Vector2(-cell * 0.22, cell * 0.28), at + Vector2(cell * 0.22, cell * 0.28), accent, 2.0)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("all", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	for k in mem.pawns:
		_pawn(o, MiniView.at(o, k % 7, k / 7), cell, accent)
	var jump: float = MiniView.since(o, mem.jump_at, 380.0)
	if jump < 1.0:
		var from: Vector2 = MiniView.at(o, mem.jump[0].x, mem.jump[0].y)
		var to: Vector2 = MiniView.at(o, mem.jump[1].x, mem.jump[1].y)
		var mid: Vector2 = (from + to) * 0.5
		var pts := PackedVector2Array()
		for i in 9:
			var u: float = i / 8.0
			pts.append(from.lerp(to, u) + Vector2(0, -sin(u * PI) * cell * 0.5))
		o.draw_polyline(pts, Color(Palette.MERCY, 1.0 - jump), 2.5)
		o.draw_arc(mid, cell * (0.2 + 0.4 * jump), 0.0, TAU, 16, Color(accent, 1.0 - jump), 2.0)
	if not mem.pending:
		var left: float = 1.0 - clampf((now - float(mem.from)) / JumpChain.limit_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN if left < 0.25 else Palette.MERCY, 0.8))
	var dead: float = MiniView.since(o, mem.dead_at, 450.0)
	if dead < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - dead)))
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		o.draw_arc(MiniView.at(o, run.soul.x, run.soul.y), cell * (0.4 + 0.9 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
