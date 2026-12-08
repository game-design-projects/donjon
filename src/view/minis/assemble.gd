## Assemble's picture (rules/minigames/assemble.gd): the golem's skeleton as faint lines joining the marks, each mark the dashed
## outline of the shape that belongs there (a circle, a triangle, a square, a bar, a cross); the parts as those shapes, filled in
## the monster's colour, lying about the box, and the one you carry hung over you. A part that fits fills its mark with a burst;
## one thrown back flashes red.
extends RefCounted

const Assemble = preload("res://src/rules/minigames/assemble.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


## One of the five shapes, `r` across, filled or only its outline.
static func shape(o, kind: String, at: Vector2, r: float, col: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	match kind:
		"circle":
			if filled:
				o.draw_circle(at, r, col)
			else:
				o.draw_arc(at, r, 0.0, TAU, 20, col, 2.0)
			return
		"tri":
			pts = PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, r * 0.8), at + Vector2(-r, r * 0.8)])
		"square":
			pts = PackedVector2Array([at + Vector2(-r, -r) * 0.85, at + Vector2(r, -r * 0.85), at + Vector2(r, r) * 0.85, at + Vector2(-r * 0.85, r * 0.85)])
		"bar":
			pts = PackedVector2Array([at + Vector2(-r * 0.4, -r), at + Vector2(r * 0.4, -r), at + Vector2(r * 0.4, r), at + Vector2(-r * 0.4, r)])
		_:
			var a: float = r * 0.38
			pts = PackedVector2Array([at + Vector2(-a, -r), at + Vector2(a, -r), at + Vector2(a, -a), at + Vector2(r, -a), at + Vector2(r, a), at + Vector2(a, a),
				at + Vector2(a, r), at + Vector2(-a, r), at + Vector2(-a, a), at + Vector2(-r, a), at + Vector2(-r, -a), at + Vector2(-a, -a)])
	if filled:
		o.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	o.draw_polyline(pts, col if not filled else Color(0, 0, 0, 0.5), 2.0 if not filled else 1.0)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("slots", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var torso: Vector2 = MiniView.at(o, Assemble.SLOTS[2].x, Assemble.SLOTS[2].y)
	for s in mem.slots:
		var at: Vector2 = MiniView.at(o, Assemble.SLOTS[s].x, Assemble.SLOTS[s].y)
		o.draw_line(torso, at, Color(accent, 0.18), 2.0)
	for i in mem.slots.size():
		var s: int = mem.slots[i]
		var at: Vector2 = MiniView.at(o, Assemble.SLOTS[s].x, Assemble.SLOTS[s].y)
		if mem.placed[i]:
			shape(o, Assemble.SHAPES[s], at, cell * 0.3, accent, true)
		else:
			shape(o, Assemble.SHAPES[s], at, cell * 0.3, Color(Palette.INK, 0.55), false)
	for i in mem.parts.size():
		if mem.placed[i] or mem.parts[i].x < 0:
			continue
		var at: Vector2 = MiniView.at(o, mem.parts[i].x, mem.parts[i].y)
		shape(o, Assemble.SHAPES[mem.slots[i]], at, cell * 0.26, accent.lightened(0.1), true)
	if mem.carry >= 0:
		var over: Vector2 = MiniView.at(o, run.soul.x, run.soul.y) + Vector2(0, -cell * 0.42 - abs(sin(now / 200.0)) * 2.0)
		shape(o, Assemble.SHAPES[mem.slots[mem.carry]], over, cell * 0.22, accent.lightened(0.1), true)
	var fit: float = MiniView.since(o, mem.placed_at, 400.0)
	if fit < 1.0 and mem.put.x >= 0:
		o.draw_arc(MiniView.at(o, mem.put.x, mem.put.y), cell * (0.3 + 0.6 * fit), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - fit), 2.0)
	var thrown: float = MiniView.since(o, mem.throw_at, 450.0)
	if thrown < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.22 * (1.0 - thrown)))
		if mem.put.x >= 0:
			o.draw_rect(MiniView.cell(o, mem.put.y * 7 + mem.put.x), Color(Palette.WARN, 0.55 * (1.0 - thrown)))
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		o.draw_arc(torso, cell * (0.6 + 2.0 * done), 0.0, TAU, 28, Color(Palette.MERCY, 1.0 - done), 2.5)
