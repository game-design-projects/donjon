## Lantern hunt's picture (rules/minigames/lanternhunt.gd): the box in darkness; the squares your lantern reaches lit warm round
## you, the squares it has passed over faintly marked, and an egg (white, speckled) only where the light falls on it. An egg
## taken lifts and fades.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const LanternHunt = preload("res://src/rules/minigames/lanternhunt.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const WARM := Color("#ffd98a")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("eggs"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	o.draw_rect(MiniView.box(o), Color(0, 0, 0, 0.92))
	var oil: float = 1.0 - clampf((now - float(mem.oil_from)) / LanternHunt.oil_ms(run), 0.0, 1.0)
	var b: Rect2 = MiniView.box(o)
	o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * oil, 3.0), Color(WARM, 0.8))
	var out: float = MiniView.since(o, mem.out_at, 400.0)
	if out < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - out)))
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		var r: Rect2 = MiniView.cell(o, k).grow(-1.0)
		if LanternHunt.lit(run, c, now):
			var d: float = Vector2(c - run.soul).length() / maxf(0.5, LanternHunt.light(run, now) + 0.5)
			o.draw_rect(r, Color(WARM, 0.35 * (1.0 - d) + 0.08))
		elif mem.seen.has(k):
			o.draw_rect(r, Color(Palette.DIM, 0.12))
	for e in mem.eggs:
		if LanternHunt.lit(run, e, now):
			var at: Vector2 = MiniView.at(o, e.x, e.y)
			o.draw_colored_polygon(_egg(at, cell * 0.22), Color(0.95, 0.93, 0.86))
			o.draw_circle(at + Vector2(-2, 1), 1.2, accent)
			o.draw_circle(at + Vector2(2, -2), 1.0, accent)
	for t in mem.took:
		var k: float = MiniView.since(o, t[1], 500.0)
		if k < 1.0:
			var at: Vector2 = MiniView.at(o, t[0].x, t[0].y) + Vector2(0, -cell * k)
			o.draw_colored_polygon(_egg(at, cell * 0.22), Color(0.95, 0.93, 0.86, 1.0 - k))


static func _egg(at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(at + Vector2(cos(a) * r * 0.8, sin(a) * (r * 1.1 if sin(a) < 0.0 else r * 0.9)))
	return pts
