## Brake's picture (rules/minigames/brake.gd): a slope across the box, falling away to the right, a flag on it, the boulder rolling
## (turning as it goes, with dust behind when it is quick). Each tap throws a spark at the wheel; the flag's square lights when
## the boulder stops on it.
extends RefCounted

const Brake = preload("res://src/rules/minigames/brake.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const DROP := 0.16 # how far the slope falls, in squares, for each square across


static func _slope_at(o, x: float) -> Vector2:
	return MiniView.at(o, x, 3.3 + DROP * x)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("flag"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var pts := PackedVector2Array([_slope_at(o, -0.5), _slope_at(o, 6.5), _slope_at(o, 6.5) + Vector2(0, cell * 0.6), _slope_at(o, -0.5) + Vector2(0, cell * 0.6)])
	o.draw_colored_polygon(pts, Color(0.1, 0.1, 0.12))
	o.draw_line(_slope_at(o, -0.5), _slope_at(o, 6.5), MiniView.ROCK_LINE, 2.0)
	# the flag
	var fp: Vector2 = _slope_at(o, float(mem.flag))
	var stopped: bool = mem.result == "stopped" and mem.phase == "gap"
	var half: float = cell * Brake.TOLERANCE[run.level - 1]
	o.draw_rect(Rect2(fp + Vector2(-half, -2.0), Vector2(half * 2.0, 4.0)), Color(Palette.MERCY, 0.9 if stopped else 0.35))
	o.draw_line(fp, fp + Vector2(0, -cell * 0.95), Palette.INK, 2.0)
	o.draw_colored_polygon(PackedVector2Array([fp + Vector2(0, -cell * 0.95), fp + Vector2(cell * 0.45, -cell * 0.75), fp + Vector2(0, -cell * 0.55)]), accent)
	# the boulder
	var x: float = float(mem.x)
	var r: float = cell * 0.34
	var at: Vector2 = _slope_at(o, x) + Vector2(0, -r)
	if mem.phase == "gap" and mem.result == "away":
		var fall: float = MiniView.since(o, mem.ended_at, 500.0)
		at += Vector2(cell * 0.6 * fall, cell * 1.4 * fall * fall)
	var v: float = float(mem.v)
	if v > 3.0:
		for i in 3:
			o.draw_line(at + Vector2(-r * (1.2 + 0.5 * i), -r * 0.3 + i * r * 0.3), at + Vector2(-r * (1.9 + 0.7 * i), -r * 0.3 + i * r * 0.3), Color(1, 1, 1, 0.25), 1.5)
	var pts2 := PackedVector2Array()
	for i in 9:
		var a: float = TAU * i / 9.0 + x * 2.6
		pts2.append(at + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.88))
	o.draw_colored_polygon(pts2, accent.darkened(0.25))
	pts2.append(pts2[0])
	o.draw_polyline(pts2, MiniView.ROCK_LINE, 1.5)
	var tap: float = MiniView.since(o, mem.tapped_at, 200.0)
	if tap < 1.0:
		for i in 3:
			o.draw_circle(at + Vector2(r * (0.4 + tap), r * 0.8 - i * 2.0 * tap * 2.0), 1.6, Color(Palette.YOU, 1.0 - tap))
	if stopped:
		var s: float = MiniView.since(o, mem.ended_at, 450.0)
		if s < 1.0:
			o.draw_arc(fp, cell * (0.4 + 0.6 * s), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - s), 2.0)
	if mem.phase == "gap" and mem.result == "away":
		var a2: float = MiniView.since(o, mem.ended_at, 400.0)
		if a2 < 1.0:
			o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - a2)))
