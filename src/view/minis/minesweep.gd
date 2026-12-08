## Minesweep's picture (rules/minigames/minesweep.gd): the strip of fifteen tiles, those not turned over raised and dark, those turned
## over flat with dots round the rim (one for each mine touching them). A mine that went off shows black with a burst. The far edge
## is a line of flags (the monster's colour) and the foot of the box a line of stakes. A bar runs down for the time.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Minesweep = preload("res://src/rules/minigames/minesweep.gd")
const Palette = preload("res://src/view/palette.gd")

const RIM := [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0)]


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("shown") or int(mem.layout) == 0:
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	for x in 7:
		var flag: Vector2 = MiniView.at(o, x, 0)
		o.draw_line(flag + Vector2(-cell * 0.2, cell * 0.3), flag + Vector2(-cell * 0.2, -cell * 0.3), Palette.DIM, 1.5)
		o.draw_colored_polygon(PackedVector2Array([flag + Vector2(-cell * 0.2, -cell * 0.3), flag + Vector2(cell * 0.15, -cell * 0.18), flag + Vector2(-cell * 0.2, -cell * 0.06)]), Color(accent, 0.8))
	for i in Minesweep.COLS * Minesweep.ROWS:
		var c := Vector2i(Minesweep.X0 + i % Minesweep.COLS, Minesweep.Y0 + i / Minesweep.COLS)
		var at: Vector2 = MiniView.at(o, c.x, c.y)
		var tile := Rect2(at - Vector2(cell, cell) * 0.46, Vector2(cell, cell) * 0.92)
		var shown: bool = int(mem.shown) & (1 << i) != 0
		var boomed: bool = int(mem.boomed) & (1 << i) != 0
		if boomed:
			o.draw_rect(tile, Color(0.05, 0.05, 0.06))
			o.draw_circle(at, cell * 0.2, Color(0.2, 0.2, 0.24))
			var k: float = MiniView.since(o, mem.boom_at, Minesweep.BOOM_MS)
			if k < 1.0 and int(mem.boom) == i:
				o.draw_circle(at, cell * (0.3 + 0.7 * k), Color(Palette.WARN, 0.5 * (1.0 - k)))
		elif shown:
			o.draw_rect(tile, Color(0.16, 0.16, 0.18))
			o.draw_rect(tile, Color(Palette.DIM, 0.5), false, 1.0)
			var n: int = Minesweep.touching(int(mem.mines), i)
			for j in n:
				o.draw_circle(at + RIM[j] * cell * 0.27, cell * 0.075, accent)
		else:
			o.draw_rect(tile, Color(0.34, 0.33, 0.31))
			o.draw_line(tile.position, tile.position + Vector2(tile.size.x, 0), Color(0.6, 0.58, 0.54), 2.0)
			o.draw_line(tile.position, tile.position + Vector2(0, tile.size.y), Color(0.6, 0.58, 0.54), 2.0)
			o.draw_line(tile.end, tile.end - Vector2(tile.size.x, 0), Color(0.12, 0.12, 0.13), 2.0)
			o.draw_line(tile.end, tile.end - Vector2(0, tile.size.y), Color(0.12, 0.12, 0.13), 2.0)
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		o.draw_rect(Rect2(b.position, Vector2(b.size.x, cell)), Color(Palette.MERCY, 0.3 * (1.0 - done)))
	var hit: float = MiniView.since(o, mem.boom_at, 450.0)
	if hit < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.15 * (1.0 - hit)))
	if mem.phase == "cross":
		var left: float = clampf((float(mem.ends) - now) / maxf(1.0, Minesweep.lay_ms(run)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 4.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.7))
