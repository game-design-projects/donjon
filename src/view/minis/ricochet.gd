## Ricochet's picture (rules/minigames/ricochet.gd): the purse hanging up in the box, the crates as grey boxes, and the knife
## flying its slant from where you threw it, glinting off the sides. A hit bursts the purse into coins; a miss clatters.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("purse"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for c in mem.crates:
		var r := Rect2(MiniView.at(o, c.x, c.y) - Vector2(cell, cell) * 0.38, Vector2(cell, cell) * 0.76)
		o.draw_rect(r, MiniView.ROCK)
		o.draw_rect(r, MiniView.ROCK_LINE, false, 1.0)
		o.draw_line(r.position, r.end, MiniView.ROCK_LINE, 1.0)
	var purse: Vector2 = MiniView.at(o, mem.purse.x, mem.purse.y)
	o.draw_line(purse + Vector2(0, -cell * 0.5), purse + Vector2(0, -cell * 0.2), Palette.DIM, 1.0)
	o.draw_circle(purse + Vector2(0, 2), cell * 0.26, accent)
	o.draw_rect(Rect2(purse + Vector2(-cell * 0.12, -cell * 0.24), Vector2(cell * 0.24, cell * 0.1)), accent.darkened(0.3))
	if mem.lands < INF:
		var flown: int = int((now - float(mem.thrown_at)) / float(mem.step))
		var pts := [run.soul]
		for i in mini(flown + 1, mem.knife.size()):
			pts.append(mem.knife[i])
		if pts.size() >= 2:
			var a: Vector2 = MiniView.at(o, pts[-2].x, pts[-2].y)
			var b2: Vector2 = MiniView.at(o, pts[-1].x, pts[-1].y)
			var k: float = fposmod((now - float(mem.thrown_at)) / float(mem.step), 1.0)
			var at: Vector2 = a.lerp(b2, k)
			var dir: Vector2 = (b2 - a).normalized()
			o.draw_line(at - dir * 8.0, at + dir * 6.0, Palette.INK, 3.0)
			o.draw_line(at - dir * 8.0, at - dir * 3.0, ROCK_HANDLE, 4.0)
	var hit: float = MiniView.since(o, mem.hit_at, 450.0)
	if hit < 1.0:
		for i in 8:
			var a2: float = TAU * i / 8.0
			o.draw_circle(purse + Vector2(cos(a2), sin(a2)) * cell * hit, 2.5, Color(Palette.MERCY, 1.0 - hit))


const ROCK_HANDLE := Color("#7a4a2a")
