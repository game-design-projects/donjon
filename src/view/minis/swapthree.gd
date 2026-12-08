## Swap three's picture (rules/minigames/swapthree.gd): the tray of sweets, each a shape in the monster's colour (round, square,
## three-cornered, a diamond), the one under you lifted with a ring. Popped sweets burst into sugar.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const SwapThree = preload("res://src/rules/minigames/swapthree.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("tray"):
		return
	var n: int = SwapThree.N
	var cell: float = MiniView.cell_size(o)
	var lo: Vector2 = MiniView.at(o, SwapThree.LO, SwapThree.LO) - Vector2(cell, cell) / 2.0
	o.draw_rect(Rect2(lo - Vector2(3, 3), Vector2(cell * n + 6, cell * n + 6)), Color(0, 0, 0, 0.7))
	for k in n * n:
		var at: Vector2 = MiniView.at(o, SwapThree.LO + k % n, SwapThree.LO + k / n)
		var mine: bool = run.soul == Vector2i(SwapThree.LO + k % n, SwapThree.LO + k / n)
		shape(o, int(mem.tray[k]), at + (Vector2(0, -2) if mine else Vector2.ZERO), cell * 0.3, accent)
		if mine:
			o.draw_arc(at, cell * 0.46, 0.0, TAU, 24, Palette.YOU, 1.5)
	var pop: float = MiniView.since(o, mem.popped_at, SwapThree.POP_MS)
	if pop < 1.0:
		for k in mem.popped:
			var at: Vector2 = MiniView.at(o, SwapThree.LO + k % n, SwapThree.LO + k / n)
			for i in 6:
				var a: float = TAU * i / 6.0
				o.draw_circle(at + Vector2(cos(a), sin(a)) * cell * 0.45 * pop, 2.0 * (1.0 - pop) + 0.5, Color(Palette.MERCY, 1.0 - pop))


## A sweet's shape: 0 round, 1 square, 2 three-cornered, 3 a diamond.
static func shape(o, v: int, at: Vector2, r: float, col: Color) -> void:
	match v:
		0:
			o.draw_circle(at, r, col)
		1:
			o.draw_rect(Rect2(at - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), col)
		2:
			o.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, r * 0.8), at + Vector2(-r, r * 0.8)]), col)
		3:
			o.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r * 1.1), at + Vector2(r, 0), at + Vector2(0, r * 1.1), at + Vector2(-r, 0)]), col)
	o.draw_circle(at + Vector2(-r * 0.35, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.5))
