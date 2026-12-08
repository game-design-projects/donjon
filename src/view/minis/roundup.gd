## Roundup's picture (rules/minigames/roundup.gd): a fence round the three pen squares at the top, the little ones (the monster's
## colour, two eyes) that tremble when you are near and hop away, and a puff where one goes into the pen. The crates are the box's blocks.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Roundup = preload("res://src/rules/minigames/roundup.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("babies"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var a: Vector2 = MiniView.at(o, 2, 0) - Vector2(cell * 0.5, cell * 0.5)
	var pen := Rect2(a, Vector2(cell * 3.0, cell))
	o.draw_rect(pen, Color(Palette.MERCY, 0.08))
	o.draw_rect(pen, Color("#9a7a4a"), false, 3.0)
	for i in 4:
		var post: Vector2 = a + Vector2(cell * i * 3.0 / 3.0, 0)
		o.draw_line(post, post + Vector2(0, cell), Color("#9a7a4a"), 3.0)
	for c in mem.penned:
		var at: Vector2 = MiniView.at(o, c.x, c.y)
		_baby(o, at + Vector2(0, cell * 0.08), cell * 0.8, Color(accent, 0.75), true)
	for b in mem.babies:
		var at: Vector2 = MiniView.at(o, b.x, b.y)
		var near: bool = absi(b.x - run.soul.x) + absi(b.y - run.soul.y) <= Roundup.SCARE
		if near:
			at += Vector2(sin(now / 40.0 + b.x) * 1.5, 0.0)
		_baby(o, at, cell, accent, false)
	var puff: float = MiniView.since(o, mem.penned_at, 400.0)
	if puff < 1.0 and not mem.penned.is_empty():
		var c: Vector2i = mem.penned[-1]
		o.draw_arc(MiniView.at(o, c.x, c.y), cell * (0.3 + 0.5 * puff), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - puff), 2.0)
	var missed: float = MiniView.since(o, mem.missed_at, 450.0)
	if missed < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - missed)))
	var left: float = clampf((float(mem.ends) - now) / maxf(1.0, Roundup.round_ms(run)), 0.0, 1.0) if mem.phase == "play" else 0.0
	var b: Rect2 = MiniView.box(o)
	o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 4.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.7))


static func _baby(o, at: Vector2, cell: float, col: Color, small: bool) -> void:
	var r: float = cell * (0.2 if small else 0.27)
	o.draw_circle(at, r, col)
	o.draw_circle(at + Vector2(-r * 0.4, -r * 0.2), 1.6, Color.BLACK)
	o.draw_circle(at + Vector2(r * 0.4, -r * 0.2), 1.6, Color.BLACK)
