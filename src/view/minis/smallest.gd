## Smallest first's picture (rules/minigames/smallest.gd): bubbles over the box, each as big as its rank says, shining in the
## monster's colour. A pop is a ring bursting; a splash flashes the box. The time left is a bar along the bottom.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Smallest = preload("res://src/rules/minigames/smallest.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("bubbles"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var n: int = mem.order.size()
	for c in mem.bubbles:
		if mem.popped.has(c):
			continue
		var at: Vector2 = MiniView.at(o, c.x, c.y) + Vector2(0.0, sin(now / 500.0 + c.x * 1.9 + c.y) * cell * 0.04)
		var r: float = cell * Smallest.radius(int(mem.bubbles[c]), n)
		o.draw_circle(at, r, Color(accent, 0.28))
		o.draw_arc(at, r, 0.0, TAU, 24, accent, 2.0)
		o.draw_arc(at, r * 0.6, PI * 1.15, PI * 1.55, 8, Color(1, 1, 1, 0.55), 1.5)
	var pop: float = MiniView.since(o, mem.pop_at, 380.0)
	if pop < 1.0 and mem.pop_cell.x >= 0:
		var col: Color = Palette.WARN if mem.splashed and now - float(mem.splash_at) < 380.0 else Palette.MERCY
		o.draw_arc(MiniView.at(o, mem.pop_cell.x, mem.pop_cell.y), cell * (0.25 + 0.5 * pop), 0.0, TAU, 20, Color(col, 1.0 - pop), 2.0)
	var splash: float = MiniView.since(o, mem.splash_at, 400.0)
	if splash < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - splash)))
	if mem.phase == "play":
		var left: float = clampf(1.0 - (now - float(mem.round_from)) / float(mem.round_ms), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
