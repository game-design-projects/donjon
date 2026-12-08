## Rune's picture (rules/minigames/rune.gd): the squares you have walked as a gold line; the line you are on glowing in the
## monster's colour, the corner it ends on ringed, and a dwindling bar under it for the time it has left; the lines to come are
## not drawn. A bite flashes the square you stepped on.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Rune = preload("res://src/rules/minigames/rune.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("glyph", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var glyph: Array = mem.glyph
	var span: Array = Rune.line(run)
	var pulse: float = 0.6 + 0.4 * sin(now / 140.0)
	for k in range(1, int(mem.i) + 1):
		o.draw_line(MiniView.at(o, glyph[k - 1].x, glyph[k - 1].y), MiniView.at(o, glyph[k].x, glyph[k].y), Color(Palette.MERCY, 0.55), 3.0)
	for k in range(int(span[0]) + 1, int(span[1]) + 1):
		o.draw_line(MiniView.at(o, glyph[k - 1].x, glyph[k - 1].y), MiniView.at(o, glyph[k].x, glyph[k].y), Color(accent, 0.35 + 0.35 * pulse), 6.0)
	for k in range(int(span[0]), int(span[1]) + 1):
		o.draw_circle(MiniView.at(o, glyph[k].x, glyph[k].y), cell * 0.07, Color(accent, 0.9))
	var corner: Vector2i = glyph[span[1]]
	var last: bool = span[1] == glyph.size() - 1
	o.draw_arc(MiniView.at(o, corner.x, corner.y), cell * (0.3 + 0.04 * pulse), 0.0, TAU, 18, Palette.MERCY if last else accent, 2.0)
	if not mem.pending:
		var left: float = 1.0 - clampf((now - float(mem.lit_at)) / Rune.stroke_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN if left < 0.25 else accent, 0.8))
	var bite: float = MiniView.since(o, mem.bite_at, 450.0)
	if bite < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - bite)))
		if mem.bit.x >= 0:
			o.draw_rect(MiniView.cell(o, mem.bit.y * 7 + mem.bit.x), Color(Palette.WARN, 0.6 * (1.0 - bite)))
	var done: float = MiniView.since(o, mem.done_at, 400.0)
	if done < 1.0:
		o.draw_arc(MiniView.at(o, corner.x, corner.y), cell * (0.4 + 0.8 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
