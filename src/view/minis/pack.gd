## Pack's picture (rules/minigames/pack.gd): the wall of rock across the two bottom rows with the gap cut in it (outlined), and the
## block (the monster's colour) hanging above, falling a square at a time; a ghost of where it will stop shows once it is over the
## gap. A good fit flashes the gap gold; a bad one cracks the wall and flashes the box.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Pack = preload("res://src/rules/minigames/pack.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("cells", []).is_empty() or int(mem.round) == 0:
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for y in range(Pack.WALL_ROW, 7):
		for x in 7:
			var p := Vector2i(x, y)
			var r: Rect2 = MiniView.cell(o, y * 7 + x)
			if mem.gap.has(p):
				o.draw_rect(r.grow(-2.0), Color(Palette.DIM, 0.12))
				o.draw_rect(r.grow(-2.0), Color(Palette.INK, 0.6), false, 1.5)
			else:
				o.draw_rect(r.grow(-1.0), MiniView.ROCK)
				o.draw_rect(r.grow(-1.0), MiniView.ROCK_LINE, false, 1.0)
	var fit: bool = Pack.same(mem.cells, mem.target) and int(mem.x) == int(mem.gx)
	for c in mem.cells:
		var p: Vector2i = c + Vector2i(mem.x, mem.y)
		var r: Rect2 = MiniView.cell(o, p.y * 7 + p.x)
		var col: Color = accent if mem.phase != "reveal" or mem.good else accent.darkened(0.3)
		o.draw_rect(r.grow(-2.0), col)
		o.draw_rect(r.grow(-2.0), Color(1, 1, 1, 0.35), false, 1.0)
	if mem.phase == "fall" and fit:
		for c in mem.cells:
			var p: Vector2i = c + Vector2i(mem.x, Pack.WALL_ROW)
			o.draw_rect(MiniView.cell(o, p.y * 7 + p.x).grow(-5.0), Color(Palette.MERCY, 0.35))
	var since: float = MiniView.since(o, mem.locked_at, Pack.REVEAL_MS)
	if mem.phase == "reveal" and since < 1.0:
		if mem.good:
			for k in mem.gap:
				o.draw_rect(MiniView.cell(o, k.y * 7 + k.x).grow(-2.0), Color(Palette.MERCY, 0.6 * (1.0 - since)))
		else:
			o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - since)))
