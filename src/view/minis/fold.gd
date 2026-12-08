## Fold's picture (rules/minigames/fold.gd): the sheet (a pale square of five by five) with its marks (filled dots in the monster's
## colour) and holes (rings), the lines it could be folded along drawn across it (dashed), the picked one bright. The fold: the marks
## swing across the line on to their mirror squares and the press shuts; a good fold lights the holes gold, a bad one flashes the box.
extends RefCounted

const Fold = preload("res://src/rules/minigames/fold.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func _at(o, c: Vector2) -> Vector2:
	return MiniView.at(o, 3.0 + c.x, 3.0 + c.y)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("lines", []).is_empty() or int(mem.round) == 0:
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var tl: Vector2 = _at(o, Vector2(-2.5, -2.5))
	var sheet := Rect2(tl, Vector2(cell * 5.0, cell * 5.0))
	o.draw_rect(sheet, Color(0.9, 0.9, 0.85, 0.08))
	o.draw_rect(sheet, Color(Palette.INK, 0.6), false, 1.5)
	var p: float = 0.0
	if mem.phase == "fold":
		p = clampf((now - float(mem.folded_at)) / Fold.FOLD_MS, 0.0, 1.0)
		p = p * p * (3.0 - 2.0 * p)
	for l in mem.lines:
		var a: Vector2 = Vector2(-2.5, -2.5)
		var z: Vector2 = Vector2(2.5, 2.5)
		match l:
			0:
				a = Vector2(0, -2.5)
				z = Vector2(0, 2.5)
			1:
				a = Vector2(-2.5, 0)
				z = Vector2(2.5, 0)
			3:
				a = Vector2(-2.5, 2.5)
				z = Vector2(2.5, -2.5)
		var chosen: bool = mem.lines[mem.sel] == l
		var col: Color = Palette.MERCY if chosen else Color(Palette.DIM, 0.8)
		var pa: Vector2 = _at(o, a)
		var pz: Vector2 = _at(o, z)
		var n := 14
		for i in range(0, n, 2):
			o.draw_line(pa.lerp(pz, float(i) / n), pa.lerp(pz, float(i + 1) / n), col, 3.0 if chosen else 1.5)
	for h in mem.holes:
		var at: Vector2 = _at(o, Vector2(h))
		var lit: bool = mem.phase == "fold" and mem.good and p > 0.8
		o.draw_arc(at, cell * 0.27, 0.0, TAU, 20, Palette.MERCY if lit else Palette.INK, 2.0)
	for m in mem.marks:
		var from: Vector2 = _at(o, Vector2(m))
		var at: Vector2 = from
		if mem.phase == "fold":
			var to: Vector2 = _at(o, Vector2(Fold.mirror(int(mem.folded), m)))
			at = from.lerp(to, p)
			at.y -= sin(p * PI) * cell * 0.25
		o.draw_circle(at, cell * 0.2, accent)
		o.draw_circle(at + Vector2(-2, -2), 1.8, Color(1, 1, 1, 0.5))
	if mem.phase == "fold" and p >= 1.0 and not mem.good:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - clampf((now - float(mem.folded_at) - Fold.FOLD_MS) / 300.0, 0.0, 1.0))))
	if mem.phase == "pick":
		var left: float = clampf((float(mem.by) - now) / maxf(1.0, Fold.pick_ms(run)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 4.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.75))
