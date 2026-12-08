## Getaway's picture (rules/minigames/getaway.gd): the door on the right edge, lit; the guards, dark figures with a lantern each
## in the monster's colour and a line to the square they will step to next. Caught, the square flashes; away, the door opens.
extends RefCounted

const Getaway = preload("res://src/rules/minigames/getaway.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("guards"):
		return
	var cell: float = MiniView.cell_size(o)
	var door: Vector2 = MiniView.at(o, mem.door.x, mem.door.y)
	var away: float = MiniView.since(o, mem.away_at, Getaway.AWAY_MS)
	var r := Rect2(door - Vector2(cell * 0.3, cell * 0.45), Vector2(cell * 0.6, cell * 0.9))
	o.draw_rect(r, Color(Palette.MERCY, 0.25 + 0.5 * (1.0 - away if away < 1.0 else 0.0)))
	o.draw_rect(r, Palette.MERCY, false, 2.0)
	for g in mem.guards:
		var at: Vector2 = MiniView.at(o, g.x, g.y)
		var next: Vector2i = Getaway.chase(run, g, run.soul)
		o.draw_line(at, at.lerp(MiniView.at(o, next.x, next.y), 0.6), Color(Palette.WARN, 0.6), 2.0)
		o.draw_circle(at + Vector2(0, -cell * 0.18), cell * 0.14, Color.BLACK)
		o.draw_rect(Rect2(at + Vector2(-cell * 0.16, -cell * 0.05), Vector2(cell * 0.32, cell * 0.36)), Color.BLACK)
		o.draw_arc(at + Vector2(0, -cell * 0.18), cell * 0.14, 0.0, TAU, 12, Palette.INK, 1.0)
		o.draw_circle(at + Vector2(cell * 0.24, cell * 0.05), cell * 0.08, accent)
	var caught: float = MiniView.since(o, mem.caught_at, 400.0)
	if caught < 1.0:
		o.draw_rect(MiniView.cell(o, Dodge_index(mem.caught)), Color(Palette.WARN, 0.6 * (1.0 - caught)))


static func Dodge_index(c: Vector2i) -> int:
	return c.y * 7 + c.x
