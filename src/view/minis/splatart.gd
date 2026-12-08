## Splat art's picture (rules/minigames/splatart.gd): the picture to copy as a little panel of squares above the canvas, and the
## canvas itself, dark squares with the globs you have spat on them in the monster's colour; you are the diamond over the
## square you will spit on. A glob where the picture has none flashes red and is wiped. A bar along the foot dries away.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Splatart = preload("res://src/rules/minigames/splatart.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("n"):
		return
	var n: int = mem.n
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var row0: int = 7 - n
	var col0: int = (7 - n) / 2
	var shine: float = 1.0 - MiniView.since(o, mem.done_at, Splatart.BETWEEN_MS)
	# the picture to copy, above the canvas
	var unit: float = minf(0.8, (float(row0) - 0.5) / n) * cell
	var panel := Rect2(MiniView.at(o, 3.0, 0.0) - Vector2(unit * n / 2.0, cell * 0.42), Vector2(unit * n, unit * n))
	o.draw_rect(panel.grow(3.0), Color(0.05, 0.05, 0.06))
	o.draw_rect(panel.grow(3.0), Palette.DIM, false, 1.5)
	for r in n:
		for c in n:
			var q := Rect2(panel.position + Vector2(c, r) * unit, Vector2(unit, unit)).grow(-1.0)
			if mem.target.has(Splatart.cell(n, c, r)):
				o.draw_rect(q, accent)
			else:
				o.draw_rect(q, Color(0.12, 0.12, 0.13))
	# the canvas
	for r in n:
		for c in n:
			var k := Splatart.cell(n, c, r)
			var sq: Rect2 = MiniView.cell(o, (row0 + r) * 7 + col0 + c).grow(-2.0)
			o.draw_rect(sq, Color(0.09, 0.08, 0.07))
			if mem.splats.has(k):
				var born: float = MiniView.since(o, mem.splats[k], 160.0)
				var mid := sq.get_center()
				o.draw_circle(mid, cell * (0.2 + 0.2 * born), accent)
				for i in 5:
					var a := TAU * i / 5.0 + 0.4
					o.draw_circle(mid + Vector2(cos(a), sin(a)) * cell * 0.3 * born, cell * 0.08, accent)
				if shine > 0.0:
					o.draw_rect(sq, Color(Palette.MERCY, 0.45 * shine))
			if k == int(mem.stray):
				var gone: float = MiniView.since(o, mem.stray_at, 380.0)
				if gone < 1.0:
					o.draw_rect(sq, Color(Palette.WARN, 0.7 * (1.0 - gone)))
					o.draw_line(sq.position, sq.end, Color(Palette.WARN, 1.0 - gone), 3.0)
					o.draw_line(Vector2(sq.end.x, sq.position.y), Vector2(sq.position.x, sq.end.y), Color(Palette.WARN, 1.0 - gone), 3.0)
	if not mem.pending:
		MiniView.soul(o, run, MiniView.at(o, col0 + mem.cur.x, row0 + mem.cur.y), 9.0)
	var b: Rect2 = MiniView.box(o)
	var left: float = clampf((float(mem.by) - now) / maxf(1.0, float(mem.by) - float(mem.from)), 0.0, 1.0) if not mem.pending else 0.0
	o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN, 0.8))
	var dried: float = MiniView.since(o, mem.dried_at, 400.0)
	if dried < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - dried)))
