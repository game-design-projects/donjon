## The 4 trinkets as small shapes, for whoever draws them (the soul on fire in view/overlay.gd, the revive in view/story_cg.gd):
## the orange (round, with a leaf), the tile (a square), the dagger (a blade and its guard), the egg. `which` is the trinket's
## place in the clans' own order (rules/trinkets.gd `clans`), `k` how many times bigger than in the dodge box.
extends RefCounted

const Palette = preload("res://src/view/palette.gd")


static func draw(c: CanvasItem, which: int, at: Vector2, colour: Color, k := 1.0) -> void:
	var ink := Color(Palette.INK, colour.a)
	match which:
		0:
			c.draw_circle(at, 3.6 * k, colour)
			c.draw_line(at + Vector2(0, -3.6) * k, at + Vector2(2.0, -5.6) * k, Color("#6bd36b", colour.a), 1.5 * k)
		1:
			c.draw_rect(Rect2(at - Vector2(3.4, 3.4) * k, Vector2(6.8, 6.8) * k), colour)
			c.draw_rect(Rect2(at - Vector2(3.4, 3.4) * k, Vector2(6.8, 6.8) * k), ink, false, 1.0 * k)
		2:
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5.5) * k, at + Vector2(1.8, 1.0) * k, at + Vector2(-1.8, 1.0) * k]), colour)
			c.draw_line(at + Vector2(-3.2, 1.2) * k, at + Vector2(3.2, 1.2) * k, ink, 1.5 * k)
			c.draw_line(at + Vector2(0, 1.2) * k, at + Vector2(0, 4.6) * k, ink, 1.5 * k)
		_:
			var egg := PackedVector2Array()
			for i in 14:
				var a := TAU * i / 14.0
				egg.append(at + Vector2(cos(a) * 3.4, sin(a) * (4.6 if sin(a) < 0.0 else 3.8)) * k)
			c.draw_colored_polygon(egg, colour)
