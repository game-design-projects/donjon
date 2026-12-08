## Charm's picture (rules/minigames/charm.gd): a basket at the top of the box, the snake rising from it in a swaying curve to its
## head (the monster's colour, a hood, two eyes); notes rise from your flute toward it while you are under it. The charm is a bar
## along the box's foot. Asleep, its eyes shut and it sinks; striking, it lunges down at you.
extends RefCounted

const Charm = preload("res://src/rules/minigames/charm.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("x"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var basket: Vector2 = MiniView.at(o, 3.0, 0.2)
	o.draw_rect(Rect2(basket - Vector2(cell * 0.6, 0), Vector2(cell * 1.2, cell * 0.5)), Color("#7a5a32"))
	var asleep: float = 1.0 - MiniView.since(o, mem.slept_at, Charm.SLEEP_MS)
	var strike: float = 1.0 - MiniView.since(o, mem.struck_at, 350.0)
	var head_y: float = 3.2 + asleep * 1.5 + strike * 2.0
	var head: Vector2 = MiniView.at(o, float(mem.x), head_y)
	var pts := PackedVector2Array()
	for i in 13:
		var p: float = i / 12.0
		var at: Vector2 = basket.lerp(head, p)
		at.x += sin(p * PI * 2.0 + now / 250.0) * cell * 0.25 * (1.0 - p)
		pts.append(at)
	o.draw_polyline(pts, accent, cell * 0.28)
	o.draw_colored_polygon(PackedVector2Array([head + Vector2(-cell * 0.45, 0), head + Vector2(0, -cell * 0.35), head + Vector2(cell * 0.45, 0), head + Vector2(0, cell * 0.3)]), accent)
	var eye := Color.BLACK if asleep <= 0.0 else Color(0, 0, 0, 0.3)
	o.draw_circle(head + Vector2(-cell * 0.12, -cell * 0.04), 2.0, eye)
	o.draw_circle(head + Vector2(cell * 0.12, -cell * 0.04), 2.0, eye)
	if absf(run.soul.x - float(mem.x)) <= Charm.NEAR:
		var you: Vector2 = MiniView.at(o, run.soul.x, Charm.ROW)
		for i in 3:
			var p: float = fposmod(now / 600.0 + i / 3.0, 1.0)
			o.draw_circle(you.lerp(head, p) + Vector2(sin(p * 9.0) * 4.0, 0), 2.2, Color(Palette.MERCY, 1.0 - p))
	o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * float(mem.charm), 3.0), Palette.MERCY)
