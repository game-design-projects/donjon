## Slime trail's picture (rules/minigames/trail.gd): the patch's squares, dry ones dark with a cracked line, wet ones the
## monster's colour fading as they dry, glistening where you were last. All wet, the patch shines.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Trail = preload("res://src/rules/minigames/trail.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("patch"):
		return
	var now: float = o.clock_ms
	var shine: float = 1.0 - MiniView.since(o, mem.shone_at, Trail.SHINE_MS)
	for k in mem.patch:
		var r: Rect2 = MiniView.cell(o, k).grow(-2.0)
		var w: float = Trail.wetness(run, k, now)
		o.draw_rect(r, Color(0.08, 0.07, 0.06))
		if w > 0.0:
			o.draw_rect(r, Color(accent, 0.25 + 0.6 * w))
			o.draw_circle(r.position + r.size * Vector2(0.3, 0.3), 2.0 * w + 0.5, Color(1, 1, 1, 0.5 * w))
		else:
			o.draw_line(r.position + r.size * Vector2(0.2, 0.6), r.position + r.size * Vector2(0.5, 0.45), Color(Palette.DIM, 0.5), 1.0)
			o.draw_line(r.position + r.size * Vector2(0.5, 0.45), r.position + r.size * Vector2(0.75, 0.7), Color(Palette.DIM, 0.5), 1.0)
		if shine > 0.0:
			o.draw_rect(r, Color(Palette.MERCY, 0.5 * shine))
