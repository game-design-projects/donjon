## Chain's picture (rules/minigames/chain.gd): the track across the box as a dark trough, the boulder waiting at its left end, the stones
## standing upright along it; the spare stones you carry as a pile over you. The boulder rolls and the stones go down one after
## another, as far as the chain reaches. The fuse is the bar along the bottom.
extends RefCounted

const Chain = preload("res://src/rules/minigames/chain.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("row"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var row: int = mem.row
	var trough := Rect2(MiniView.at(o, 0, row) - Vector2(cell * 0.5, cell * 0.5), Vector2(cell * 7.0, cell))
	o.draw_rect(trough, Color(0.02, 0.02, 0.04, 0.9))
	o.draw_line(trough.position + Vector2(0, cell), trough.end, MiniView.ROCK_LINE, 2.0)
	var rolled: float = now - float(mem.rolled_at)
	var rolling: bool = mem.phase == "roll" and rolled >= 0.0
	# the stones: upright, or going over as the boulder's chain reaches them
	var xs: Array = mem.stones.keys()
	xs.sort()
	var first: int = xs[0] if not xs.is_empty() else 0
	for x in xs:
		var base: Vector2 = MiniView.at(o, x, row) + Vector2(0, cell * 0.42)
		var tilt := 0.0
		if rolling and x - first < int(mem.fell):
			var hit_at: float = float(x - first + 1) * Chain.CELL_MS
			tilt = clampf((rolled - hit_at) / 180.0, 0.0, 1.0) * (PI / 2.0)
		_stone(o, base, cell, tilt, accent)
	var setx: float = MiniView.since(o, mem.set_at, 300.0)
	if setx < 1.0 and mem.set_x >= 1:
		o.draw_arc(MiniView.at(o, mem.set_x, row), cell * (0.3 + 0.4 * setx), 0.0, TAU, 18, Color(Palette.MERCY, 1.0 - setx), 2.0)
	# the boulder
	var bx: float = 0.0
	if rolling:
		bx = minf(6.0, rolled / Chain.CELL_MS)
	var bp: Vector2 = MiniView.at(o, bx, row) + Vector2(0, cell * 0.12)
	var br: float = cell * 0.36
	o.draw_circle(bp, br, accent.darkened(0.25))
	o.draw_arc(bp, br, 0.0, TAU, 20, MiniView.ROCK_LINE, 2.0)
	var spin: float = bx * 2.2
	o.draw_line(bp, bp + Vector2(cos(spin), sin(spin)) * br * 0.8, MiniView.ROCK_LINE, 1.5)
	# the spares you carry
	for i in int(mem.hand):
		o.draw_rect(Rect2(MiniView.at(o, run.soul.x, run.soul.y) + Vector2(-cell * 0.36 + i * cell * 0.2, -cell * 0.55), Vector2(cell * 0.16, cell * 0.22)), MiniView.ROCK_LINE)
	if mem.phase == "set":
		var left: float = clampf(1.0 - (now - float(mem.from)) / Chain.fuse_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	elif mem.phase == "roll" or mem.phase == "gap":
		var x: float = MiniView.since(o, mem.rolled_at + (mem.stones.size() + 1) * Chain.CELL_MS, 400.0)
		if x < 1.0:
			o.draw_rect(b, Color(Palette.MERCY if mem.result == "all" else Palette.WARN, 0.16 * (1.0 - x)))


static func _stone(o, base: Vector2, cell: float, tilt: float, accent: Color) -> void:
	var w: float = cell * 0.2
	var h: float = cell * 0.7
	var pts := PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w, -h), Vector2(-w, -h)])
	var out := PackedVector2Array()
	for p in pts:
		out.append(base + p.rotated(tilt))
	o.draw_colored_polygon(out, MiniView.ROCK if tilt == 0.0 else accent.darkened(0.3))
	out.append(out[0])
	o.draw_polyline(out, MiniView.ROCK_LINE, 1.5)
