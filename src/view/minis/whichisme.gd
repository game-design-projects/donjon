## Which is me's picture (rules/minigames/whichisme.gd): the door a gold arch; and several of you, each your own diamond, sliding
## from square to square. Nothing tells them apart but which one answers your keys. The time to reach the door is a bar along
## the foot of the box; a miss flashes it.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const WhichIsMe = preload("res://src/rules/minigames/whichisme.gd")

const SLIDE_MS := 140.0


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("figs", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var door: Vector2 = MiniView.at(o, mem.door.x, mem.door.y)
	var frame := Rect2(door - Vector2(cell * 0.3, cell * 0.42), Vector2(cell * 0.6, cell * 0.84))
	o.draw_rect(frame, Color(Palette.MERCY, 0.2))
	o.draw_arc(door + Vector2(0, -cell * 0.12), cell * 0.3, PI, TAU, 14, Palette.MERCY, 2.5)
	o.draw_line(frame.position + Vector2(0, cell * 0.3), Vector2(frame.position.x, frame.end.y), Palette.MERCY, 2.5)
	o.draw_line(Vector2(frame.end.x, frame.position.y + cell * 0.3), frame.end, Palette.MERCY, 2.5)
	for i in mem.figs.size():
		var k: float = clampf((now - float(mem.moved[i])) / SLIDE_MS, 0.0, 1.0)
		var at: Vector2 = MiniView.at(o, mem.from[i].x, mem.from[i].y).lerp(MiniView.at(o, mem.figs[i].x, mem.figs[i].y), k * k * (3.0 - 2.0 * k))
		MiniView.soul(o, run, at, 8.0)
	if not mem.pending:
		var left: float = 1.0 - clampf((now - float(mem.round_from)) / WhichIsMe.round_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN if left < 0.25 else Palette.MERCY, 0.8))
	var miss: float = MiniView.since(o, mem.miss_at, 450.0)
	if miss < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - miss)))
	var done: float = MiniView.since(o, mem.done_at, 400.0)
	if done < 1.0:
		o.draw_arc(door, cell * (0.4 + 0.8 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
