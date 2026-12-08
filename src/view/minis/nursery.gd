## Nursery's picture (rules/minigames/nursery.gd): the beds, small cots in a row; the babies, round little things in the monster's
## colour that hop after you, each tied to the one in front by a thread that goes red as it nears its limit; one tucked in lies
## asleep on its bed. A baby lost flashes the box.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Nursery = preload("res://src/rules/minigames/nursery.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("cots", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for c in mem.cots:
		var at: Vector2 = MiniView.at(o, c.x, c.y)
		var r := Rect2(at - Vector2(cell * 0.42, cell * 0.3), Vector2(cell * 0.84, cell * 0.6))
		o.draw_rect(r, Color(accent, 0.22))
		o.draw_rect(r, accent, false, 1.5)
		o.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(cell * 0.22, r.size.y - 4)), Color(Palette.INK, 0.5))
	var hop: float = clampf((now - float(mem.hop_at)) / Nursery.hop_ms(run), 0.0, 1.0)
	var lift: float = sin(hop * PI) * cell * 0.22
	var prev: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	for i in mem.p.size():
		if mem.tucked[i]:
			var bed: Vector2i = mem.taken.find_key(i)
			var rest: Vector2 = MiniView.at(o, bed.x, bed.y)
			o.draw_circle(rest + Vector2(cell * 0.06, 0), cell * 0.2, accent.darkened(0.15))
			o.draw_arc(rest + Vector2(-cell * 0.02, -cell * 0.03), cell * 0.05, 0.1, PI - 0.1, 6, Color.BLACK, 1.2)
			o.draw_arc(rest + Vector2(cell * 0.14, -cell * 0.03), cell * 0.05, 0.1, PI - 0.1, 6, Color.BLACK, 1.2)
			continue
		var c: Vector2i = Nursery.cell_of(run, i)
		var at: Vector2 = MiniView.at(o, c.x, c.y) + Vector2(0, -lift)
		if mem.p[i] < 0:
			at += Vector2(float(i) * 4.0 - 6.0, 4.0) # huddled at the start
		var strain: float = clampf(float(Nursery.lag(run, i)) / float(Nursery.may(i)), 0.0, 1.0)
		o.draw_line(prev, at, Color(Palette.WARN, 0.8) if strain >= 1.0 else Color(Palette.DIM, 0.35 + 0.4 * strain), 1.0 + 1.5 * strain)
		o.draw_circle(at, cell * 0.2, accent)
		o.draw_circle(at + Vector2(-cell * 0.07, -cell * 0.04), cell * 0.04, Color.BLACK)
		o.draw_circle(at + Vector2(cell * 0.07, -cell * 0.04), cell * 0.04, Color.BLACK)
		prev = at
	var lost: float = MiniView.since(o, mem.lost_at, 450.0)
	if lost < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.25 * (1.0 - lost)))
	var done: float = MiniView.since(o, mem.done_at, 500.0)
	if done < 1.0:
		for c in mem.cots:
			var at: Vector2 = MiniView.at(o, c.x, c.y)
			o.draw_arc(at, cell * (0.35 + 0.4 * done), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - done), 2.0)
