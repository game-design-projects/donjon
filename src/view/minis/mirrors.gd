## Mirrors' picture (rules/minigames/mirrors.gd): the gazer's eye on the left wall, its gaze a bright line through the squares it
## crosses, mirrors as slashes, the crystal as a diamond that shines when the gaze lands on it.
extends RefCounted

const Mirrors = preload("res://src/rules/minigames/mirrors.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("mirrors", {}).is_empty() and not mem.has("crystal"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var tr: Dictionary = Mirrors.trace(mem.mirrors, mem.eye, mem.crystal)
	var eye: Vector2 = MiniView.at(o, 0, mem.eye)
	var pts := PackedVector2Array([eye])
	for c in tr.cells:
		pts.append(MiniView.at(o, c.x, c.y))
	if tr.cells.size() > 0 and not tr.lit:
		var last: Vector2i = tr.cells.back()
		var prev: Vector2 = pts[pts.size() - 2]
		var cur: Vector2 = pts[pts.size() - 1]
		pts.append(cur + (cur - prev).normalized() * cell * 0.5) # it runs out of the box
	o.draw_polyline(pts, Color(accent, 0.35), 7.0)
	o.draw_polyline(pts, accent.lightened(0.5), 2.0)
	# the eye
	o.draw_colored_polygon(PackedVector2Array([eye + Vector2(-cell * 0.4, 0), eye + Vector2(0, -cell * 0.3), eye + Vector2(cell * 0.4, 0), eye + Vector2(0, cell * 0.3)]), Color.BLACK)
	o.draw_polyline(PackedVector2Array([eye + Vector2(-cell * 0.4, 0), eye + Vector2(0, -cell * 0.3), eye + Vector2(cell * 0.4, 0), eye + Vector2(0, cell * 0.3), eye + Vector2(-cell * 0.4, 0)]), accent, 2.0)
	o.draw_circle(eye + Vector2(cell * 0.06, 0), cell * 0.12, accent)
	# the mirrors
	for c in mem.mirrors:
		var at: Vector2 = MiniView.at(o, c.x, c.y)
		var r: float = cell * 0.38
		var a: Vector2 = Vector2(-r, r) if mem.mirrors[c] else Vector2(-r, -r)
		var turn: float = MiniView.since(o, mem.turned_at, 200.0) if c == mem.turned else 1.0
		var pivot := Vector2.ZERO
		var from_a: Vector2 = Vector2(-r, -r) if mem.mirrors[c] else Vector2(-r, r) # where the bar was a moment ago
		var p0: Vector2 = from_a.lerp(a, turn)
		o.draw_line(at + p0, at - p0, Palette.INK, 4.0)
		o.draw_line(at + p0, at - p0, Color(0.75, 0.9, 1.0), 2.0)
	# the crystal
	var cr: Vector2 = MiniView.at(o, mem.crystal.x, mem.crystal.y)
	var lit: bool = tr.lit
	var r2: float = cell * (0.34 + (0.08 * sin(now / 120.0) if lit else 0.0))
	var pts2 := PackedVector2Array([cr + Vector2(0, -r2), cr + Vector2(r2 * 0.75, 0), cr + Vector2(0, r2), cr + Vector2(-r2 * 0.75, 0)])
	o.draw_colored_polygon(pts2, Color(Palette.MERCY, 0.9) if lit else Color(Palette.DIM, 0.8))
	o.draw_polyline(PackedVector2Array(Array(pts2) + [pts2[0]]), Color.WHITE if lit else Palette.INK, 1.5)
	if mem.phase == "play":
		var left: float = clampf(1.0 - (now - float(mem.from)) / Mirrors.round_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	elif mem.result == "late":
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - MiniView.since(o, mem.ended_at, 400.0))))
