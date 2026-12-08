## Bridge's picture (rules/minigames/bridge.gd): the band of floor across the box with its cracks (jagged dark lines), the planks
## you have laid over them (brown boards), and your planks in hand as a stack of boards at the foot of the left bank. A bar runs
## down for the time; when it ends the cracks that are left gape open. A fall flashes the crack you stepped in.
extends RefCounted

const Bridge = preload("res://src/rules/minigames/bridge.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if int(mem.get("layout", 0)) == 0:
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var band_a: Vector2 = MiniView.at(o, Bridge.BAND_X0, 0) - Vector2(cell, cell) * 0.5
	o.draw_rect(Rect2(band_a, Vector2(cell * 3.0, cell * 7.0)), Color(0.12, 0.1, 0.08, 0.7))
	for k in mem.cracks:
		var at: Vector2 = MiniView.at(o, int(k) % 7, int(k) / 7)
		if mem.laid.has(k):
			o.draw_rect(Rect2(at - Vector2(cell * 0.46, cell * 0.2), Vector2(cell * 0.92, cell * 0.4)), Color("#9a7a4a"))
			o.draw_line(at + Vector2(-cell * 0.46, 0), at + Vector2(cell * 0.46, 0), Color("#6a5232"), 1.0)
		elif mem.opened:
			o.draw_rect(Rect2(at - Vector2(cell, cell) * 0.46, Vector2(cell, cell) * 0.92), Color.BLACK)
		else:
			var pts := PackedVector2Array([at + Vector2(-cell * 0.4, -cell * 0.3), at + Vector2(-cell * 0.1, -cell * 0.05), at + Vector2(-cell * 0.2, cell * 0.12), at + Vector2(cell * 0.12, cell * 0.2), at + Vector2(cell * 0.4, cell * 0.38)])
			o.draw_polyline(pts, accent, 2.5)
	for i in int(mem.planks):
		var at: Vector2 = MiniView.at(o, 0, 6.35) + Vector2(cell * 0.3 * (i % 5) - cell * 0.15, -cell * 0.14 * (i / 5))
		o.draw_rect(Rect2(at, Vector2(cell * 0.24, cell * 0.1)), Color("#9a7a4a"))
	var fell: float = MiniView.since(o, mem.fall_at, Bridge.FALL_MS)
	if fell < 1.0:
		if mem.fall.x >= 0:
			o.draw_rect(MiniView.cell(o, Dodge.index(mem.fall.x, mem.fall.y)), Color(Palette.WARN, 0.7 * (1.0 - fell)))
		o.draw_rect(b, Color(Palette.WARN, 0.15 * (1.0 - fell)))
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		o.draw_rect(Rect2(b.position.x + b.size.x * 5.0 / 7.0, b.position.y, b.size.x * 2.0 / 7.0, b.size.y), Color(Palette.MERCY, 0.2 * (1.0 - done)))
	if mem.phase == "cross":
		var left: float = clampf((float(mem.ends) - now) / maxf(1.0, Bridge.open_ms(run)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 4.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.75))
