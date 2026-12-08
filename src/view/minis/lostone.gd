## Lost one's picture (rules/minigames/lostone.gd): the maze is the box's own rock; the door at the corner, an arch in the
## monster's colour; the baby, a round little thing with its mouth open that cries in rings until found, then hops after you; the
## thread, a bar along the foot of the box that shortens as you unwind it and goes red when nearly out. A snap flashes the box.
extends RefCounted

const LostOne = preload("res://src/rules/minigames/lostone.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("dist_exit", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var door: Vector2 = MiniView.at(o, mem.start.x, mem.start.y)
	o.draw_arc(door + Vector2(0, cell * 0.12), cell * 0.36, PI, TAU, 14, accent, 2.5)
	o.draw_line(door + Vector2(-cell * 0.36, cell * 0.12), door + Vector2(-cell * 0.36, cell * 0.4), accent, 2.5)
	o.draw_line(door + Vector2(cell * 0.36, cell * 0.12), door + Vector2(cell * 0.36, cell * 0.4), accent, 2.5)
	var at: Vector2 = MiniView.at(o, LostOne.baby_at(run).x, LostOne.baby_at(run).y)
	if mem.found:
		at += Vector2(0, -abs(sin(now / 160.0)) * cell * 0.08)
	else:
		var cry: float = fmod(now / 700.0, 1.0)
		o.draw_arc(at, cell * (0.3 + 0.5 * cry), 0.0, TAU, 20, Color(Palette.MERCY, 0.7 * (1.0 - cry)), 1.5)
	o.draw_circle(at, cell * 0.22, accent)
	o.draw_circle(at + Vector2(-cell * 0.08, -cell * 0.06), cell * 0.04, Color.BLACK)
	o.draw_circle(at + Vector2(cell * 0.08, -cell * 0.06), cell * 0.04, Color.BLACK)
	o.draw_circle(at + Vector2(0, cell * 0.08), cell * 0.05 if mem.found else cell * 0.08, Color.BLACK)
	var b: Rect2 = MiniView.box(o)
	var left: float = 1.0 - clampf(float(mem.steps) / maxf(1.0, float(mem.budget)), 0.0, 1.0)
	o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN if left < 0.2 else Palette.MERCY, 0.8))
	var snap: float = MiniView.since(o, mem.snap_at, 450.0)
	if snap < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - snap)))
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		o.draw_arc(door, cell * (0.4 + 0.8 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
