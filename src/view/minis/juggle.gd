## Juggle's picture (rules/minigames/juggle.gd): a floor along the bottom row, gumdrops (the monster's colour, a sugar sparkle)
## flying in arcs over it, and on the floor the shadow of each where it will come down, darker and wider the nearer it is. A
## bounce off your head rings; a gumdrop that hits the floor splashes.
extends RefCounted

const Juggle = preload("res://src/rules/minigames/juggle.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("drops"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var floor_y: float = MiniView.at(o, 0, Juggle.ROW).y + cell * 0.5
	var b: Rect2 = MiniView.box(o)
	o.draw_line(Vector2(b.position.x, floor_y), Vector2(b.end.x, floor_y), Palette.DIM, 2.0)
	for drop in mem.drops:
		if drop.out or now < float(drop.launch):
			continue
		var p: float = clampf((now - float(drop.launch)) / maxf(1.0, float(drop.land) - float(drop.launch)), 0.0, 1.0)
		var spot: Vector2 = MiniView.at(o, float(drop.at), Juggle.ROW)
		o.draw_colored_polygon(_ellipse(Vector2(spot.x, floor_y - 3.0), cell * (0.15 + 0.3 * p), 3.0), Color(0, 0, 0, 0.3 + 0.5 * p))
		var w: Vector2 = Juggle.where(run, drop, now)
		var at: Vector2 = MiniView.at(o, w.x, w.y)
		o.draw_circle(at, cell * 0.28, accent)
		o.draw_circle(at + Vector2(-3, -3), 2.0, Color(1, 1, 1, 0.7))
	for s in mem.bounced:
		var k: float = MiniView.since(o, s[1], 300.0)
		if k < 1.0:
			o.draw_arc(MiniView.at(o, float(s[0]), Juggle.ROW - 0.6), 6.0 + 10.0 * k, 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - k), 2.0)
	for s in mem.splash:
		var k: float = MiniView.since(o, s[1], 450.0)
		if k < 1.0:
			var at: Vector2 = MiniView.at(o, float(s[0]), Juggle.ROW)
			for i in 6:
				var a: float = PI + PI * i / 5.0
				o.draw_circle(at + Vector2(cos(a), sin(a)) * (6.0 + 16.0 * k), 3.0 * (1.0 - k) + 0.5, Color(accent, 1.0 - k))


static func _ellipse(mid: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(mid + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
