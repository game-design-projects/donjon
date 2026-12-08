## Fill's picture (rules/minigames/fill.gd): the spout on a rail along the top, its stream of globs down the lane (to the floor
## where no jar is), and your jar along the foot, full to the monster's colour as far as it has been filled, with a gold line on
## its side. A spill splashes red; a good fill sparkles.
extends RefCounted

const Fill = preload("res://src/rules/minigames/fill.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("col"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var moving: float = clampf((now - float(mem.moved_at)) / maxf(1.0, float(mem.moving_until) - float(mem.moved_at)), 0.0, 1.0)
	var x: float = lerpf(float(mem.from), float(mem.to), moving) if not Fill.flowing(mem, now) else float(mem.to)
	var nozzle: Vector2 = MiniView.at(o, x, 0.0) + Vector2(0, -cell * 0.1)
	o.draw_line(Vector2(b.position.x + 4.0, nozzle.y - cell * 0.35), Vector2(b.end.x - 4.0, nozzle.y - cell * 0.35), Palette.DIM, 2.0)
	o.draw_colored_polygon(PackedVector2Array([nozzle + Vector2(-cell * 0.34, -cell * 0.3), nozzle + Vector2(cell * 0.34, -cell * 0.3), nozzle + Vector2(cell * 0.12, cell * 0.28), nozzle + Vector2(-cell * 0.12, cell * 0.28)]), accent.darkened(0.15))
	var jar_x: float = MiniView.at(o, run.soul.x, 0).x
	var under: bool = Fill.flowing(mem, now) and run.soul.x == int(mem.to)
	var foot: float = MiniView.at(o, 0, Fill.ROW).y + cell * 0.46
	if Fill.flowing(mem, now):
		var top: float = nozzle.y + cell * 0.3
		var end: float = (foot - cell * 1.45) if under else foot
		o.draw_line(Vector2(nozzle.x, top), Vector2(nozzle.x, end), Color(accent, 0.55), 3.0)
		for i in 5:
			var p: float = fposmod(now / 420.0 + i / 5.0, 1.0)
			o.draw_circle(Vector2(nozzle.x, lerpf(top, end, p)), cell * 0.1, accent)
		if not under:
			o.draw_circle(Vector2(nozzle.x, foot - 2.0), cell * 0.22, Color(accent, 0.6))
	# the jar: a tall glass over your square
	var w: float = cell * 0.42
	var h: float = cell * 1.45
	var base := Vector2(jar_x, foot)
	var inner := Rect2(base + Vector2(-w, -h), Vector2(w * 2.0, h))
	o.draw_rect(inner, Color(0.07, 0.08, 0.1))
	var level: float = clampf(float(mem.level), 0.0, 1.0) if not Fill.flowing(mem, now) or run.soul.x == int(mem.to) else 0.0
	if level > 0.0:
		o.draw_rect(Rect2(base + Vector2(-w, -h * level), Vector2(w * 2.0, h * level)), Color(accent, 0.85))
	o.draw_polyline(PackedVector2Array([base + Vector2(-w - 2.0, -h - 2.0), base + Vector2(-w - 2.0, 2.0), base + Vector2(w + 2.0, 2.0), base + Vector2(w + 2.0, -h - 2.0)]), Palette.INK, 2.0)
	var line_y: float = base.y - h * float(mem.line)
	o.draw_line(Vector2(base.x - w - 7.0, line_y), Vector2(base.x + w + 7.0, line_y), Palette.MERCY, 2.5)
	o.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w - 11.0, line_y - 4.0), Vector2(base.x - w - 4.0, line_y), Vector2(base.x - w - 11.0, line_y + 4.0)]), Palette.MERCY)
	MiniView.soul(o, run, Vector2(base.x, base.y - cell * 0.06), 5.0)
	var spill: float = MiniView.since(o, mem.spilled_at, Fill.SPILL_MS)
	if spill < 1.0:
		for i in 6:
			var a: float = PI * (1.1 + 0.16 * i)
			o.draw_circle(base + Vector2(cos(a), sin(a)) * cell * (0.4 + 0.9 * spill), cell * 0.1 * (1.0 - spill) + 1.0, Color(Palette.WARN, 1.0 - spill))
		o.draw_rect(Rect2(b.position.x, foot - cell * 1.2, b.size.x, cell * 1.3), Color(Palette.WARN, 0.15 * (1.0 - spill)))
	var done: float = MiniView.since(o, mem.done_at, 500.0)
	if done < 1.0:
		o.draw_arc(base + Vector2(0, -h * 0.5), cell * (0.6 + 0.6 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
