## Spin's picture (rules/minigames/spin.gd): the holes as dark pits with a rim, the goal as a gold ring with a flag, and the
## dial in the corner rock: a ring with an arrow that points where the up key goes, swinging round a quarter at each turn, and a
## gold pip round it for each step before the next turn. A fall flashes the hole.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Spin = preload("res://src/rules/minigames/spin.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("holes", {}).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for k in mem.holes:
		var at: Vector2 = MiniView.at(o, k % 7, k / 7)
		o.draw_circle(at, cell * 0.32, Color(0, 0, 0, 0.85))
		o.draw_arc(at, cell * 0.32, 0.0, TAU, 18, Color(accent, 0.7), 1.5)
	var goal: Vector2 = MiniView.at(o, mem.goal.x, mem.goal.y)
	o.draw_arc(goal, cell * (0.34 + 0.04 * sin(now / 220.0)), 0.0, TAU, 20, Palette.MERCY, 2.5)
	o.draw_line(goal + Vector2(-cell * 0.08, cell * 0.2), goal + Vector2(-cell * 0.08, -cell * 0.22), Palette.MERCY, 2.0)
	o.draw_colored_polygon(PackedVector2Array([goal + Vector2(-cell * 0.08, -cell * 0.22), goal + Vector2(cell * 0.16, -cell * 0.14), goal + Vector2(-cell * 0.08, -cell * 0.06)]), Palette.MERCY)
	# the dial
	var mid: Vector2 = MiniView.at(o, Spin.DIAL.x, Spin.DIAL.y)
	o.draw_circle(mid, cell * 0.4, Color(0.04, 0.04, 0.06))
	o.draw_arc(mid, cell * 0.4, 0.0, TAU, 24, Palette.DIM, 1.5)
	var since: float = clampf((now - float(mem.turned_at)) / 260.0, 0.0, 1.0)
	var eased: float = since * since * (3.0 - 2.0 * since)
	var angle: float = (float(mem.rot) - 1.0 + eased) * PI * 0.5 - PI * 0.5
	var dir := Vector2(cos(angle), sin(angle))
	MiniView.arrow(o, mid + dir * cell * 0.04, dir, cell * 0.62, accent, true)
	var every: int = Spin.EVERY[run.level - 1]
	for i in every - int(mem.phase):
		var a: float = -PI * 0.5 + 0.45 * (i - (every - int(mem.phase) - 1) * 0.5)
		o.draw_circle(mid + Vector2(cos(a), sin(a)) * cell * 0.5, cell * 0.05, Palette.MERCY)
	var fell: float = MiniView.since(o, mem.fall_at, 450.0)
	if fell < 1.0:
		if mem.fell.x >= 0:
			o.draw_rect(MiniView.cell(o, Dodge.index(mem.fell.x, mem.fell.y)), Color(Palette.WARN, 0.6 * (1.0 - fell)))
		else:
			o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - fell)))
	if not mem.pending:
		var b: Rect2 = MiniView.box(o)
		var time_left: float = 1.0 - clampf((now - float(mem.from)) / Spin.round_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * time_left, 3.0), Color(Palette.WARN if time_left < 0.25 else Palette.MERCY, 0.7))
	var done: float = MiniView.since(o, mem.done_at, 400.0)
	if done < 1.0:
		o.draw_arc(goal, cell * (0.4 + 0.8 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
