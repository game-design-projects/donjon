## Disguise's picture (rules/minigames/disguise.gd): a crowd of figures in a row, each in a hat of a shape (a cone, a flat cap, a
## top hat, a dome) in the monster's colour; you are the diamond among them in a hat of your own colour. A big eye at the top
## travels across with a pale band under it. Looked at: blended in, you shine gold; caught, you flash red.
extends RefCounted

const Disguise = preload("res://src/rules/minigames/disguise.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("x"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var crowd: Array = mem.crowd
	var ground: float = MiniView.at(o, 0, Disguise.ROW).y + cell * 0.5
	o.draw_line(Vector2(b.position.x + 3.0, ground), Vector2(b.end.x - 3.0, ground), Palette.DIM, 2.0)
	var result: float = MiniView.since(o, mem.result_at, 500.0)
	if not crowd.is_empty():
		for c in 7:
			if c == mem.x:
				continue
			_figure(o, MiniView.at(o, c, Disguise.ROW), cell, Color(0.45, 0.45, 0.5), accent, int(crowd[c]))
	var me: Vector2 = MiniView.at(o, mem.x, Disguise.ROW)
	_figure(o, me, cell, Color(Palette.YOU, 0.55), Palette.YOU, int(mem.hat))
	MiniView.soul(o, run, me + Vector2(0, cell * 0.12), 6.0)
	if result < 1.0:
		var col: Color = Palette.MERCY if mem.result == "blend" else Palette.WARN
		o.draw_arc(me + Vector2(0, -cell * 0.1), cell * (0.55 + 0.35 * result), 0.0, TAU, 20, Color(col, 1.0 - result), 2.5)
	var sweep: Dictionary = mem.sweep
	if not sweep.is_empty():
		var eye: float = Disguise.eye_at(sweep, now)
		var top: Vector2 = MiniView.at(o, eye, 0.3)
		var fade: float = 1.0 if not sweep.checked else 1.0 - MiniView.since(o, mem.result_at, Disguise.AFTER_MS)
		o.draw_colored_polygon(PackedVector2Array([top + Vector2(-cell * 0.15, 0), top + Vector2(cell * 0.15, 0), top + Vector2(cell * 0.55, ground - top.y), top + Vector2(-cell * 0.55, ground - top.y)]), Color(Palette.INK, 0.13 * fade))
		# the eye: an almond with a pupil
		var pts := PackedVector2Array()
		for i in 13:
			var a: float = TAU * i / 12.0
			pts.append(top + Vector2(cos(a) * cell * 0.5, sin(a) * cell * 0.26))
		o.draw_colored_polygon(pts, Color(0.95, 0.95, 0.95, fade))
		o.draw_circle(top, cell * 0.2, Color(Palette.WARN, fade))
		o.draw_circle(top, cell * 0.09, Color(0, 0, 0, fade))


## A figure standing on its row's ground, with a hat of shape `hat` on its head.
static func _figure(o, at: Vector2, cell: float, body: Color, hat_col: Color, hat: int) -> void:
	var head: Vector2 = at + Vector2(0, -cell * 0.1)
	o.draw_rect(Rect2(at + Vector2(-cell * 0.2, cell * 0.08), Vector2(cell * 0.4, cell * 0.4)), body)
	o.draw_circle(head, cell * 0.17, body.lightened(0.15))
	var base: Vector2 = head + Vector2(0, -cell * 0.14)
	match hat % 4:
		0: # a cone
			o.draw_colored_polygon(PackedVector2Array([base + Vector2(-cell * 0.2, 0), base + Vector2(cell * 0.2, 0), base + Vector2(0, -cell * 0.5)]), hat_col)
		1: # a flat cap with a brim
			o.draw_rect(Rect2(base + Vector2(-cell * 0.36, -cell * 0.08), Vector2(cell * 0.72, cell * 0.1)), hat_col)
			o.draw_rect(Rect2(base + Vector2(-cell * 0.2, -cell * 0.2), Vector2(cell * 0.4, cell * 0.14)), hat_col)
		2: # a top hat
			o.draw_rect(Rect2(base + Vector2(-cell * 0.3, -cell * 0.05), Vector2(cell * 0.6, cell * 0.07)), hat_col)
			o.draw_rect(Rect2(base + Vector2(-cell * 0.18, -cell * 0.46), Vector2(cell * 0.36, cell * 0.42)), hat_col)
		_: # a dome
			o.draw_arc(base + Vector2(0, cell * 0.03), cell * 0.24, PI, TAU, 12, hat_col, cell * 0.2)
