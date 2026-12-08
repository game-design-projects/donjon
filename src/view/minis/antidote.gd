## Antidote's picture (rules/minigames/antidote.gd): the recipe along the top row, each herb as its shape (the next one wanted ringed,
## the gathered ones faded), and the herbs growing about the box in the same shapes. A sting flashes the box.
extends RefCounted

const Antidote = preload("res://src/rules/minigames/antidote.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("recipe") or mem.recipe.is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	# the recipe: a shelf along the top row
	var n: int = mem.recipe.size()
	var shelf := Rect2(b.position + Vector2(2.0, 2.0), Vector2(b.size.x - 4.0, cell - 4.0))
	o.draw_rect(shelf, Color(0, 0, 0, 0.7))
	o.draw_rect(shelf, Color(Palette.DIM, 0.7), false, 1.5)
	for i in n:
		var at: Vector2 = shelf.get_center() + Vector2((i - (n - 1) / 2.0) * cell * 0.95, 0.0)
		var done: bool = i < mem.gathered
		var next: bool = i == mem.gathered and mem.phase == "play"
		if next:
			o.draw_arc(at, cell * 0.36 + 1.5 * sin(now / 150.0), 0.0, TAU, 18, Palette.YOU, 2.0)
		herb(o, at, cell * 0.7, int(mem.recipe[i]), Color(accent, 0.3) if done else accent)
	for c in mem.herbs:
		herb(o, MiniView.at(o, c.x, c.y), cell * 0.95, int(mem.herbs[c]), accent)
	var got: float = MiniView.since(o, mem.got_at, 350.0)
	if got < 1.0 and mem.got_cell.x >= 0:
		o.draw_arc(MiniView.at(o, mem.got_cell.x, mem.got_cell.y), cell * (0.3 + 0.4 * got), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - got), 2.0)
	var sting: float = MiniView.since(o, mem.stung_at, 400.0)
	if sting < 1.0 or mem.result == "late" and MiniView.since(o, mem.ended_at, 400.0) < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - (sting if sting < 1.0 else MiniView.since(o, mem.ended_at, 400.0)))))
	if mem.phase == "play":
		var left: float = clampf(1.0 - (now - float(mem.from)) / Antidote.round_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))


## A herb of shape `kind` (0 a leaf, 1 a flower, 2 a root, 3 a berry spray) in a square `size` across.
static func herb(o, at: Vector2, size: float, kind: int, col: Color) -> void:
	var r: float = size * 0.36
	match kind:
		0: # a leaf: a pointed oval with a vein
			var pts := PackedVector2Array()
			for i in 12:
				var a: float = TAU * i / 12.0
				pts.append(at + Vector2(cos(a) * r * 0.62, sin(a) * r * 1.0))
			o.draw_colored_polygon(pts, col)
			o.draw_line(at + Vector2(0, -r), at + Vector2(0, r), Color.BLACK, 1.2)
		1: # a flower: five petals round a heart
			for i in 5:
				var a: float = TAU * i / 5.0 - PI / 2.0
				o.draw_circle(at + Vector2(cos(a), sin(a)) * r * 0.62, r * 0.36, col)
			o.draw_circle(at, r * 0.28, Color.BLACK)
		2: # a root: a carrot, wide at the top
			o.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.7, -r * 0.7), at + Vector2(r * 0.7, -r * 0.7), at + Vector2(0, r)]), col)
			o.draw_line(at + Vector2(0, -r * 0.7), at + Vector2(0, -r * 1.05), col, 2.0)
		_: # berries: three on a stalk
			o.draw_circle(at + Vector2(-r * 0.5, r * 0.3), r * 0.38, col)
			o.draw_circle(at + Vector2(r * 0.5, r * 0.3), r * 0.38, col)
			o.draw_circle(at + Vector2(0, -r * 0.4), r * 0.38, col)
