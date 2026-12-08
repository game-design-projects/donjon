## Currents' picture (rules/minigames/currents.gd): the rivers as rows or columns of chevrons sliding the way they run, in the
## monster's colour (they blink before they turn round); whirlpools as dark spirals; the shore along the top, sandy, with reeds.
## A whirlpool taking you flashes it.
extends RefCounted

const Currents = preload("res://src/rules/minigames/currents.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const SAND := Color("#e8d6a0")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("flow", {}).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	o.draw_rect(Rect2(b.position, Vector2(b.size.x, cell)), Color(SAND, 0.2))
	for i in 7:
		var base: Vector2 = MiniView.at(o, i, 0) + Vector2(0, cell * 0.4)
		o.draw_line(base, base + Vector2(2, -cell * 0.3), Color(SAND, 0.7), 1.5)
		o.draw_line(base + Vector2(5, 0), base + Vector2(4, -cell * 0.22), Color(SAND, 0.7), 1.5)
	var warn: bool = Currents.flip_ms(run) > 0.0 and float(mem.flip_at) - now < Currents.FLIP_WARN_MS and int(now / 90.0) % 2 == 0
	var u: float = fmod(now / 1000.0, 1.0)
	for k in mem.flow:
		var dir: Vector2 = Vector2(mem.flow[k]) * float(mem.sign)
		var side := Vector2(-dir.y, dir.x)
		var mid: Vector2 = MiniView.at(o, k % 7, k / 7)
		for j in 2:
			var along: float = fposmod(u + 0.5 * j, 1.0) - 0.5
			var p: Vector2 = mid + dir * along * cell * 0.9
			var col := Color(accent, 0.15 if warn else 0.6 * (1.0 - absf(along) * 1.2))
			o.draw_polyline(PackedVector2Array([p - dir * cell * 0.12 + side * cell * 0.16, p + dir * cell * 0.08, p - dir * cell * 0.12 - side * cell * 0.16]), col, 2.0)
	for k in mem.whirl:
		var at: Vector2 = MiniView.at(o, k % 7, k / 7)
		o.draw_circle(at, cell * 0.34, Color(0, 0, 0, 0.55))
		for j in 3:
			o.draw_arc(at, cell * (0.1 + 0.09 * j), now / 300.0 + j * 2.0, now / 300.0 + j * 2.0 + 4.2, 12, Color(accent, 0.9), 1.5)
	var caught: float = MiniView.since(o, mem.caught_at, 450.0)
	if caught < 1.0 and mem.caught.x >= 0:
		o.draw_rect(MiniView.cell(o, Dodge.index(mem.caught.x, mem.caught.y)), Color(Palette.WARN, 0.6 * (1.0 - caught)))
	var done: float = MiniView.since(o, mem.done_at, 400.0)
	if done < 1.0:
		o.draw_rect(Rect2(b.position, Vector2(b.size.x, cell)), Color(Palette.MERCY, 0.3 * (1.0 - done)))
