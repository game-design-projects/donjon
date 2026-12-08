## Ice rink's picture (rules/minigames/icerink.gd): the squares are pale ice, the rocks grey lumps, thin ice cracked and darker; the star
## shrinks as it melts. You slide: your soul glides along the slide, and falls through thin ice and climbs out where it began.
extends RefCounted

const IceRink = preload("res://src/rules/minigames/icerink.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")

const ICE := Color(0.55, 0.78, 0.95)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("star"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for k in 49:
		var r: Rect2 = MiniView.cell(o, k).grow(-1.0)
		if run.blocked.has(k):
			var c := r.get_center()
			o.draw_circle(c + Vector2(0, cell * 0.06), cell * 0.36, Color(0.22, 0.21, 0.2))
			o.draw_circle(c, cell * 0.32, Color(0.45, 0.43, 0.4))
			o.draw_circle(c + Vector2(-cell * 0.1, -cell * 0.1), cell * 0.12, Color(0.6, 0.58, 0.55))
		elif mem.thin.has(k):
			o.draw_rect(r, Color(ICE, 0.05))
			var c := r.get_center()
			for a in [[-0.3, -0.1, 0.05, 0.15], [0.05, 0.15, 0.3, -0.05], [0.05, 0.15, -0.05, 0.32], [-0.3, 0.2, -0.1, 0.05]]:
				o.draw_line(c + Vector2(a[0], a[1]) * cell, c + Vector2(a[2], a[3]) * cell, Color(ICE, 0.9), 1.5)
		else:
			o.draw_rect(r, Color(ICE, 0.12))
	# the star, melting
	var left: float = clampf(1.0 - (now - float(mem.lay_at)) / maxf(1.0, IceRink.melt_ms(run)), 0.0, 1.0)
	var centre: Vector2 = MiniView.at(o, mem.star % 7, mem.star / 7)
	if mem.got:
		var shine: float = MiniView.since(o, mem.got_at, IceRink.GRAB_MS)
		o.draw_arc(centre, cell * (0.3 + 0.4 * shine), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - shine), 2.0)
	else:
		var s: float = 0.35 + 0.65 * minf(1.0, left / 0.4)
		_star(o, centre, cell * 0.36 * s, Palette.MERCY)
		if left < 0.4:
			o.draw_circle(centre + Vector2(cell * 0.12, cell * 0.34), 2.0, Color(ICE, 0.9)) # a drip
	var slide: Dictionary = mem.slide
	var b: Rect2 = MiniView.box(o)
	var at: Vector2i = run.soul
	var pos := Vector2(at)
	var r := 8.0
	var dur: float = float(slide.end) - float(slide.at) - (350.0 if slide.get("back", false) else 0.0)
	if now < float(slide.end):
		var p: float = clampf((now - float(slide.at)) / maxf(1.0, dur), 0.0, 1.0)
		pos = Vector2(slide.from).lerp(Vector2(slide.to), p)
		if slide.get("back", false) and p >= 1.0:
			var f: float = clampf((now - float(slide.at) - dur) / 350.0, 0.0, 1.0)
			r = 8.0 * (1.0 - f)
			o.draw_arc(MiniView.at(o, pos.x, pos.y), cell * (0.2 + 0.4 * f), 0.0, TAU, 20, Color(ICE, 1.0 - f), 2.0)
		# a streak behind the soul
		o.draw_line(MiniView.at(o, float(slide.from.x), float(slide.from.y)), MiniView.at(o, pos.x, pos.y), Color(Palette.YOU, 0.25), 3.0)
	if r > 0.5:
		MiniView.soul(o, run, MiniView.at(o, pos.x, pos.y), r)
	if not mem.got and mem.misses < IceRink.MISSES:
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	var melted: float = MiniView.since(o, mem.melted_at, 450.0)
	if melted < 1.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * (1.0 - melted)))


static func _star(o, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a: float = -PI / 2.0 + TAU * i / 10.0
		var rr: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	o.draw_colored_polygon(pts, col)
