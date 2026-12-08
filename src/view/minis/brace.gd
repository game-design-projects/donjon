## Brace's picture (rules/minigames/brace.gd): the floor line across the box, which shakes (the harder, the bigger the coming tremor),
## and you on it, standing tall or crouched flat. A small tremor skips pebbles along the floor; a big one drops a rock from the
## ceiling at your column. Right: a spark; wrong: the rock or the pebbles hit you and the box flashes.
extends RefCounted

const Brace = preload("res://src/rules/minigames/brace.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const FLOOR_ROW := 5.6


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("sizes"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var k: int = mem.landed
	var shake := 0.0
	var size := 0
	if k < mem.sizes.size() and now >= float(mem.warn_at[k]):
		size = mem.sizes[k]
		var p: float = clampf((now - float(mem.warn_at[k])) / maxf(1.0, float(mem.land_at[k]) - float(mem.warn_at[k])), 0.0, 1.0)
		shake = Brace.amp(run, size) * (0.35 + 0.65 * p)
	var jitter: float = sin(now * 0.8) * shake * cell
	var y: float = MiniView.at(o, 0, FLOOR_ROW).y
	var pts := PackedVector2Array()
	for i in 29:
		var x: float = b.position.x + b.size.x * i / 28.0
		pts.append(Vector2(x, y + sin(now * 0.05 + i * 1.7) * shake * cell * 0.6 + jitter * 0.3))
	o.draw_polyline(pts, Palette.DIM if shake < 0.2 else accent, 2.5)
	for i in 15: # the cavern's ceiling, its teeth shaking loose with the tremor
		var tx: float = b.position.x + b.size.x * (i + 0.5) / 15.0
		var tl: float = cell * (0.22 + 0.12 * float((i * 7) % 3)) * (1.0 + shake * 1.2)
		var sway: float = sin(now * 0.07 + i) * shake * cell * 0.4
		o.draw_colored_polygon(PackedVector2Array([Vector2(tx - cell * 0.2, b.position.y), Vector2(tx + cell * 0.2, b.position.y), Vector2(tx + sway, b.position.y + tl)]), MiniView.ROCK)
	var you := Vector2(MiniView.at(o, 3, 0).x, y + jitter * 0.3)
	var crouch: bool = int(mem.stance) == 1
	if crouch:
		o.draw_colored_polygon(PackedVector2Array([you + Vector2(-cell * 0.36, 0), you + Vector2(0, -cell * 0.22), you + Vector2(cell * 0.36, 0), you + Vector2(0, cell * 0.06)]), Palette.YOU)
	else:
		o.draw_colored_polygon(PackedVector2Array([you + Vector2(0, -cell * 0.85), you + Vector2(cell * 0.22, -cell * 0.4), you + Vector2(0, 0), you + Vector2(-cell * 0.22, -cell * 0.4)]), Palette.YOU)
	if run.shield:
		o.draw_arc(you + Vector2(0, -cell * 0.3), cell * 0.5, 0.0, TAU, 20, Color(Palette.MERCY, 0.9), 1.5)
	var since: float = MiniView.since(o, mem.result_at, Brace.LANDED_MS)
	if since < 1.0 and mem.result != "":
		if int(mem.result_size) == 1:
			var drop: float = since * since
			var rock := Vector2(you.x, lerpf(b.position.y + 4.0, you.y - cell * 0.5, minf(1.0, drop * 1.6)))
			o.draw_circle(rock, cell * 0.28, MiniView.ROCK)
			o.draw_arc(rock, cell * 0.28, 0.0, TAU, 12, MiniView.ROCK_LINE, 1.5)
		else:
			for i in 5:
				var px: float = b.position.x + b.size.x * (0.1 + 0.2 * i) + since * cell * 0.9
				o.draw_circle(Vector2(px, y - 3.0 - abs(sin(since * 9.0 + i)) * cell * 0.25), 3.0, MiniView.ROCK_LINE)
		if mem.result == "good":
			o.draw_arc(you + Vector2(0, -cell * 0.3), cell * (0.4 + 0.5 * since), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - since), 2.0)
		else:
			o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - since)))
