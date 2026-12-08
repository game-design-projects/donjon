## Burrows' picture (rules/minigames/burrows.gd): nine holes in a square. An open one is a black hole ringed in the monster's
## colour with a pair of eyes glinting in it; a shut one is covered by a round grey stone. A stamp makes the burrow and its
## neighbours turn over. A bar along the foot runs down to the strike: when it does, the open ones strike in red.
extends RefCounted

const Burrows = preload("res://src/rules/minigames/burrows.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("board"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var shine: float = 1.0 - MiniView.since(o, mem.done_at, Burrows.REST_MS)
	var struck: float = MiniView.since(o, mem.struck_at, Burrows.REST_MS)
	for i in 9:
		var sq: Vector2i = Burrows.square_of(i)
		var mid: Vector2 = MiniView.at(o, sq.x, sq.y)
		var open: bool = (int(mem.board) >> i) & 1 == 1
		if mem.has("stamped") and mem.stamped.has(i) and now - float(mem.stamped[i]) < 160.0:
			mid += Vector2(0, -2.0)
		if open and not (mem.pending and shine > 0.0):
			o.draw_circle(mid, cell * 0.4, Color(accent, 0.9 if struck >= 1.0 else 1.0))
			o.draw_circle(mid, cell * 0.32, Color.BLACK)
			var eyes: Color = Palette.WARN if struck < 1.0 else accent
			o.draw_circle(mid + Vector2(-cell * 0.1, -cell * 0.02), 2.0, eyes)
			o.draw_circle(mid + Vector2(cell * 0.1, -cell * 0.02), 2.0, eyes)
		else:
			o.draw_circle(mid, cell * 0.4, Color(0.32, 0.31, 0.3))
			o.draw_circle(mid, cell * 0.34, Color(0.45, 0.44, 0.42))
			o.draw_arc(mid + Vector2(-cell * 0.08, -cell * 0.08), cell * 0.14, PI, TAU * 0.8, 8, Color(1, 1, 1, 0.18), 1.5)
		if shine > 0.0:
			o.draw_arc(mid, cell * (0.45 + 0.2 * (1.0 - shine)), 0.0, TAU, 16, Color(Palette.MERCY, shine), 2.0)
	if not mem.pending:
		var left: float = clampf((float(mem.by) - now) / maxf(1.0, float(mem.by) - float(mem.from)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN, 0.8))
	if struck < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - struck)))
