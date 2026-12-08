## Stuck's picture (rules/minigames/stuck.gd): a pool of goo across the bottom of the box with you sunk in it, rising as you wriggle
## (you lean the way of each wriggle); above you the drop, the monster's colour, falling from the top with its shadow growing on
## the goo. Out, you hop to the side and the drop splats on the empty goo; still in, it splats on you.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Stuck = preload("res://src/rules/minigames/stuck.gd")

const POOL_AT := 0.72 # the goo's surface, down the box
const SPLAT_MS := 420.0


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.is_empty():
		return
	var b: Rect2 = MiniView.box(o)
	var now: float = o.clock_ms
	var surface: float = b.position.y + b.size.y * POOL_AT
	var mid_x: float = b.get_center().x
	var goo := Color(accent.darkened(0.35), 0.9)
	# you: sunk, rising as you wriggle, leaning the way you last went; out, hopped to the side
	var out: float = Stuck.out(run)
	var lean: float = float(mem.get("last", 0)) * 5.0 * (1.0 - out)
	var hop: float = MiniView.since(o, mem.get("freed_at", -1e9), Stuck.HOP_MS) if mem.phase == "free" or (mem.phase == "rest" and not mem.on_you) else 0.0
	var you := Vector2(mid_x + lean + hop * 46.0, surface + 14.0 - out * 26.0 - sin(hop * PI) * 18.0)
	MiniView.soul(o, run, you, 9.0)
	# the goo, over the lower half of you, with a wobbling surface
	var pts := PackedVector2Array()
	for i in 25:
		var x: float = b.position.x + b.size.x * i / 24.0
		pts.append(Vector2(x, surface + sin(now / 260.0 + i * 0.9) * 1.6))
	pts.append(b.end)
	pts.append(Vector2(b.position.x, b.end.y))
	o.draw_colored_polygon(pts, goo)
	o.draw_polyline(pts.slice(0, 25), Color(accent, 0.9), 1.5)
	if mem.phase == "stuck":
		# the drop: falling from the top, its shadow on the goo growing as it comes
		var p: float = clampf((now - float(mem.drop_at)) / maxf(1.0, float(mem.land_at) - float(mem.drop_at)), 0.0, 1.0)
		var y: float = lerpf(b.position.y + 8.0, surface - 10.0, p * p)
		o.draw_circle(Vector2(mid_x, y), 9.0 + 3.0 * p, accent)
		o.draw_circle(Vector2(mid_x - 3.0, y - 3.0), 2.5, Color(1, 1, 1, 0.5))
		var shade: float = 8.0 + 16.0 * p
		o.draw_colored_polygon(_ellipse(Vector2(mid_x, surface + 2.0), shade, shade * 0.25), Color(0, 0, 0, 0.25 + 0.4 * p))
		# how far out you are: a ring of little marks round you, one lit for each wriggle
		var need: int = int(mem.need)
		for i in need:
			var a: float = PI + PI * (i + 0.5) / need
			var at: Vector2 = you + Vector2(cos(a), sin(a)) * 17.0
			o.draw_circle(at, 2.2, Palette.INK if i < int(mem.pulls) else Color(Palette.DIM, 0.6))
	var splat: float = MiniView.since(o, mem.get("landed_at", -1e9), SPLAT_MS)
	if splat < 1.0:
		var at := Vector2(mid_x, surface - 4.0)
		for i in 7:
			var a: float = PI + PI * i / 6.0
			o.draw_circle(at + Vector2(cos(a), sin(a)) * (8.0 + 22.0 * splat), 4.0 * (1.0 - splat) + 1.0, Color(accent, 1.0 - splat))
		if mem.on_you:
			o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - splat)))


static func _ellipse(mid: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(mid + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
