## Ambush's picture (rules/minigames/ambush.gd): a row of long grass with you coiled in its middle, hood up, in the monster's
## colour; a mouse runs in along it from a side, plain to see on the open ground, then lost behind the grass, which only rustles
## where it was a moment ago. A strike lunges your head out to that side; a catch bursts gold, a mouse that got by leaves a red puff.
extends RefCounted

const Ambush = preload("res://src/rules/minigames/ambush.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const GRASS_COL := Color("#3d6b34")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("mice"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var ground: float = MiniView.at(o, 0, Ambush.ROW).y + cell * 0.38
	o.draw_line(Vector2(b.position.x + 3.0, ground), Vector2(b.end.x - 3.0, ground), Color(0.3, 0.26, 0.2), 2.0)
	# the mice that can be seen, and where the grass rustles
	var rustle := []
	for m in mem.mice:
		var x: float = Ambush.x_of(m, now)
		if Ambush.seen(m, now):
			_mouse(o, MiniView.at(o, x, Ambush.ROW) + Vector2(0, cell * 0.2), cell, int(m.dir))
		else:
			rustle.append(Ambush.x_of(m, now - 350.0))
	# the grass: tufts across the row's middle, the ones where a mouse was a moment ago swaying hard
	for i in 15:
		var gx: float = Ambush.MID - Ambush.GRASS - 0.3 + (Ambush.GRASS + 0.3) * 2.0 * i / 14.0
		var sway: float = sin(now / 420.0 + i) * 1.5
		for r in rustle:
			if absf(float(r) - gx) < 0.55:
				sway += sin(now / 45.0 + i) * 5.0
		var base: Vector2 = MiniView.at(o, gx, Ambush.ROW) + Vector2(0, cell * 0.38)
		for k in 3:
			o.draw_line(base + Vector2((k - 1) * 3.0, 0), base + Vector2((k - 1) * 5.0 + sway, -cell * (0.78 + 0.14 * (k % 2))), GRASS_COL, 2.0)
	# you
	var me: Vector2 = MiniView.at(o, Ambush.MID, Ambush.ROW)
	var lunge: float = 1.0 - MiniView.since(o, mem.struck_at, Ambush.LUNGE_MS * 2.0)
	var reach: float = sin(clampf(lunge, 0.0, 1.0) * PI) * cell * 1.3 * float(mem.struck)
	var winded: bool = now < float(mem.winded_until)
	o.draw_circle(me + Vector2(0, cell * 0.2), cell * 0.3, accent.darkened(0.2))
	o.draw_circle(me + Vector2(0, cell * 0.2), cell * 0.18, accent)
	var head: Vector2 = me + Vector2(reach, -cell * 0.12)
	o.draw_line(me + Vector2(0, cell * 0.1), head, accent, cell * 0.2)
	o.draw_colored_polygon(PackedVector2Array([head + Vector2(-cell * 0.2, 0), head + Vector2(0, -cell * 0.22), head + Vector2(cell * 0.2, 0), head + Vector2(0, cell * 0.14)]), accent if not winded else accent.darkened(0.3))
	o.draw_circle(head + Vector2(-cell * 0.06, -cell * 0.04), 1.8, Color.BLACK)
	o.draw_circle(head + Vector2(cell * 0.06, -cell * 0.04), 1.8, Color.BLACK)
	var caught: float = MiniView.since(o, mem.caught_at, 450.0)
	if caught < 1.0:
		var cp: Vector2 = MiniView.at(o, float(mem.caught_x), Ambush.ROW)
		o.draw_arc(cp, cell * (0.2 + 0.6 * caught), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - caught), 3.0)
	var gone: float = MiniView.since(o, mem.gone_at, 450.0)
	if gone < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.16 * (1.0 - gone)))


static func _mouse(o, at: Vector2, cell: float, dir: int) -> void:
	var col := Color(0.78, 0.74, 0.7)
	o.draw_colored_polygon(_ellipse(at, cell * 0.26, cell * 0.14), col)
	o.draw_circle(at + Vector2(dir * cell * 0.2, -cell * 0.06), cell * 0.1, col)
	o.draw_circle(at + Vector2(dir * cell * 0.14, -cell * 0.17), cell * 0.07, Color(0.95, 0.7, 0.7))
	o.draw_line(at - Vector2(dir * cell * 0.24, 0), at - Vector2(dir * cell * 0.5, -cell * 0.1), col, 1.5)
	o.draw_circle(at + Vector2(dir * cell * 0.26, -cell * 0.06), 1.2, Color.BLACK)


static func _ellipse(mid: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(mid + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
