## Tug's picture (rules/minigames/tug.gd): you on the left, the cobra coiled on the right, the rope between: it sags when slack and
## draws straight and trembles when taut. A knot on it moves toward you as you haul; a drag jerks you across the floor.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Tug = preload("res://src/rules/minigames/tug.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("segs"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var tau: float = Tug.tension(run, now)
	var jerk: float = 1.0 - MiniView.since(o, mem.dragged_at, 260.0)
	var hand: Vector2 = MiniView.at(o, 1.0 + jerk * 0.9, 3.0)
	var coil: Vector2 = MiniView.at(o, 5.6, 3.0)
	var pts := PackedVector2Array()
	var sag: float = (1.0 - tau) * cell * 1.6
	var shake: float = tau * tau * 1.4 * sin(now / 25.0)
	for i in 17:
		var u: float = i / 16.0
		pts.append(hand.lerp(coil, u) + Vector2(0.0, sin(u * PI) * sag + shake * sin(u * PI)))
	o.draw_polyline(pts, Color("#c9b58a"), 3.0)
	var knot_u: float = lerpf(0.82, 0.18, float(mem.hauled) / Tug.HAUL[run.level - 1])
	var knot: Vector2 = pts[int(round(knot_u * 16.0))]
	o.draw_circle(knot, cell * 0.12, Palette.YOU)
	MiniView.soul(o, run, hand + Vector2(-cell * 0.3, 0.0), 8.0)
	# the cobra: coils and a hood
	for i in 3:
		o.draw_circle(coil + Vector2(cell * (0.2 + 0.18 * i), cell * (0.4 - 0.22 * i)), cell * 0.3, accent.darkened(0.1 * i))
	o.draw_colored_polygon(PackedVector2Array([coil + Vector2(0, -cell * 0.1), coil + Vector2(cell * 0.5, -cell * 0.6), coil + Vector2(cell * 0.2, -cell * 0.05), coil + Vector2(cell * 0.5, cell * 0.4)]), accent)
	o.draw_circle(coil + Vector2(cell * 0.12, -cell * 0.2), 2.0, Color.BLACK)
	# the rope's slackness, as a gauge for the eye: a bar at the bottom that is full when it is safe to pull
	var safe: bool = tau < Tug.SLACK_BELOW
	o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * (1.0 - tau), 3.0), Color(Palette.MERCY if safe else Palette.WARN, 0.8))
	var drag: float = MiniView.since(o, mem.dragged_at, 400.0)
	if drag < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - drag)))
	var won: float = MiniView.since(o, mem.hauled_at, 450.0)
	if won < 1.0:
		o.draw_arc(coil, cell * (0.5 + 0.8 * won), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - won), 2.0)
