## Epicenter's picture (rules/minigames/epicenter.gd): four stones about the edge of the box (the monster's colour on their runes)
## that shake and send out a little ring when the quake's ring reaches them; nothing else shows of it until the end, when the ring
## runs out over the floor from where it began, which is marked, and gold if you stood there.
extends RefCounted

const Epicenter = preload("res://src/rules/minigames/epicenter.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("stones", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for i in mem.stones.size():
		var s: Vector2i = mem.stones[i]
		var at: Vector2 = MiniView.at(o, s.x, s.y)
		var since: float = (now - float(mem.arr[i])) / Epicenter.SHAKE_MS if mem.phase != "rest" else 2.0
		var shaking: bool = since >= 0.0 and since < 1.0
		var jolt := Vector2(sin(now * 0.9 + i), cos(now * 0.7 + i)) * 2.5 * (1.0 - since) if shaking else Vector2.ZERO
		_stone(o, at + jolt, cell, accent if (since >= 0.0 and since < 6.0) else Color(accent, 0.45))
		if shaking:
			o.draw_arc(at, cell * (0.3 + 0.5 * since), 0.0, TAU, 20, Color(Palette.INK, 1.0 - since), 2.0)
	if mem.phase == "reveal":
		var k: float = MiniView.since(o, mem.result_at, Epicenter.REVEAL_MS)
		var src: Vector2 = MiniView.at(o, mem.source.x, mem.source.y)
		var col: Color = Palette.MERCY if mem.good else Palette.WARN
		o.draw_arc(src, cell * (0.3 + 3.5 * k), 0.0, TAU, 32, Color(col, 1.0 - k), 2.0)
		o.draw_line(src + Vector2(-8, -8), src + Vector2(8, 8), col, 3.0)
		o.draw_line(src + Vector2(-8, 8), src + Vector2(8, -8), col, 3.0)
		if not mem.good:
			o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.15 * (1.0 - k)))
	elif mem.phase == "quake" and now >= float(mem.arr.max()):
		var left: float = clampf((float(mem.judge_at) - now) / maxf(1.0, Epicenter.respond_ms(run)), 0.0, 1.0)
		var b: Rect2 = MiniView.box(o)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 4.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))


static func _stone(o, at: Vector2, cell: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		pts.append(at + Vector2(cos(a), sin(a)) * cell * (0.32 if i % 2 == 0 else 0.27))
	o.draw_colored_polygon(pts, MiniView.ROCK)
	pts.append(pts[0])
	o.draw_polyline(pts, MiniView.ROCK_LINE, 1.5)
	o.draw_line(at + Vector2(-cell * 0.12, 0), at + Vector2(cell * 0.12, 0), col, 2.0)
	o.draw_line(at + Vector2(0, -cell * 0.12), at + Vector2(0, cell * 0.12), col, 2.0)
