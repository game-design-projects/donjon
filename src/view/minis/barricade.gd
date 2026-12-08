## Barricade's picture (rules/minigames/barricade.gd): the crates along their row, a glob hanging over each lane that will be
## spat down (it swells over the warning, and a faint rail shows its lane), and the globs coming down: eaten by the crate it
## meets, which crumbles, or splashing on the floor in a red flash when the lane was open.
extends RefCounted

const Barricade = preload("res://src/rules/minigames/barricade.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const WOOD := Color("#9a7a4a")
const WOOD_DARK := Color("#5e4727")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("crates"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for l in mem.lanes:
		var x: float = MiniView.at(o, l.col, 0).x
		var top: float = MiniView.at(o, 0, 0).y
		var p: float = clampf((now - float(l.warn_at)) / maxf(1.0, float(l.hit_at) - float(l.warn_at)), 0.0, 1.0)
		for i in 6:
			o.draw_line(Vector2(x, top + cell * (0.7 + i)), Vector2(x, top + cell * (1.0 + i)), Color(accent, 0.18 + 0.2 * p), 2.0)
		var drop: float = cell * (0.14 + 0.2 * p) + (1.5 if int(now / 120.0) % 2 == 0 and p > 0.7 else 0.0)
		o.draw_circle(Vector2(x, top + cell * 0.32), drop, accent)
		o.draw_colored_polygon(PackedVector2Array([Vector2(x - drop * 0.7, top + cell * 0.32 - drop * 0.4), Vector2(x, top + cell * 0.02), Vector2(x + drop * 0.7, top + cell * 0.32 - drop * 0.4)]), accent)
		var fall: float = (now - (float(l.hit_at) - Barricade.FALL_MS)) / Barricade.FALL_MS
		if fall > 0.0 and fall < 1.0:
			var target: float = Barricade.ROW if mem.crates.has(l.col) else 6.3
			o.draw_circle(Vector2(x, lerpf(top + cell * 0.5, MiniView.at(o, 0, target).y - cell * 0.2, fall)), cell * 0.18, accent)
	for c in mem.crates:
		var r: Rect2 = MiniView.cell(o, Barricade.ROW * 7 + int(c)).grow(-3.0)
		o.draw_rect(r, WOOD)
		o.draw_rect(r, WOOD_DARK, false, 2.0)
		o.draw_line(r.position, r.end, WOOD_DARK, 2.0)
		o.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), WOOD_DARK, 2.0)
	for e in mem.eaten:
		var age: float = MiniView.since(o, e[1], 500.0)
		if age < 1.0:
			var mid: Vector2 = MiniView.at(o, e[0], Barricade.ROW)
			for i in 6:
				var a: float = TAU * i / 6.0 + 0.3
				o.draw_rect(Rect2(mid + Vector2(cos(a), sin(a)) * cell * (0.2 + 0.7 * age) - Vector2(3, 3), Vector2(6, 6)), Color(WOOD, 1.0 - age))
			o.draw_circle(mid, cell * (0.3 + 0.4 * age), Color(accent, 0.6 * (1.0 - age)))
	for s in mem.splat:
		var age2: float = MiniView.since(o, s[1], 600.0)
		if age2 < 1.0:
			var at: Vector2 = MiniView.at(o, s[0], 6)
			o.draw_circle(at, cell * (0.3 + 0.5 * age2), Color(accent, 1.0 - age2))
			o.draw_rect(Rect2(MiniView.at(o, s[0], 0).x - cell * 0.5, MiniView.box(o).position.y, cell, MiniView.box(o).size.y), Color(Palette.WARN, 0.18 * (1.0 - age2)))
