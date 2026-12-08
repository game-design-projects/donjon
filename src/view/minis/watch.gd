## Watch's picture (rules/minigames/watch.gd): figures on a horizon line, each a post with a shape on top (a disc, a square, a
## triangle, a diamond, a plus or a star, small, middling or big) in the monster's colour. The horizon blinks empty; then one
## of them is new, and an arrow points at the figure you would pick. Picked: a gold ring on the one that was new, a red one on a
## wrong pick.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Shapes = preload("res://src/view/mini_shapes.gd")
const Watch = preload("res://src/rules/minigames/watch.gd")

const HORIZON_ROW := 4.0


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("figs", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var line_y: float = MiniView.at(o, 0, HORIZON_ROW).y + cell * 0.5
	o.draw_line(Vector2(b.position.x + 3.0, line_y), Vector2(b.end.x - 3.0, line_y), Palette.DIM, 2.0)
	var n: int = mem.figs.size()
	if mem.phase == "blink":
		for i in 3: # a flicker of the horizon, nothing standing on it
			var x: float = b.position.x + b.size.x * (0.2 + 0.3 * i) + sin(now / 60.0 + i) * 4.0
			o.draw_line(Vector2(x, line_y - 3.0), Vector2(x + 10.0, line_y - 3.0), Color(Palette.DIM, 0.5), 1.0)
		return
	for i in n:
		var fig: Dictionary = mem.figs[i]
		var x: float = MiniView.at(o, Watch.place(i, n), 0).x
		var r: float = cell * 0.36 * float(Watch.SIZES[int(fig.size)])
		var post: float = cell * 1.05
		o.draw_line(Vector2(x, line_y), Vector2(x, line_y - post), Color(accent, 0.6), 3.0)
		Shapes.draw(o, int(fig.kind), Vector2(x, line_y - post - r * 0.6), r + 1.5, accent)
	if mem.phase == "choose":
		var px: float = MiniView.at(o, Watch.place(int(mem.point), n), 0).x
		MiniView.arrow(o, Vector2(px, line_y + cell * 0.7), Vector2(0, -1), cell * 0.55, Palette.YOU, true)
		var left: float = clampf((float(mem.by) - now) / maxf(1.0, float(mem.by) - float(mem.from)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	if mem.phase == "reveal":
		var age: float = MiniView.since(o, mem.chosen_at, Watch.REVEAL_MS)
		var cx: float = MiniView.at(o, Watch.place(int(mem.changed), n), 0).x
		o.draw_arc(Vector2(cx, line_y - cell * 1.25), cell * (0.6 + 0.12 * sin(age * PI)), 0.0, TAU, 24, Palette.MERCY, 3.0)
		if not mem.good:
			if int(mem.chosen) >= 0:
				var wx: float = MiniView.at(o, Watch.place(int(mem.chosen), n), 0).x
				o.draw_arc(Vector2(wx, line_y - cell * 1.25), cell * 0.6, 0.0, TAU, 24, Palette.WARN, 3.0)
			o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - age)))
