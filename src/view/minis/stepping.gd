## Stepping stones' picture (rules/minigames/stepping.gd): a river of dark water, a stone on each square of it (grey, round), the
## banks above and below. For a moment the stones that hold glow in the monster's colour; then they look like the rest. A stone
## you fell through is crossed out in red for this crossing; the stones you have stood on carry a gold dot.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Stepping = preload("res://src/rules/minigames/stepping.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("path"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var top: float = MiniView.at(o, 0, 1).y - cell * 0.5
	o.draw_rect(Rect2(b.position.x, top, b.size.x, cell * 5.0), Color(0.04, 0.09, 0.14))
	for k in 3:
		var wy: float = top + cell * (0.9 + 1.7 * k)
		o.draw_line(Vector2(b.position.x + 6.0, wy), Vector2(b.end.x - 6.0, wy), Color(0.2, 0.4, 0.55, 0.25), 1.0)
	o.draw_rect(Rect2(b.position.x, b.position.y, b.size.x, cell * 0.95), Color(0.14, 0.2, 0.12))
	o.draw_rect(Rect2(b.position.x, b.end.y - cell * 0.95, b.size.x, cell * 0.95), Color(0.2, 0.17, 0.11))
	var lit: bool = Stepping.shown(mem, now)
	var glow: float = 0.7 + 0.3 * sin(now / 120.0)
	for r in range(1, 6):
		for c in 7:
			var at: Vector2 = MiniView.at(o, c, r)
			var v := Vector2i(c, r)
			var on_way: bool = mem.set.has(v)
			if lit and on_way:
				o.draw_circle(at, cell * 0.4, Color(accent, glow))
				o.draw_circle(at, cell * 0.3, Color(accent.lightened(0.3), glow))
			else:
				o.draw_circle(at, cell * 0.38, Color(0.36, 0.36, 0.38))
				o.draw_circle(at, cell * 0.3, Color(0.46, 0.46, 0.48))
			if mem.sunk.has(v):
				o.draw_circle(at, cell * 0.38, Color(0.05, 0.09, 0.14))
				o.draw_line(at + Vector2(-6, -6), at + Vector2(6, 6), Palette.WARN, 2.5)
				o.draw_line(at + Vector2(6, -6), at + Vector2(-6, 6), Palette.WARN, 2.5)
			elif mem.walked.has(v) and not lit:
				o.draw_circle(at + Vector2(cell * 0.18, -cell * 0.18), 2.5, Palette.MERCY)
	var fell: float = MiniView.since(o, mem.fell_at, 500.0)
	if fell < 1.0 and mem.fell.x >= 0:
		var fp: Vector2 = MiniView.at(o, mem.fell.x, mem.fell.y)
		o.draw_arc(fp, cell * (0.3 + 0.6 * fell), 0.0, TAU, 20, Color(0.6, 0.85, 1.0, 1.0 - fell), 3.0)
		o.draw_rect(b, Color(Palette.WARN, 0.15 * (1.0 - fell)))
	var over: float = MiniView.since(o, mem.over_at, Stepping.OVER_MS)
	if over < 1.0:
		o.draw_rect(Rect2(b.position.x, b.position.y, b.size.x, cell * 0.95), Color(Palette.MERCY, 0.5 * (1.0 - over)))
