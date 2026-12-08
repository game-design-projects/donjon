## Mosaic's picture (rules/minigames/mosaic.gd): the pattern as a grid of tiles with a pebble of a shape on each (in the monster's
## colour), the empty places dark sockets, the one to fill ringed in gold and pulsing; under it the tray of the shapes, each on
## its stand, where you walk below. A shape sent up flies to the socket; a wrong one is knocked back out in red. Done: the grid
## shines; out of time: it greys and crumbles.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Mosaic = preload("res://src/rules/minigames/mosaic.gd")
const Palette = preload("res://src/view/palette.gd")
const Shapes = preload("res://src/view/mini_shapes.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("cells", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var w: int = mem.w
	var h: int = mem.h
	var col0: float = (7.0 - w) / 2.0
	var row0: float = 0.45
	var shine: float = 1.0 - MiniView.since(o, mem.done_at, Mosaic.REST_MS)
	var crumble: float = MiniView.since(o, mem.crumbled_at, Mosaic.REST_MS)
	var bad: float = MiniView.since(o, mem.bad_at, 450.0)
	var shot: Dictionary = mem.shot
	var flying: float = MiniView.since(o, shot.at, 190.0) if not shot.is_empty() else 1.0
	for r in h:
		for c in w:
			var k: int = r * w + c
			var mid: Vector2 = MiniView.at(o, col0 + c, row0 + r)
			var rect := Rect2(mid - Vector2(cell * 0.42, cell * 0.42), Vector2(cell * 0.84, cell * 0.84))
			var hole_i: int = mem.holes.find(k)
			var filled: bool = hole_i < 0 or hole_i < int(mem.cur)
			if mem.phase == "rest" and mem.crumbled_at > 0.0 and crumble < 1.0 and float(mem.done_at) < float(mem.crumbled_at):
				mid += Vector2(0, crumble * cell * 0.5 * (0.5 + (k % 3) * 0.25))
				rect.position.y += crumble * cell * 0.5 * (0.5 + (k % 3) * 0.25)
			MiniView.rounded(o, rect, 4.0, Color(0.13, 0.12, 0.11))
			if filled:
				Shapes.draw(o, mem.shapes[int(mem.cells[k])], mid, cell * 0.27, Color(accent, 1.0 - 0.7 * (crumble if float(mem.crumbled_at) > float(mem.done_at) else 0.0)))
			else:
				MiniView.rounded(o, rect.grow(-5.0), 3.0, Color(0.03, 0.03, 0.03))
				if hole_i == int(mem.cur) and mem.phase == "play":
					var pulse: float = 0.6 + 0.4 * sin(now / 140.0)
					o.draw_rect(rect.grow(1.0), Color(Palette.MERCY, pulse), false, 2.5)
			if shine > 0.0 and mem.phase == "rest":
				o.draw_rect(rect, Color(Palette.MERCY, 0.3 * shine))
			if bad < 1.0 and hole_i == int(mem.cur) and mem.phase == "play":
				o.draw_rect(rect, Color(Palette.WARN, 0.6 * (1.0 - bad)))
	# the tray
	for i in int(mem.k):
		var tx: float = float(Mosaic.tray_col(i, mem.k))
		var at: Vector2 = MiniView.at(o, tx, Mosaic.TRAY_ROW)
		o.draw_line(at + Vector2(-cell * 0.4, cell * 0.38), at + Vector2(cell * 0.4, cell * 0.38), Palette.DIM, 3.0)
		Shapes.draw(o, mem.shapes[i], at, cell * 0.27, Color(accent, 0.9))
	if not shot.is_empty() and flying < 1.0:
		var from: Vector2 = MiniView.at(o, float(Mosaic.tray_col(int(shot.type), mem.k)), Mosaic.TRAY_ROW)
		var hole: int = shot.hole
		var to: Vector2 = MiniView.at(o, col0 + hole % w, row0 + hole / w)
		var p: Vector2 = from.lerp(to, flying if shot.good else sin(flying * PI) * 0.8)
		Shapes.draw(o, mem.shapes[int(shot.type)], p, cell * 0.27, accent)
	if mem.phase == "play":
		var left: float = clampf((float(mem.by) - now) / maxf(1.0, float(mem.by) - float(mem.from)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN, 0.8))
