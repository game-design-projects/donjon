## Sponge's picture (rules/minigames/sponge.gd): puddles as ripples in the monster's colour, the drain as a grate, and the sponge
## round your soul, swelling with what it holds. A row of drops along the bottom shows how near the flood is.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Sponge = preload("res://src/rules/minigames/sponge.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("puddles"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	# the drain: a grate
	var dc: Vector2 = MiniView.at(o, mem.drain.x, mem.drain.y)
	var grate := Rect2(dc - Vector2(cell * 0.36, cell * 0.36), Vector2(cell * 0.72, cell * 0.72))
	o.draw_rect(grate, Color.BLACK)
	o.draw_rect(grate, Palette.DIM, false, 2.0)
	for i in 3:
		var y: float = grate.position.y + grate.size.y * (i + 1) / 4.0
		o.draw_line(Vector2(grate.position.x + 3.0, y), Vector2(grate.end.x - 3.0, y), Palette.DIM, 1.5)
	for p in mem.puddles:
		var at: Vector2 = MiniView.at(o, p.x, p.y)
		var ph: float = now / 420.0 + p.x * 1.3 + p.y * 0.7
		o.draw_colored_polygon(_blob(at, cell * 0.34, cell * 0.22, ph), Color(accent, 0.8))
		o.draw_arc(at, cell * (0.18 + 0.1 * fmod(ph, 1.0)), 0.0, TAU, 14, Color(1, 1, 1, 0.3), 1.0)
	# the sponge round you
	var me: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	var load: int = mem.load
	var r: float = cell * (0.28 + 0.1 * load)
	var wrung: float = MiniView.since(o, mem.wrung_at, 350.0)
	MiniView.rounded(o, Rect2(me - Vector2(r, r), Vector2(r, r) * 2.0), cell * 0.16, Color(accent.lerp(Color.BLACK, 0.45), 0.9))
	for k in 3:
		var a: float = k * 2.1 + 0.4
		o.draw_circle(me + Vector2(cos(a), sin(a)) * r * 0.5, 1.6, Color.BLACK)
	if wrung < 1.0:
		for k in 5:
			var a: float = -PI * (0.1 + 0.2 * k)
			o.draw_circle(me + Vector2(cos(a), sin(a)) * cell * (0.4 + 0.5 * wrung), 2.0, Color(accent, 1.0 - wrung))
	# how near the flood is: a drop for each puddle, the last ones in the warning colour
	var most: int = Sponge.FLOOD[run.level - 1]
	for i in most:
		var x: float = b.position.x + 10.0 + i * 11.0
		var lit: bool = i < mem.puddles.size()
		var col: Color = (Palette.WARN if i >= most - 2 else accent) if lit else Color(Palette.DIM, 0.5)
		o.draw_circle(Vector2(x, b.end.y - 8.0), 3.2, col)
	var flood: float = MiniView.since(o, mem.flood_at, 450.0)
	if flood < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - flood)))


static func _blob(at: Vector2, rx: float, ry: float, ph: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 12:
		var a: float = TAU * i / 12.0
		var k: float = 1.0 + 0.1 * sin(a * 3.0 + ph)
		pts.append(at + Vector2(cos(a) * rx * k, sin(a) * ry * k))
	return pts
