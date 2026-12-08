## Midpoint's picture (rules/minigames/midpoint.gd): two heads (the monster's colour, two eyes) roaming the box on a thin line
## between them; nothing marks the middle of it. A lantern's charge is a bar along the foot of the box; asleep, their eyes shut; a
## bite lunges at you.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Midpoint = preload("res://src/rules/minigames/midpoint.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("m"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var asleep: float = 1.0 - MiniView.since(o, mem.slept_at, Midpoint.SLEEP_MS)
	var strike: float = 1.0 - MiniView.since(o, mem.struck_at, 350.0)
	var hs: Array = Midpoint.heads(mem)
	var pa: Vector2 = MiniView.at(o, hs[0].x, hs[0].y)
	var pb: Vector2 = MiniView.at(o, hs[1].x, hs[1].y)
	var you: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	if strike > 0.0:
		pa = pa.lerp(you, strike * 0.6)
		pb = pb.lerp(you, strike * 0.6)
	o.draw_line(pa, pb, Color(accent, 0.35), 1.5)
	for p in [pa, pb]:
		o.draw_circle(p, cell * 0.3, accent)
		var eye := Color.BLACK if asleep <= 0.0 else Color(0, 0, 0, 0.3)
		o.draw_circle(p + Vector2(-cell * 0.1, -cell * 0.05), 2.2, eye)
		o.draw_circle(p + Vector2(cell * 0.1, -cell * 0.05), 2.2, eye)
		o.draw_circle(p + Vector2(0, -cell * 0.34), 2.5 + sin(now / 80.0 + p.x), Palette.MERCY)
	if asleep > 0.0:
		o.draw_arc(MiniView.at(o, mem.m.x, mem.m.y), cell * (0.3 + 0.5 * (1.0 - asleep)), 0.0, TAU, 20, Color(Palette.MERCY, asleep), 2.0)
	o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * float(mem.charm), 3.0), Palette.MERCY)
	if strike > 0.0:
		o.draw_rect(b, Color(Palette.WARN, 0.18 * strike))
