## Home's picture (rules/minigames/home.gd): the rock (the box's own grey blocks), the burrow's floor dark and earthy, and you, a
## snake of the monster's colour, head and body. The hawk's shadow sweeps across the box toward you as its time runs out.
extends RefCounted

const Home = preload("res://src/rules/minigames/home.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("body", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for c in mem.burrow:
		o.draw_rect(MiniView.cell(o, c.y * 7 + c.x).grow(-1), Color("#3a2a1c"))
	var end: Vector2i = mem.burrow.back()
	o.draw_circle(MiniView.at(o, end.x, end.y), cell * 0.12, Color(Palette.MERCY, 0.6))
	var body: Array = mem.body
	for i in range(body.size() - 1, 0, -1):
		o.draw_line(MiniView.at(o, body[i].x, body[i].y), MiniView.at(o, body[i - 1].x, body[i - 1].y), accent.darkened(0.2), cell * 0.42)
	for i in range(body.size() - 1, -1, -1):
		o.draw_circle(MiniView.at(o, body[i].x, body[i].y), cell * (0.24 if i > 0 else 0.3), accent if i > 0 else accent.lightened(0.15))
	var head: Vector2 = MiniView.at(o, body[0].x, body[0].y)
	MiniView.soul(o, run, head, 5.0)
	if not mem.pending:
		var p: float = clampf((now - float(mem.from)) / Home.hawk_ms(run), 0.0, 1.0)
		var b: Rect2 = MiniView.box(o)
		var x: float = lerpf(b.position.x - cell, head.x, p)
		var pts := PackedVector2Array([Vector2(x - cell, head.y), Vector2(x, head.y - cell * 0.4), Vector2(x + cell * 0.7, head.y), Vector2(x, head.y + cell * 0.4)])
		o.draw_colored_polygon(pts, Color(0, 0, 0, 0.25 + 0.45 * p))
	var caught: float = MiniView.since(o, mem.caught_at, 400.0)
	if caught < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - caught)))
