## Odd one's picture (rules/minigames/oddone.gd): the shapes in the monster's colour, all alike but the odd one (smaller, turned,
## or with a notch bitten out). Found, the odd one shines; a wrong one bursts and the box flashes. The time left is a bar under the box.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const OddOne = preload("res://src/rules/minigames/oddone.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("shapes"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var look: Dictionary = mem.look
	var won: float = MiniView.since(o, mem.won_at, OddOne.WON_MS)
	for k in mem.shapes:
		var centre: Vector2 = MiniView.at(o, k % 7, k / 7)
		var odd: bool = k == mem.odd
		var r: float = cell * 0.36
		var turn := 0.0
		var bite := false
		if odd:
			match look.mode:
				"size":
					r *= float(look.size)
				"turn":
					turn = deg_to_rad(float(look.turn))
				"notch":
					bite = true
		_shape(o, centre, r, int(look.sides), turn, accent)
		if bite:
			var a: float = -PI / 2.0 + TAU * int(look.bite) / int(look.sides)
			o.draw_circle(centre + Vector2(cos(a), sin(a)) * r * 0.95, r * float(look.notch) * 1.4, Color(0.0, 0.0, 0.0))
		if odd and mem.won and won < 1.0:
			o.draw_arc(centre, cell * 0.5 + 6.0 * won, 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - won), 2.0)
	var popped: float = MiniView.since(o, mem.pop_at, 400.0)
	if popped < 1.0 and mem.pop_cell >= 0:
		var centre: Vector2 = MiniView.at(o, mem.pop_cell % 7, mem.pop_cell / 7)
		for i in 8:
			var a: float = TAU * i / 8.0
			o.draw_line(centre + Vector2(cos(a), sin(a)) * cell * (0.2 + 0.3 * popped), centre + Vector2(cos(a), sin(a)) * cell * (0.4 + 0.5 * popped), Color(accent, 1.0 - popped), 2.5)
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - popped)))
	var b: Rect2 = MiniView.box(o)
	if not mem.won:
		var left: float = clampf(1.0 - (now - float(mem.lay_at)) / maxf(1.0, OddOne.time_ms(run)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	var missed: float = MiniView.since(o, mem.missed_at, 450.0)
	if missed < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - missed)))


## A regular shape of `sides` corners, one corner up, turned by `turn` radians.
static func _shape(o, centre: Vector2, r: float, sides: int, turn: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in sides:
		var a: float = -PI / 2.0 + turn + TAU * i / sides
		pts.append(centre + Vector2(cos(a), sin(a)) * r)
	o.draw_colored_polygon(pts, col)
