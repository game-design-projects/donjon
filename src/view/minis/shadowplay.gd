## Shadow play's picture (rules/minigames/shadowplay.gd): your lamp glows, each pillar throws a dark wedge away from it to the box's
## edge, and the sleeper lies in the monster's colour with a ring that fills as it wakes: eyes shut in shadow, an eye open in light.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const ShadowPlay = preload("res://src/rules/minigames/shadowplay.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("sleeper") or mem.pillars.is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var lamp: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	o.draw_circle(lamp, cell * 0.9, Color(1.0, 0.95, 0.7, 0.07))
	o.draw_circle(lamp, cell * 0.55, Color(1.0, 0.95, 0.7, 0.1))
	var box_poly := PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)])
	for p in mem.pillars:
		var centre: Vector2 = MiniView.at(o, p.x, p.y)
		var half: float = cell * ShadowPlay.SOLID / 2.0
		var corners: Array = [centre + Vector2(-half, -half), centre + Vector2(half, -half), centre + Vector2(half, half), centre + Vector2(-half, half)]
		var base: float = (centre - lamp).angle()
		var lo := 0.0
		var hi := 0.0
		var lo_c: Vector2 = corners[0]
		var hi_c: Vector2 = corners[0]
		for c in corners:
			var a: float = wrapf((c - lamp).angle() - base, -PI, PI)
			if a < lo:
				lo = a
				lo_c = c
			if a > hi:
				hi = a
				hi_c = c
		var far_lo: Vector2 = lo_c + (lo_c - lamp).normalized() * cell * 12.0
		var far_hi: Vector2 = hi_c + (hi_c - lamp).normalized() * cell * 12.0
		var wedge := PackedVector2Array([lo_c, hi_c, far_hi, far_lo])
		for poly in Geometry2D.intersect_polygons(wedge, box_poly):
			o.draw_colored_polygon(poly, Color(0, 0, 0, 0.6))
	var s: Vector2 = MiniView.at(o, mem.sleeper.x, mem.sleeper.y)
	var lit: bool = not ShadowPlay.shaded(run.soul, mem.sleeper, mem.pillars)
	o.draw_circle(s, cell * 0.3, accent.darkened(0.2) if not lit else accent)
	if lit:
		o.draw_circle(s + Vector2(cell * 0.02, -cell * 0.03), cell * 0.12, Color.WHITE)
		o.draw_circle(s + Vector2(cell * 0.04, -cell * 0.03), cell * 0.06, Color.BLACK)
	else:
		o.draw_line(s + Vector2(-cell * 0.14, -cell * 0.02), s + Vector2(cell * 0.14, -cell * 0.02), Color.BLACK, 2.0)
	var wake: float = clampf(float(mem.wake), 0.0, 1.0)
	o.draw_arc(s, cell * 0.42, -PI / 2.0, -PI / 2.0 + TAU * wake, 24, Palette.WARN, 2.5)
	var calm: float = clampf(float(mem.calm) / ShadowPlay.HOLD_MS, 0.0, 1.0)
	if calm > 0.0:
		o.draw_arc(lamp, cell * 0.42, -PI / 2.0, -PI / 2.0 + TAU * calm, 20, Palette.MERCY, 2.0)
	if mem.phase == "gap":
		var x: float = MiniView.since(o, mem.ended_at, 450.0)
		if x < 1.0:
			o.draw_rect(b, Color(Palette.MERCY if mem.result == "lulled" else Palette.WARN, 0.16 * (1.0 - x)))
