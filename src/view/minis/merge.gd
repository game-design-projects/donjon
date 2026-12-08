## Merge's picture (rules/minigames/merge.gd): a tray four squares by four in the middle of the box, tipped a little the way it
## was last tilted, with the blobs on it, the bigger the blob the bigger its drop of slime; a stone is grey. A join swells and
## settles; a fresh drip falls in; a spill washes the tray in red.
extends RefCounted

const Merge = preload("res://src/rules/minigames/merge.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const JOIN_MS := 300.0
const DRIP_MS := 220.0


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("board"):
		return
	var b: Rect2 = MiniView.box(o)
	var now: float = o.clock_ms
	var side: float = minf(b.size.x, b.size.y) * 0.84
	var cell: float = side / Merge.N
	var tip: float = (1.0 - MiniView.since(o, mem.tilted_at, 160.0)) * 4.0
	var origin: Vector2 = b.get_center() - Vector2(side, side) / 2.0 + Vector2(mem.tilt) * tip
	o.draw_rect(Rect2(origin - Vector2(3, 3), Vector2(side + 6, side + 6)), Color(0, 0, 0, 0.6))
	o.draw_rect(Rect2(origin - Vector2(3, 3), Vector2(side + 6, side + 6)), Palette.DIM, false, 2.0)
	var drain: Dictionary = mem.drain
	var dk: int = Merge._cell(int(drain.line), 0, drain.side)
	var dc: Vector2 = origin + Vector2(dk % Merge.N + 0.5, dk / Merge.N + 0.5) * cell + Vector2(drain.side) * cell * 0.55
	o.draw_rect(Rect2(dc - Vector2(cell, cell) * 0.32, Vector2(cell, cell) * 0.64), Color.BLACK)
	o.draw_arc(dc, cell * 0.22, 0.0, TAU, 16, Color(Palette.WARN, 0.8), 1.5)
	for k in Merge.N * Merge.N:
		var at: Vector2 = origin + Vector2(k % Merge.N + 0.5, k / Merge.N + 0.5) * cell
		o.draw_rect(Rect2(at - Vector2(cell, cell) / 2.0 + Vector2(1, 1), Vector2(cell - 2, cell - 2)), Color(Palette.DIM, 0.35), false, 1.0)
		var v: int = mem.board[k]
		if v == Merge.STONE:
			o.draw_rect(Rect2(at - Vector2(cell, cell) * 0.32, Vector2(cell, cell) * 0.64), MiniView.ROCK)
			o.draw_rect(Rect2(at - Vector2(cell, cell) * 0.32, Vector2(cell, cell) * 0.64), MiniView.ROCK_LINE, false, 1.0)
		elif v > 0:
			var r: float = cell * (0.16 + 0.07 * minf(v, 5))
			var join: float = 1.0 - MiniView.since(o, mem.joined.get(k, -1e9), JOIN_MS)
			r *= 1.0 + 0.3 * join
			var fall: float = 1.0 - MiniView.since(o, float(mem.get("dripped_at", -1e9)), DRIP_MS) if k == int(mem.dripped) else 0.0
			var p: Vector2 = at + Vector2(0.0, -fall * cell * 0.6 + sin(now / 300.0 + k) * 0.8)
			o.draw_circle(p, r, accent)
			o.draw_circle(p + Vector2(-r * 0.35, -r * 0.35), r * 0.25, Color(1, 1, 1, 0.45))
			if join > 0.0:
				o.draw_arc(p, r + 4.0, 0.0, TAU, 20, Color(Palette.MERCY, join), 2.0)
	var grown: float = MiniView.since(o, mem.grown_at, 500.0)
	if grown < 1.0 and int(mem.grown) >= 0:
		var g: Vector2 = origin + Vector2(int(mem.grown) % Merge.N + 0.5, int(mem.grown) / Merge.N + 0.5) * cell
		o.draw_circle(g + Vector2(0.0, -grown * cell), cell * 0.45 * (1.0 - grown), accent)
		o.draw_arc(g, cell * (0.4 + grown * 0.5), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - grown), 2.0)
	var spill: float = MiniView.since(o, mem.spilt_at, 500.0)
	if spill < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - spill)))
