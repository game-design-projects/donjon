## Gangplank's picture (rules/minigames/gangplank.gd): the sea about a plank of seven boards across the box's middle; the crew,
## figures in tricorn hats of the monster's colour, who raise their fists as they wind up to shove and reel with rings round
## them when stunned; one shoved off falls into the sea with a splash; you are the soul on the plank.
extends RefCounted

const Gangplank = preload("res://src/rules/minigames/gangplank.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const WOOD := Color("#8a6a45")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("crew"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	for r in [0, 1, 2, 4, 5, 6]:
		var y: float = b.position.y + (r + 0.5) * cell + sin(now / 400.0 + r) * 2.0
		o.draw_line(Vector2(b.position.x + 4, y), Vector2(b.end.x - 4, y), Color(accent, 0.18), 1.5)
	for x in 7:
		var r := Rect2(MiniView.cell(o, Gangplank.ROW * 7 + x).position + Vector2(1, cell * 0.2), Vector2(cell - 2, cell * 0.6))
		o.draw_rect(r, Color(WOOD, 0.85))
		o.draw_rect(r, Color(0, 0, 0, 0.5), false, 1.0)
	for c in mem.crew:
		var at: Vector2 = MiniView.at(o, c.x, Gangplank.ROW)
		var stunned: bool = now < float(c.stun_end)
		var winding: bool = float(c.wind_end) >= 0.0
		o.draw_rect(Rect2(at + Vector2(-cell * 0.14, -cell * 0.02), Vector2(cell * 0.28, cell * 0.32)), Color(0.08, 0.08, 0.1))
		o.draw_circle(at + Vector2(0, -cell * 0.12), cell * 0.13, Color(0.08, 0.08, 0.1))
		o.draw_colored_polygon(PackedVector2Array([at + Vector2(-cell * 0.2, -cell * 0.18), at + Vector2(0, -cell * 0.38), at + Vector2(cell * 0.2, -cell * 0.18)]), accent)
		var face: float = float(-c.side)
		if winding:
			var up: float = clampf(1.0 - (float(c.wind_end) - now) / Gangplank.grab_ms(run), 0.0, 1.0)
			o.draw_line(at + Vector2(face * cell * 0.1, 0), at + Vector2(face * cell * (0.3 + 0.15 * up), -cell * 0.15 * up), Palette.WARN, 3.0)
		if stunned:
			o.draw_arc(at + Vector2(0, -cell * 0.3), cell * 0.18, now / 120.0, now / 120.0 + 4.0, 10, Palette.MERCY, 1.5)
	var fell: float = MiniView.since(o, mem.fell_at, 500.0)
	if fell < 1.0 and mem.fell.x >= 0:
		var at: Vector2 = MiniView.at(o, clampi(mem.fell.x, 0, 6), Gangplank.ROW) + Vector2(0, cell * fell)
		o.draw_arc(at, cell * (0.2 + 0.5 * fell), 0.0, TAU, 16, Color(Palette.INK, 1.0 - fell), 2.0)
	var down: float = MiniView.since(o, mem.fall_at, 500.0)
	if down < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - down)))
	var shoved: float = MiniView.since(o, mem.shoved_at, 250.0)
	if shoved < 1.0:
		var at: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
		o.draw_arc(at, cell * (0.3 + 0.4 * shoved), 0.0, TAU, 16, Color(Palette.WARN, 1.0 - shoved), 2.0)
