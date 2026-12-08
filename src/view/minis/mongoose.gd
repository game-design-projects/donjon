## Mongoose's picture (rules/minigames/mongoose.gd): the cobra hangs from the top of the box on a neck of its own colour, its head
## following you along above and rearing (flashing) before the strike; the rocks stand as boulders. Struck on a rock it reels with
## rings circling its head; a bite bursts.
extends RefCounted

const Mongoose = preload("res://src/rules/minigames/mongoose.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("rocks"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	for r in mem.rocks:
		var at: Vector2 = MiniView.at(o, r.x, r.y)
		var pts := PackedVector2Array()
		for i in 8:
			var a: float = TAU * i / 8.0 + 0.3
			pts.append(at + Vector2(cos(a), sin(a)) * cell * (0.4 if i % 2 == 0 else 0.34))
		o.draw_colored_polygon(pts, MiniView.ROCK)
		pts.append(pts[0])
		o.draw_polyline(pts, MiniView.ROCK_LINE, 1.5)
	var phase: String = mem.phase
	var struck: float = MiniView.since(o, mem.struck_at, 110.0)
	var head_x: float = float(mem.head)
	var head_y: float = 0.0
	if phase == "stun" or (phase == "rest" and mem.result != "bitten" and now - float(mem.struck_at) < 500.0) or (phase == "rest" and mem.result == "bitten"):
		head_y = lerpf(0.0, float(mem.strike_row), struck if phase != "rest" or mem.result != "bitten" else 1.0)
		head_x = float(mem.col)
	var head: Vector2 = MiniView.at(o, head_x, head_y)
	var top: Vector2 = MiniView.at(o, head_x, -0.5)
	var rear: bool = phase == "lock"
	if rear:
		head += Vector2(0, -cell * 0.08 * sin(now / 40.0))
	o.draw_line(top, head, accent.darkened(0.2), cell * 0.28)
	var hood := PackedVector2Array([head + Vector2(-cell * 0.42, -cell * 0.2), head + Vector2(cell * 0.42, -cell * 0.2), head + Vector2(cell * 0.18, cell * 0.2), head + Vector2(-cell * 0.18, cell * 0.2)])
	o.draw_colored_polygon(hood, accent if not rear or int(now / 70.0) % 2 == 0 else Color.WHITE)
	o.draw_circle(head + Vector2(-cell * 0.1, 0), 2.0, Color.BLACK)
	o.draw_circle(head + Vector2(cell * 0.1, 0), 2.0, Color.BLACK)
	if phase == "stun":
		for i in 3:
			var a: float = now / 180.0 + TAU * i / 3.0
			o.draw_circle(head + Vector2(cos(a) * cell * 0.5, -cell * 0.32 + sin(a) * cell * 0.12), 2.5, Palette.YOU)
		var left: float = clampf(1.0 - (now - float(mem.from)) / Mongoose.stun_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.MERCY, 0.8))
	var bite: float = MiniView.since(o, mem.bitten_at, 400.0)
	if bite < 1.0:
		o.draw_arc(head, cell * (0.3 + 0.6 * bite), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - bite), 2.5)
	var hit: float = MiniView.since(o, mem.hit_at, 380.0)
	if hit < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - hit)))
