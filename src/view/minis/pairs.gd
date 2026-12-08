## Pairs' picture (rules/minigames/pairs.gd): the stolen things as tiles on the floor: face down a dark tile with the monster's
## colour on its back, face up the thing's shape, a pair that matched shining gold and shrinking away. Dots at the top are the
## mismatches left before the pickpocket snatches the lot: a snatch flashes red.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Pairs = preload("res://src/rules/minigames/pairs.gd")
const Shapes = preload("res://src/view/mini_shapes.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("tiles"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var shine: float = 1.0 - MiniView.since(o, mem.done_at, Pairs.REST_MS)
	var snatch: float = MiniView.since(o, mem.snatch_at, Pairs.REST_MS)
	for tile in mem.tiles:
		var mid: Vector2 = MiniView.at(o, tile.at.x, tile.at.y)
		var half: float = cell * 0.42
		var open: float = maxf(0.15, sin(clampf((now - float(tile.up_at)) / 160.0, 0.0, 1.0) * PI * 0.5)) if tile.state == 1 else 1.0
		var r := Rect2(mid - Vector2(half * open, half), Vector2(half * 2.0 * open, half * 2.0))
		match int(tile.state):
			0:
				MiniView.rounded(o, r, 4.0, Color(0.13, 0.12, 0.15))
				MiniView.diamond(o, mid, cell * 0.14, Color(accent, 0.7))
			1:
				MiniView.rounded(o, r, 4.0, Color(0.9, 0.9, 0.92))
				Shapes.draw(o, tile.shape, mid, cell * 0.26, Color(0.1, 0.1, 0.12))
			_:
				var gone: float = MiniView.since(o, tile.found_at, 600.0)
				MiniView.rounded(o, r.grow(-half * 0.5 * gone), 4.0, Color(Palette.MERCY, 0.35 * (1.0 - gone) + 0.08))
				Shapes.draw(o, tile.shape, mid, cell * 0.22 * (1.0 - 0.5 * gone), Color(Palette.MERCY, 0.8 - 0.5 * gone), false)
				if shine > 0.0:
					o.draw_rect(r, Color(Palette.MERCY, 0.35 * shine))
	var left: int = Pairs.allowed(run) - int(mem.misses) + 1
	var b: Rect2 = MiniView.box(o)
	for i in Pairs.allowed(run) + 1:
		var at := Vector2(b.end.x - 10.0 - i * 9.0, b.position.y + 9.0)
		if i < left:
			o.draw_circle(at, 3.0, Palette.WARN)
		else:
			o.draw_arc(at, 2.5, 0.0, TAU, 10, Palette.DIM, 1.0)
	if snatch < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.25 * (1.0 - snatch)))
