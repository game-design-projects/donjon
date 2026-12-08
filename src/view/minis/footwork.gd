## Footwork's picture (rules/minigames/footwork.gd): the fencer in the monster's colour on the left, a blade three squares long
## from her hand; it glows where the tip just touches you, and runs through you when she is too close. A ring round you fills as the
## touch builds up.
extends RefCounted

const Footwork = preload("res://src/rules/minigames/footwork.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("f"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var slide: float = MiniView.since(o, mem.stepped_at, 160.0)
	var fx: float = lerpf(float(mem.from_f), float(mem.f), slide)
	var at: Vector2 = MiniView.at(o, fx, Footwork.ROW)
	var d: int = Footwork.distance(run)
	var col: Color = Palette.MERCY if d == Footwork.BLADE else (Palette.WARN if d < Footwork.BLADE else Palette.DIM)
	# the strip she fences on
	var left: Vector2 = MiniView.at(o, 0, Footwork.ROW)
	var right: Vector2 = MiniView.at(o, 6, Footwork.ROW)
	o.draw_line(left + Vector2(-cell * 0.5, cell * 0.42), right + Vector2(cell * 0.5, cell * 0.42), Color(Palette.DIM, 0.6), 2.0)
	# the blade, from her hand
	var hand: Vector2 = at + Vector2(cell * 0.25, -cell * 0.05)
	var tip: Vector2 = MiniView.at(o, fx + Footwork.BLADE, Footwork.ROW) + Vector2(-cell * 0.5, -cell * 0.05)
	o.draw_line(hand, tip, col, 2.5)
	o.draw_circle(tip, 2.5, col)
	# her: a head, a body, a stance
	o.draw_circle(at + Vector2(0, -cell * 0.22), cell * 0.14, accent)
	o.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -cell * 0.08), at + Vector2(cell * 0.2, cell * 0.38), at + Vector2(-cell * 0.2, cell * 0.38)]), accent.darkened(0.15))
	var me: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	var fill: float = clampf(float(mem.meter) / Footwork.FILL_MS, 0.0, 1.0)
	if fill > 0.0:
		o.draw_arc(me, cell * 0.42, -PI / 2.0, -PI / 2.0 + TAU * fill, 24, Palette.MERCY, 2.5)
	var pricked: float = MiniView.since(o, mem.pricked_at, 380.0)
	if pricked < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.18 * (1.0 - pricked)))
	var filled: float = MiniView.since(o, mem.filled_at, 450.0)
	if filled < 1.0:
		o.draw_arc(me, cell * (0.45 + 0.5 * filled), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - filled), 2.0)
