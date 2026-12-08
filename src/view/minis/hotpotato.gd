## Hot potato's picture (rules/minigames/hotpotato.gd): you in the middle with a bomb in your hands, its fuse a ring that burns down
## in the monster's colour; a pad at the end of each arm, and a little figure on the pads where someone stands (they walk in and out
## over a moment). A throw arcs to its pad; it goes off in a burst there (harmless) or on the figure (a flash of the box).
extends RefCounted

const HotPotato = preload("res://src/rules/minigames/hotpotato.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func _spot(o, side: int, far := 1.0) -> Vector2:
	var c: Vector2 = MiniView.at(o, 3, 3)
	return c + Vector2(HotPotato.DIRS[side]) * MiniView.cell_size(o) * float(HotPotato.REACH) * far


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("people"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var centre: Vector2 = MiniView.at(o, 3, 3)
	for side in 4:
		var spot := _spot(o, side)
		o.draw_line(centre, spot, Color(Palette.DIM, 0.3), 1.0)
		o.draw_arc(spot, cell * 0.38, 0.0, TAU, 20, Palette.DIM, 1.5)
		var here := 0.0
		if mem.phase != "rest":
			here = 1.0 if HotPotato.there(run, side, now) else 0.0
			for w in mem.walks:
				if int(w.side) == side and now >= float(w.at) - HotPotato.WALK_MS and now < float(w.at):
					var p: float = (now - (float(w.at) - HotPotato.WALK_MS)) / HotPotato.WALK_MS
					here = p if w.to else 1.0 - p
		if here > 0.02:
			var base := _spot(o, side).lerp(_spot(o, side, 1.6), 1.0 - here)
			_figure(o, base, cell)
	if mem.phase == "fuse":
		var left: float = clampf((float(mem.fuse_by) - now) / maxf(1.0, HotPotato.fuse_ms(run)), 0.0, 1.0)
		_bomb(o, centre + Vector2(0, -cell * 0.62), cell, accent, left)
	elif mem.phase == "after" and int(mem.thrown) >= 0:
		var p: float = clampf((now - float(mem.thrown_at)) / HotPotato.FLY_MS, 0.0, 1.0)
		var to := _spot(o, int(mem.thrown))
		var at: Vector2 = centre.lerp(to, p) + Vector2(0, -sin(p * PI) * cell * 0.8 - cell * 0.3)
		if p < 1.0:
			_bomb(o, at, cell, accent, 0.4)
		else:
			var k: float = MiniView.since(o, float(mem.thrown_at) + HotPotato.FLY_MS, 400.0)
			if k < 1.0:
				var col: Color = Color(Palette.MERCY, 1.0 - k) if mem.good else Color(Palette.WARN, 1.0 - k)
				o.draw_arc(to, cell * (0.3 + 0.7 * k), 0.0, TAU, 24, col, 3.0)
	elif mem.phase == "after":
		var k: float = MiniView.since(o, mem.boom_at, 450.0)
		if k < 1.0:
			o.draw_circle(centre, cell * (0.3 + 1.2 * k), Color(Palette.WARN, 0.5 * (1.0 - k)))
	if mem.phase == "after" and not mem.good:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.12 * (1.0 - MiniView.since(o, mem.boom_at, 450.0))))
	MiniView.soul(o, run, centre + Vector2(0, cell * 0.12), 8.0)


static func _bomb(o, at: Vector2, cell: float, accent: Color, left: float) -> void:
	o.draw_circle(at, cell * 0.28, Color(0.08, 0.08, 0.1))
	o.draw_arc(at, cell * 0.28, 0.0, TAU, 20, Palette.DIM, 1.5)
	o.draw_arc(at, cell * 0.4, -PI / 2.0, -PI / 2.0 + TAU * left, 24, accent, 3.0)
	o.draw_circle(at + Vector2(cell * 0.12, -cell * 0.32), 2.5 + 1.5 * (0.5 + 0.5 * sin(o.clock_ms / 50.0)), accent)


static func _figure(o, at: Vector2, cell: float) -> void:
	o.draw_circle(at + Vector2(0, -cell * 0.16), cell * 0.11, Palette.INK)
	o.draw_rect(Rect2(at + Vector2(-cell * 0.12, -cell * 0.04), Vector2(cell * 0.24, cell * 0.3)), Palette.INK)
