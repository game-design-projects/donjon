## Cairn's picture (rules/minigames/cairn.gd): the stones of the cairn, each a slab in the monster's colour, the one sliding above
## them lighter, and what hangs over falling away and fading. Built, the cairn glows; fallen, it shakes.
extends RefCounted

const Cairn = preload("res://src/rules/minigames/cairn.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("layers"):
		return
	var cell: float = MiniView.cell_size(o)
	var shake: float = (1.0 - MiniView.since(o, mem.down_at, 400.0)) * 3.0
	var glow: float = 1.0 - MiniView.since(o, mem.built_at, 500.0)
	for i in mem.layers.size():
		var l: Dictionary = mem.layers[i]
		_slab(o, l.x, l.w, Cairn.Dodge.ROWS - 1 - i, cell, accent.darkened(0.15 * (i % 2)), Vector2(sin(o.clock_ms / 30.0) * shake, 0))
		if glow > 0.0:
			var r := Rect2(MiniView.at(o, l.x, Cairn.Dodge.ROWS - 1 - i) - Vector2(cell, cell) / 2.0, Vector2(cell * l.w, cell))
			o.draw_rect(r, Color(Palette.MERCY, 0.4 * glow))
	if not mem.get("restart", false):
		_slab(o, mem.x, mem.w, Cairn.row(run), cell, accent.lightened(0.25), Vector2.ZERO)
	for f in mem.fell:
		var k: float = MiniView.since(o, f.t, 500.0)
		if k < 1.0:
			var at: Vector2 = MiniView.at(o, f.c, f.r) + Vector2(0, k * cell * 2.0)
			o.draw_rect(Rect2(at - Vector2(cell, cell) * 0.45, Vector2(cell, cell) * 0.9), Color(accent, 1.0 - k))


static func _slab(o, x: int, w: int, r: int, cell: float, col: Color, off: Vector2) -> void:
	var at: Vector2 = MiniView.at(o, x, r) - Vector2(cell, cell) / 2.0 + off
	var rect := Rect2(at + Vector2(1, 2), Vector2(cell * w - 2, cell - 4))
	o.draw_rect(rect, col)
	o.draw_rect(rect, MiniView.ROCK_LINE, false, 1.0)
