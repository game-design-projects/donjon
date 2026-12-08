## Safe square's picture (rules/minigames/safesquare.gd): a faint chequer, the queens as crowns in the monster's colour, and a bar
## for the time left. No lines while you decide; when the time is up they show, every square a queen reaches, and the safe ones ring.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const SafeSquare = preload("res://src/rules/minigames/safesquare.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("queens"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	for k in 49:
		if (k % 7 + k / 7) % 2 == 0:
			o.draw_rect(MiniView.cell(o, k).grow(-1.0), Color(1, 1, 1, 0.04))
	if mem.phase == "reveal":
		var fade: float = 1.0 - MiniView.since(o, mem.ended_at, SafeSquare.REVEAL_MS) * 0.4
		for c in mem.reach:
			var r: Rect2 = MiniView.cell(o, c.y * 7 + c.x).grow(-2.0)
			o.draw_rect(r, Color(accent, 0.3 * fade))
		for c in mem.safe:
			o.draw_arc(MiniView.at(o, c.x, c.y), cell * 0.3, 0.0, TAU, 16, Color(Palette.MERCY, 0.9), 2.0)
		if mem.result == "taken":
			o.draw_rect(b, Color(Palette.WARN, 0.16 * (1.0 - MiniView.since(o, mem.ended_at, 400.0))))
	for q in mem.queens:
		_crown(o, MiniView.at(o, q.x, q.y), cell, accent)
	if mem.phase == "decide":
		var left: float = clampf(1.0 - (now - float(mem.from)) / SafeSquare.decide_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
		var still: float = clampf((now - float(mem.moved_at)) / SafeSquare.SETTLE_MS, 0.0, 1.0)
		if mem.safe.has(run.soul) and still > 0.0:
			var me: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
			o.draw_arc(me, cell * 0.42, -PI / 2.0, -PI / 2.0 + TAU * still, 20, Palette.MERCY, 2.0)


static func _crown(o, at: Vector2, cell: float, col: Color) -> void:
	var w: float = cell * 0.36
	var h: float = cell * 0.32
	var pts := PackedVector2Array([at + Vector2(-w, h), at + Vector2(-w, -h * 0.4), at + Vector2(-w * 0.5, h * 0.1), at + Vector2(0, -h),
		at + Vector2(w * 0.5, h * 0.1), at + Vector2(w, -h * 0.4), at + Vector2(w, h)])
	o.draw_colored_polygon(pts, col.darkened(0.15))
	o.draw_polyline(PackedVector2Array(Array(pts) + [pts[0]]), Color(1, 1, 1, 0.7), 1.5)
