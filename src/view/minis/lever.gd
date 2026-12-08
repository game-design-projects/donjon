## Lever's picture (rules/minigames/lever.gd): a ledge high on the left wall, a bar along the bottom of the box over a stone you
## slide, the boulder (bigger for heavier) on its left end and you on its right. A stamp tips the bar and throws the boulder in an
## arc: onto the ledge, back down on the bar, or over and down onto you.
extends RefCounted

const Lever = preload("res://src/rules/minigames/lever.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("f"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var ledge: Array = Lever.LEDGE[run.level - 1]
	# the ledge: its top edge is the lowest throw that lands, its height the span of throws that do
	var ledge_lo: Vector2 = MiniView.at(o, 0, 5.0 - ledge[0] * 0.55)
	var ledge_hi: Vector2 = MiniView.at(o, 0, 5.0 - ledge[1] * 0.55)
	o.draw_rect(Rect2(ledge_hi.x - cell * 0.5, ledge_hi.y, cell * 1.2, ledge_lo.y - ledge_hi.y + 3.0), Color(Palette.MERCY, 0.25))
	o.draw_rect(Rect2(ledge_hi.x - cell * 0.5, ledge_lo.y, cell * 1.2, 4.0), MiniView.ROCK_LINE)
	var pivot: Vector2 = MiniView.at(o, mem.f, 5.6)
	var tilt: float = 0.18 if mem.flying and now - float(mem.thrown_at) < Lever.FLY_MS else 0.0
	var left: Vector2 = MiniView.at(o, 0, 5.3)
	var right: Vector2 = MiniView.at(o, Lever.BAR, 5.3)
	var l2: Vector2 = pivot + (left - pivot).rotated(tilt)
	var r2: Vector2 = pivot + (right - pivot).rotated(tilt)
	o.draw_line(l2, r2, Color("#9a7a4a"), 5.0)
	o.draw_colored_polygon(PackedVector2Array([pivot + Vector2(0, -2), pivot + Vector2(cell * 0.4, cell * 0.5), pivot + Vector2(-cell * 0.4, cell * 0.5)]), MiniView.ROCK)
	MiniView.soul(o, run, r2 + Vector2(0, -cell * 0.4), 8.0)
	var r: float = cell * (0.2 + 0.07 * int(mem.w))
	var at: Vector2 = l2 + Vector2(0, -r)
	if mem.flying:
		var p: float = clampf((now - float(mem.thrown_at)) / Lever.FLY_MS, 0.0, 1.0)
		var top: float = 5.0 - int(mem.throw) * 0.55
		var end: Vector2 = ledge_lo + Vector2(cell * 0.1, -r) if Lever.lands(run, mem.throw) else (r2 if int(mem.throw) > ledge[1] else l2 + Vector2(0, -r))
		at = at.lerp(end, p) + Vector2(0, -sin(p * PI) * maxf(0.0, (5.0 - top)) * cell * 0.9)
	_boulder(o, at, r, accent)
	var rolled: float = MiniView.since(o, mem.rolled_at, 400.0)
	if rolled < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - rolled)))


static func _boulder(o, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		var a := TAU * i / 9.0
		pts.append(at + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.86))
	o.draw_colored_polygon(pts, col.darkened(0.25))
	pts.append(pts[0])
	o.draw_polyline(pts, MiniView.ROCK_LINE, 1.5)
