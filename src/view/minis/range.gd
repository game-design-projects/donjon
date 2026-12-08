## Range's picture (rules/minigames/range.gd): the lookout's tower at the left, a figure on the ground (bigger or smaller by how far
## it is), a ruler along the foot with a marker on it and a dotted arc from the tower to where a bolt fired now would come down. A
## bolt flies the arc; it bursts on the figure, or comes down short or long and the figure runs.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const RangeRule = preload("res://src/rules/minigames/range.gd")

const GROUND_ROW := 5.2
const RULER_ROW := 6.2


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("marker"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var tower: Vector2 = MiniView.at(o, -0.1, GROUND_ROW)
	var ground_y: float = MiniView.at(o, 0, GROUND_ROW).y + cell * 0.3
	o.draw_line(Vector2(b.position.x + 2.0, ground_y), Vector2(b.end.x - 2.0, ground_y), Palette.DIM, 2.0)
	# the tower
	o.draw_colored_polygon(PackedVector2Array([Vector2(b.position.x + 2.0, ground_y), Vector2(b.position.x + cell * 0.35, ground_y - cell * 1.9), Vector2(b.position.x + cell * 0.75, ground_y - cell * 1.9), Vector2(b.position.x + cell * 0.9, ground_y)]), Color(0.22, 0.2, 0.2))
	o.draw_rect(Rect2(b.position.x + cell * 0.2, ground_y - cell * 2.15, cell * 0.7, cell * 0.28), accent)
	var muzzle := Vector2(b.position.x + cell * 0.75, ground_y - cell * 2.0)
	# the ruler
	var ry: float = MiniView.at(o, 0, RULER_ROW).y + cell * 0.1
	o.draw_line(Vector2(MiniView.at(o, 0.0, 0).x, ry), Vector2(MiniView.at(o, 6.5, 0).x, ry), Palette.INK, 2.0)
	for k in range(1, 14):
		var x: float = MiniView.at(o, k * 0.5 - 0.5, 0).x
		o.draw_line(Vector2(x, ry), Vector2(x, ry - (6.0 if k % 2 == 0 else 3.0)), Palette.INK, 1.0)
	# the figure
	if mem.phase != "next" and mem.phase != "done":
		var tx: float = MiniView.at(o, float(mem.target), 0).x
		var far: float = clampf(float(mem.target) / 6.0, 0.0, 1.0)
		var size: float = cell * (1.0 - 0.3 * far)
		var run_off: float = MiniView.since(o, mem.result_at, 500.0) * cell * 2.0 if mem.phase == "result" and not mem.good else 0.0
		var feet := Vector2(tx + run_off, ground_y)
		var gone: float = MiniView.since(o, mem.result_at, 400.0) if mem.phase == "result" and mem.good else 0.0
		if gone < 1.0:
			var col := Color(0.8, 0.8, 0.85, 1.0 - gone)
			o.draw_circle(feet + Vector2(0, -size * 0.9), size * 0.2, col)
			o.draw_rect(Rect2(feet + Vector2(-size * 0.18, -size * 0.7), Vector2(size * 0.36, size * 0.7)), col)
	# the marker and the arc
	var mx: float = MiniView.at(o, float(mem.marker), 0).x
	MiniView.arrow(o, Vector2(mx, ry - cell * 0.35), Vector2(0, 1), cell * 0.5, Palette.YOU, true)
	var land := Vector2(mx, ground_y)
	var arc_peak: float = cell * (0.8 + 0.25 * float(mem.marker))
	var fly: float = clampf((now - float(mem.fired_at)) / RangeRule.FLY_MS, 0.0, 1.0) if mem.phase == "fly" else -1.0
	var shown: Vector2 = land
	if mem.phase == "fly" or mem.phase == "result":
		shown = Vector2(MiniView.at(o, float(mem.landed), 0).x, ground_y)
	if mem.phase == "aim" or mem.phase == "fly":
		for i in 15:
			var p: float = i / 14.0
			var pt: Vector2 = muzzle.lerp(shown, p) - Vector2(0, sin(p * PI) * arc_peak)
			if fly < 0.0 or p > fly:
				o.draw_circle(pt, 1.5, Color(Palette.YOU, 0.7))
	if fly >= 0.0:
		var bolt: Vector2 = muzzle.lerp(shown, fly) - Vector2(0, sin(fly * PI) * arc_peak)
		o.draw_circle(bolt, 3.5, Palette.MERCY)
	if mem.phase == "result":
		var age: float = MiniView.since(o, mem.result_at, RangeRule.REST_MS)
		var col2: Color = Palette.MERCY if mem.good else Palette.WARN
		var at: Vector2 = Vector2(MiniView.at(o, float(mem.landed), 0).x, ground_y)
		o.draw_arc(at, cell * (0.2 + 0.7 * age), 0.0, TAU, 20, Color(col2, 1.0 - age), 2.5)
	if mem.phase == "aim":
		var left: float = clampf((float(mem.by) - now) / maxf(1.0, float(mem.by) - float(mem.from)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.position.y + 4.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
