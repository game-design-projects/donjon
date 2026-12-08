## Sleepwalk's picture (rules/minigames/sleepwalk.gd): the holes as boarded-over dark squares, the bed as a pillowed rectangle
## in the monster's colour; the steps still to come as footprints along the way you will go, brighter the sooner they land, and
## a ghost diamond where they end. A fall flashes the hole.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Sleepwalk = preload("res://src/rules/minigames/sleepwalk.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("holes", {}).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for k in mem.holes:
		var at: Vector2 = MiniView.at(o, k % 7, k / 7)
		var r := Rect2(at - Vector2(cell * 0.36, cell * 0.36), Vector2(cell * 0.72, cell * 0.72))
		o.draw_rect(r, Color(0, 0, 0, 0.85))
		o.draw_line(r.position, r.end, Color(Palette.DIM, 0.6), 1.5)
		o.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color(Palette.DIM, 0.6), 1.5)
	var bed: Vector2 = MiniView.at(o, mem.goal.x, mem.goal.y)
	var frame := Rect2(bed - Vector2(cell * 0.38, cell * 0.28), Vector2(cell * 0.76, cell * 0.56))
	o.draw_rect(frame, Color(accent, 0.3))
	o.draw_rect(frame, accent, false, 2.0)
	o.draw_rect(Rect2(frame.position + Vector2(3, 3), Vector2(cell * 0.2, frame.size.y - 6)), Color(Palette.INK, 0.7))
	var at: Vector2i = run.soul
	var prev: Vector2 = MiniView.at(o, at.x, at.y)
	for q in mem.queue:
		var to: Vector2i = at + q.d
		if not Dodge.in_box(to.x, to.y) or run.blocked.has(Dodge.index(to.x, to.y)):
			continue
		var soon: float = clampf(1.0 - (float(q.due) - now) / Sleepwalk.delay_ms(run), 0.0, 1.0)
		var nxt: Vector2 = MiniView.at(o, to.x, to.y)
		o.draw_line(prev.lerp(nxt, 0.3), prev.lerp(nxt, 0.8), Color(Palette.MERCY, 0.25 + 0.6 * soon), 2.0)
		o.draw_circle(nxt, cell * 0.07, Color(Palette.MERCY, 0.25 + 0.6 * soon))
		at = to
		prev = nxt
	if at != run.soul:
		MiniView.diamond(o, MiniView.at(o, at.x, at.y), 7.0, Color(Palette.YOU, 0.35))
	var fell: float = MiniView.since(o, mem.fall_at, 450.0)
	if fell < 1.0 and mem.fell.x >= 0:
		o.draw_rect(MiniView.cell(o, Dodge.index(mem.fell.x, mem.fell.y)), Color(Palette.WARN, 0.6 * (1.0 - fell)))
	var done: float = MiniView.since(o, mem.done_at, 400.0)
	if done < 1.0:
		o.draw_arc(bed, cell * (0.4 + 0.8 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
