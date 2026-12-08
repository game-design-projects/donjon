## Gumballs' picture (rules/minigames/gumballs.gd): a chute down the middle of the box, gumballs in the monster's colour rolling
## down it (round or square or three-cornered), the flap at its foot tipped the way it is thrown, and the jars below, each with
## the shape it takes drawn on it. A gumball in its jar drops in; one in the wrong jar bursts.
extends RefCounted

const Gumballs = preload("res://src/rules/minigames/gumballs.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const SwapThree = preload("res://src/view/minis/swapthree.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("balls"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var top: Vector2 = MiniView.at(o, 3, 0)
	var foot: Vector2 = MiniView.at(o, 3, 4)
	o.draw_rect(Rect2(top.x - cell * 0.45, top.y - cell * 0.5, cell * 0.9, foot.y - top.y + cell * 0.5), Color(0, 0, 0, 0.6))
	o.draw_line(Vector2(top.x - cell * 0.45, top.y - cell * 0.5), Vector2(top.x - cell * 0.45, foot.y), Palette.DIM, 2.0)
	o.draw_line(Vector2(top.x + cell * 0.45, top.y - cell * 0.5), Vector2(top.x + cell * 0.45, foot.y), Palette.DIM, 2.0)
	# the flap
	var flap: Vector2 = foot + Vector2(0, cell * 0.6)
	var tip: Vector2 = flap + Vector2(float(mem.flap) * cell * 0.9, cell * 0.5 if int(mem.flap) != 0 else cell * 0.9)
	o.draw_line(flap, tip, Palette.INK, 4.0)
	o.draw_circle(flap, 3.0, Palette.INK)
	# the jars, sliding to their places when they change round
	var swap: float = MiniView.since(o, float(mem.swap_at), 600.0) if now >= float(mem.swap_at) else 0.0
	var ways := [Gumballs.LEFT, Gumballs.RIGHT, Gumballs.MIDDLE]
	var shapes: int = 3 if run.level >= Gumballs.THREE_FROM else 2
	for shape in shapes:
		var w: float = float(ways[shape])
		w = lerpf(w, -w, swap)
		var at: Vector2 = MiniView.at(o, 3.0 + w * 2.0, 6.0)
		var jar := Rect2(at - Vector2(cell * 0.6, cell * 0.45), Vector2(cell * 1.2, cell * 0.9))
		o.draw_rect(jar, Color(0, 0, 0, 0.7))
		o.draw_rect(jar, Palette.INK, false, 1.5)
		SwapThree.shape(o, shape, at, cell * 0.2, Color(Palette.INK, 0.8))
	for ball in mem.balls:
		var p: float = clampf((now - float(ball.in)) / maxf(1.0, float(ball.at) - float(ball.in)), 0.0, 1.0)
		SwapThree.shape(o, int(ball.shape), top.lerp(foot, p), cell * 0.28, accent)
	for l in mem.landed:
		var k: float = MiniView.since(o, l.t, 400.0)
		if k >= 1.0:
			continue
		var at: Vector2 = MiniView.at(o, 3.0 + float(l.way) * 2.0 * (1.0 - k * 0.0), 5.0 + k)
		if l.good:
			SwapThree.shape(o, int(l.shape), at, cell * 0.28 * (1.0 - k * 0.5), accent)
		else:
			for i in 6:
				var a: float = TAU * i / 6.0
				o.draw_circle(at + Vector2(cos(a), sin(a)) * cell * 0.6 * k, 3.0 * (1.0 - k) + 0.5, Color(Palette.WARN, 1.0 - k))
