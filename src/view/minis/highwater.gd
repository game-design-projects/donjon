## High water's picture (rules/minigames/highwater.gd): the sea in the box, rising and falling in the monster's colour; each high
## water so far is a pebble on the beach, a wave along, at the height it reached; the next wave's place is empty with a gold mark
## on it that you slide up and down. Then the sea rises to the true high: a pebble lands on it, gold if the mark was there, and a
## red ring where the mark was if it was not.
extends RefCounted

const HighWater = preload("res://src/rules/minigames/highwater.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


## The sea's height at the overlay's clock, in squares up the box.
static func level(o, run) -> float:
	var mem: Dictionary = run.mem
	var now: float = o.clock_ms
	var w: float = HighWater.wave_ms(run)
	match str(mem.phase):
		"watch":
			var k: int = clampi(int((now - float(mem.watch_from)) / w), 0, mem.peaks.size() - 1)
			var u: float = clampf((now - float(mem.watch_from)) / w - k, 0.0, 1.0)
			return HighWater.LOW + (float(mem.peaks[k]) - HighWater.LOW) * (1.0 - cos(u * TAU)) * 0.5
		"reveal":
			var u: float = clampf((now - float(mem.reveal_at)) / HighWater.REVEAL_MS, 0.0, 1.0)
			return HighWater.LOW + (float(mem.answer) - HighWater.LOW) * (1.0 - cos(u * TAU)) * 0.5
	return HighWater.LOW + 0.08 * sin(now / 300.0)


static func _x(o, i: int, n: int) -> float:
	return MiniView.at(o, (float(i) + 0.5) * 7.0 / float(n) - 0.5, 0.0).x


static func _y(o, height: float) -> float:
	return MiniView.box(o).end.y - height * MiniView.cell_size(o)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.is_empty() or (mem.peaks.is_empty() and mem.phase == "next"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var n: int = mem.peaks.size() + 1
	var lvl: float = level(o, run)
	var pts := PackedVector2Array()
	for i in 29:
		var x: float = b.position.x + b.size.x * i / 28.0
		pts.append(Vector2(x, _y(o, lvl) + sin(now / 240.0 + i * 0.8) * 1.8))
	var fill := PackedVector2Array(pts)
	fill.append(b.end)
	fill.append(Vector2(b.position.x, b.end.y))
	o.draw_colored_polygon(fill, Color(accent, 0.28))
	o.draw_polyline(pts, accent, 1.5)
	var shown: int = mem.peaks.size()
	if mem.phase == "watch":
		shown = clampi(int((now - float(mem.watch_from)) / HighWater.wave_ms(run) + 0.5), 0, mem.peaks.size())
	for i in shown:
		var at := Vector2(_x(o, i, n), _y(o, float(mem.peaks[i])))
		o.draw_circle(at, cell * 0.14, Palette.INK)
		o.draw_circle(at, cell * 0.14, Palette.DIM)
		o.draw_circle(at, cell * 0.09, Palette.INK)
	var col: float = _x(o, n - 1, n)
	if mem.phase == "choose":
		var my: float = _y(o, float(mem.marker))
		o.draw_line(Vector2(b.position.x, my), Vector2(b.end.x, my), Color(Palette.MERCY, 0.25), 1.0)
		o.draw_line(Vector2(col - cell * 0.4, my), Vector2(col + cell * 0.4, my), Palette.MERCY, 2.5)
		MiniView.diamond(o, Vector2(col, my), 6.0, Palette.MERCY)
		var left: float = 1.0 - clampf((now - float(mem.choose_from)) / maxf(1.0, float(mem.choose_by) - float(mem.choose_from)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.MERCY, 0.7))
	elif mem.phase == "reveal":
		var u: float = clampf((now - float(mem.reveal_at)) / HighWater.REVEAL_MS, 0.0, 1.0)
		var at := Vector2(col, _y(o, float(mem.answer)))
		if u >= 0.4:
			o.draw_circle(at, cell * 0.16, Palette.MERCY if mem.good else Palette.INK)
		if mem.chosen > 0:
			var mark := Vector2(col, _y(o, float(mem.chosen)))
			if mem.good:
				o.draw_arc(mark, cell * (0.3 + 0.5 * u), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - u), 2.0)
			else:
				o.draw_arc(mark, cell * 0.28, 0.0, TAU, 20, Palette.WARN, 2.0)
		if not mem.good:
			o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - u)))
