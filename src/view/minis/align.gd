## Align's picture (rules/minigames/align.gd): the rings, one inside another, drawn round the middle of the box; each ring a
## circle with six notches, a little stone of a different shape in each notch and one gem (a gold diamond) among them; the ring
## you are at is drawn thick with your soul's diamond beside it. A bright line runs from the middle to the top, the line the
## gems must stand on. Set, it flashes; jammed, the box does.
extends RefCounted

const Align = preload("res://src/rules/minigames/align.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const TURN_MS := 160.0


static func _notch_at(centre: Vector2, radius: float, k: float) -> Vector2:
	var a: float = -PI * 0.5 + k * TAU / float(Align.NOTCHES)
	return centre + Vector2(cos(a), sin(a)) * radius


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("gems", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var centre: Vector2 = b.get_center()
	var n: int = mem.gems.size()
	var set: bool = mem.gems.all(func(g): return g == 0)
	var line_col: Color = Color(Palette.MERCY, 0.9 if set else 0.5)
	o.draw_line(centre, centre + Vector2(0, -cell * 3.4), line_col, 2.0)
	for r in n:
		var radius: float = cell * (3.05 - r * (2.2 / float(maxi(1, n - 1))) if n > 1 else 2.0)
		var chosen: bool = r == mem.sel and not mem.pending
		o.draw_arc(centre, radius, 0.0, TAU, 40, Color(accent, 0.95 if chosen else 0.4), 4.0 if chosen else 2.0)
		var k: float = clampf((now - float(mem.moved[r])) / TURN_MS, 0.0, 1.0)
		var shown: float = lerpf(float(mem.prev[r]), float(mem.gems[r]), k * k * (3.0 - 2.0 * k))
		var diff: float = float(mem.gems[r]) - float(mem.prev[r])
		if absf(diff) > Align.NOTCHES / 2.0: # the short way round
			var wrap: float = float(Align.NOTCHES) * (1.0 if diff < 0.0 else -1.0)
			shown = lerpf(float(mem.prev[r]), float(mem.gems[r]) + wrap, k * k * (3.0 - 2.0 * k))
		for j in Align.NOTCHES:
			var at: Vector2 = _notch_at(centre, radius, float(j) + (shown - float(mem.gems[r])))
			if j == mem.gems[r]:
				MiniView.diamond(o, at, cell * 0.2, Palette.MERCY)
			else:
				var stone := Color(Palette.INK, 0.5)
				match (r + j) % 3:
					0:
						o.draw_circle(at, cell * 0.08, stone)
					1:
						o.draw_rect(Rect2(at - Vector2(cell * 0.07, cell * 0.07), Vector2(cell * 0.14, cell * 0.14)), stone)
					_:
						o.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -cell * 0.09), at + Vector2(cell * 0.09, cell * 0.07), at + Vector2(-cell * 0.09, cell * 0.07)]), stone)
		if chosen:
			MiniView.soul(o, run, centre + Vector2(-radius - cell * 0.0, 0), 5.0)
	if not mem.pending:
		var left: float = 1.0 - clampf((now - float(mem.from)) / Align.round_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN if left < 0.25 else Palette.MERCY, 0.8))
	var jam: float = MiniView.since(o, mem.jam_at, 450.0)
	if jam < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - jam)))
	var done: float = MiniView.since(o, mem.done_at, 400.0)
	if done < 1.0:
		o.draw_arc(centre, cell * (0.6 + 2.4 * done), 0.0, TAU, 32, Color(Palette.MERCY, 1.0 - done), 2.5)
