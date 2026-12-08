## Squeeze's picture (rules/minigames/squeeze.gd): you, a soft block in the middle of the box whose width and height change with
## your shape; walls coming out of the distance, each a slab that grows as it nears with a window cut in it (tall, wide, or between).
## A wall that you fit passes round you in a ring of gold; one you don't squashes you and flashes the box.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Squeeze = preload("res://src/rules/minigames/squeeze.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("walls"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var mid: Vector2 = MiniView.at(o, 3, 3)
	var b: Rect2 = MiniView.box(o)
	var k: int = mem.passed
	var drawn := 0
	for i in range(mem.walls.size() - 1, k - 1, -1): # farthest first
		var w: Dictionary = mem.walls[i]
		if now < float(w.launch):
			continue
		var p: float = clampf((now - float(w.launch)) / maxf(1.0, float(w.arrive) - float(w.launch)), 0.0, 1.0)
		var scale: float = 0.12 + 0.88 * p * p
		var slab := Rect2(mid - b.size * 0.5 * scale, b.size * scale)
		o.draw_rect(slab, Color(MiniView.ROCK, 0.55 + 0.4 * p))
		o.draw_rect(slab, MiniView.ROCK_LINE, false, 2.0)
		var size: Vector2 = Squeeze.size_of(int(w.shape)) * cell * scale
		var hole := Rect2(mid - size * 0.5, size)
		o.draw_rect(hole, Color.BLACK)
		o.draw_rect(hole, Color(accent, 0.4 + 0.6 * p), false, 2.0)
		drawn += 1
	var sz: Vector2 = Squeeze.size_of(int(mem.shape)) * cell
	var me := Rect2(mid - sz * 0.5, sz)
	o.draw_rect(me, Color(Palette.YOU, 0.9))
	o.draw_rect(me, Color(1, 1, 1, 0.5), false, 1.0)
	var since: float = MiniView.since(o, mem.result_at, Squeeze.PASS_MS)
	if since < 1.0 and mem.result != "":
		if mem.result == "through":
			o.draw_rect(Rect2(mid - sz * 0.5 - Vector2(4, 4) * since, sz + Vector2(8, 8) * since), Color(Palette.MERCY, 1.0 - since), false, 3.0)
		else:
			o.draw_rect(b, Color(Palette.WARN, 0.28 * (1.0 - since)))
