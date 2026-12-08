## Shell game's picture (rules/minigames/shellgame.gd): the cups (upturned, the monster's colour) on a table across the box. The
## one over the coin lifts at the start to show it gold, then the cups slide round each other in arcs, two at a time. Then a hand
## over the cup you point at; the cup you lift rises, gold under it or nothing.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const ShellGame = preload("res://src/rules/minigames/shellgame.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("slots", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var places: Array = ShellGame.places(mem.slots.size())
	var table_y: float = MiniView.at(o, 0, ShellGame.ROW).y + cell * 0.45
	var b: Rect2 = MiniView.box(o)
	o.draw_rect(Rect2(b.position.x + 4.0, table_y, b.size.x - 8.0, 4.0), Palette.DIM)
	var moving := {}
	if mem.phase == "shuffle" and not mem.swaps.is_empty() and now >= float(mem.swaps[0].from):
		var s: Dictionary = mem.swaps[0]
		var p: float = clampf((now - float(s.from)) / maxf(1.0, float(s.to) - float(s.from)), 0.0, 1.0)
		moving[s.a] = [mem.slots.find(s.a), mem.slots.find(s.b), p, -1.0]
		moving[s.b] = [mem.slots.find(s.b), mem.slots.find(s.a), p, 1.0]
	for cup in mem.slots.size():
		var place: int = mem.slots.find(cup)
		var x: float = float(places[place])
		var lift := 0.0
		var dy := 0.0
		if moving.has(cup):
			var m: Array = moving[cup]
			x = lerpf(float(places[m[0]]), float(places[m[1]]), m[2])
			dy = sin(m[2] * PI) * cell * 0.5 * m[3]
		if mem.phase == "shuffle" and now < float(mem.shown) + ShellGame.SHOW_MS and cup == mem.coin:
			lift = sin(clampf((now - float(mem.shown)) / ShellGame.SHOW_MS, 0.0, 1.0) * PI) * cell * 0.7
		if mem.phase == "reveal" and place == int(mem.chosen):
			lift = MiniView.since(o, mem.chosen_at, 200.0) * cell * 0.7
		var at := Vector2(MiniView.at(o, x, ShellGame.ROW).x, table_y + dy)
		if lift > 2.0 and cup == mem.coin:
			o.draw_circle(at + Vector2(0, -cell * 0.14), cell * 0.16, Palette.MERCY)
		_cup(o, at + Vector2(0, -lift), cell, accent)
	if mem.phase == "choose":
		var at := Vector2(MiniView.at(o, float(places[int(mem.point)]), ShellGame.ROW).x, table_y - cell * 1.35)
		MiniView.arrow(o, at, Vector2(0, 1), cell * 0.5, Palette.YOU, true)
		var left: float = clampf((float(mem.choose_by) - now) / maxf(1.0, float(mem.choose_by) - float(mem.choose_from)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	if mem.phase == "reveal" and not mem.good:
		o.draw_rect(b, Color(Palette.WARN, 0.15 * (1.0 - MiniView.since(o, mem.chosen_at, ShellGame.REVEAL_MS))))


static func _cup(o, base: Vector2, cell: float, col: Color) -> void:
	var w: float = cell * 0.42
	var h: float = cell * 0.62
	o.draw_colored_polygon(PackedVector2Array([base + Vector2(-w, 0), base + Vector2(w, 0), base + Vector2(w * 0.65, -h), base + Vector2(-w * 0.65, -h)]), col)
	o.draw_rect(Rect2(base + Vector2(-w * 0.65, -h - 3.0), Vector2(w * 1.3, 3.0)), col.darkened(0.3))
