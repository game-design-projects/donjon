## Beachcomb's picture (rules/minigames/beachcomb.gd): the dry strip at the left, sand-coloured; the sea from the right edge of
## the water in the monster's colour with a wavy white line of foam, drawn as far as it has come; shells as little fans where
## the sand shows; the ones you carry as a row of them over you. A sweep throws a splash of rings over the square.
extends RefCounted

const Beachcomb = preload("res://src/rules/minigames/beachcomb.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const SAND := Color("#e8d6a0")
const SHELL := Color("#fff1d6")


static func _shell(o, at: Vector2, r: float) -> void:
	var pts := PackedVector2Array([at + Vector2(0, r * 0.7)])
	for i in 7:
		var a: float = PI + PI * i / 6.0
		pts.append(at + Vector2(cos(a) * r, sin(a) * r * 0.9 + r * 0.3))
	o.draw_colored_polygon(pts, SHELL)
	for i in 3:
		var a: float = PI * (1.25 + 0.25 * i)
		o.draw_line(at + Vector2(0, r * 0.7), at + Vector2(cos(a) * r, sin(a) * r * 0.9 + r * 0.3), Color(0.7, 0.55, 0.4), 1.0)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("shells"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	o.draw_rect(Rect2(b.position, Vector2(cell, b.size.y)), Color(SAND, 0.18))
	var edge: float = b.position.x + clampf(Beachcomb.front(run, now), 1.0, 7.0) * cell
	for s in mem.shells:
		if not Beachcomb.wet(run, s.x, now):
			var at: Vector2 = MiniView.at(o, s.x, s.y)
			_shell(o, at, cell * 0.2)
	var pts := PackedVector2Array()
	for i in 15:
		var y: float = b.position.y + b.size.y * i / 14.0
		pts.append(Vector2(edge + sin(now / 220.0 + i * 1.1) * 3.0, y))
	var sea := PackedVector2Array(pts)
	sea.append(Vector2(b.end.x, b.end.y))
	sea.append(Vector2(b.end.x, b.position.y))
	o.draw_colored_polygon(sea, Color(accent, 0.38))
	o.draw_polyline(pts, Color(Palette.INK, 0.8), 2.0)
	if mem.carry > 0:
		var over: Vector2 = MiniView.at(o, run.soul.x, run.soul.y) + Vector2(0, -cell * 0.46)
		for i in mem.carry:
			_shell(o, over + Vector2((i - (mem.carry - 1) * 0.5) * cell * 0.3, 0), cell * 0.13)
	var swept: float = MiniView.since(o, mem.swept_at, 500.0)
	if swept < 1.0 and mem.swept.x >= 0:
		var at: Vector2 = MiniView.at(o, mem.swept.x, mem.swept.y)
		o.draw_arc(at, cell * (0.3 + 0.6 * swept), 0.0, TAU, 20, Color(Palette.WARN, 1.0 - swept), 2.0)
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - swept)))
	var kept: float = MiniView.since(o, mem.kept_at, 450.0)
	if kept < 1.0:
		o.draw_rect(Rect2(b.position, Vector2(cell, b.size.y)), Color(Palette.MERCY, 0.3 * (1.0 - kept)))
