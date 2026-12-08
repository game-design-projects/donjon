## Focus's picture (rules/minigames/focus.gd): the eye, big in the middle of the box: sharp it is one crisp outline with a bright
## pupil; the further the lens is off, the more it smears into ghosts of itself. Under it the rail with its notches and the lens.
extends RefCounted

const Focus = preload("res://src/rules/minigames/focus.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("target"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var eye: Vector2 = MiniView.at(o, 3, 2.3)
	var blurred: int = Focus.blur(run, mem.p)
	var spread: float = cell * 0.13 * blurred
	var copies: int = 1 if blurred == 0 else 6
	for i in copies:
		var a: float = TAU * i / 6.0 + 0.5
		var shift: Vector2 = Vector2(cos(a), sin(a)) * spread
		_eye(o, eye + shift, cell, accent, blurred == 0, 1.0 if blurred == 0 else 0.22)
	# the rail and the lens
	var n: int = Focus.NOTCHES[run.level - 1]
	var left: float = MiniView.at(o, 0.5, 5.4).x
	var right: float = MiniView.at(o, 5.5, 5.4).x
	var y: float = MiniView.at(o, 0, 5.4).y
	o.draw_line(Vector2(left, y), Vector2(right, y), Palette.DIM, 2.0)
	for i in n:
		var x: float = lerpf(left, right, float(i) / (n - 1))
		o.draw_line(Vector2(x, y - 3.0), Vector2(x, y + 3.0), Palette.DIM, 1.0)
	var lens_x: float = lerpf(left, right, float(mem.p) / (n - 1))
	o.draw_circle(Vector2(lens_x, y), cell * 0.28, Color(Palette.YOU, 0.25))
	o.draw_arc(Vector2(lens_x, y), cell * 0.28, 0.0, TAU, 20, Palette.YOU, 2.0)
	var held: float = clampf(float(mem.held) / Focus.HOLD_MS, 0.0, 1.0)
	if held > 0.0:
		o.draw_arc(Vector2(lens_x, y), cell * 0.4, -PI / 2.0, -PI / 2.0 + TAU * held, 20, Palette.MERCY, 2.5)
	if mem.phase == "play":
		var rest: float = clampf(1.0 - (now - float(mem.from)) / Focus.time_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * rest, 3.0), Color(Palette.WARN, 0.8))
	else:
		var x: float = MiniView.since(o, mem.ended_at, 450.0)
		if x < 1.0:
			o.draw_rect(b, Color(Palette.MERCY if mem.result == "sharp" else Palette.WARN, 0.16 * (1.0 - x)))


static func _eye(o, at: Vector2, cell: float, accent: Color, crisp: bool, alpha: float) -> void:
	var w: float = cell * 1.5
	var h: float = cell * 0.85
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = TAU * i / 20.0
		pts.append(at + Vector2(cos(a) * w, sin(a) * h * (0.6 + 0.4 * absf(cos(a * 0.5 + PI / 2.0)))) * 1.0)
	o.draw_colored_polygon(pts, Color(0.05, 0.05, 0.08, alpha))
	if crisp:
		o.draw_polyline(PackedVector2Array(Array(pts) + [pts[0]]), accent, 2.5)
	else:
		o.draw_polyline(PackedVector2Array(Array(pts) + [pts[0]]), Color(accent, alpha), 3.0)
	o.draw_circle(at, h * 0.55, Color(accent, alpha))
	o.draw_circle(at, h * 0.26, Color(0, 0, 0, alpha))
	if crisp:
		o.draw_circle(at + Vector2(-h * 0.14, -h * 0.14), h * 0.1, Color.WHITE)
