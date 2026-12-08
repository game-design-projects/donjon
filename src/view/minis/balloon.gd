## Balloon's picture (rules/minigames/balloon.gd): the balloon in the monster's colour on its string, a gold ring round it where
## cashing in starts to pay. It swells with each pump and wobbles a little when it is near its limit; cashed in, it floats away
## (gold when it paid); popped, it bursts in shards and the box flashes.
extends RefCounted

const Balloon = preload("res://src/rules/minigames/balloon.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func _radius(cell: float, size: float) -> float:
	return cell * (0.28 + 0.2 * size)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("size"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var anchor: Vector2 = MiniView.at(o, 3.0, 6.0) # the string's foot, where you stand
	var centre: Vector2 = MiniView.at(o, 3.0, 2.6)
	var size: float = mem.size
	var since: float = MiniView.since(o, mem.ended_at, Balloon.AFTER_MS)
	if mem.phase == "gone":
		size = mem.end_size
		if mem.end == "paid":
			centre += Vector2(0.0, -cell * 3.5 * since)
		elif mem.end == "flat":
			centre += Vector2(0.0, -cell * 1.5 * since)
	var ring: float = _radius(cell, Balloon.line(run))
	if mem.phase != "gone" or mem.end != "pop":
		var r: float = _radius(cell, size)
		var wobble := 0.0
		if mem.phase == "live" and size >= mem.pop - 1 and size > 0:
			wobble = sin(now * 0.05) * 1.2
		var pulse: float = 1.0 - MiniView.since(o, mem.pumped_at, 160.0)
		r += cell * 0.06 * pulse
		o.draw_line(centre + Vector2(0, r), anchor + Vector2(sin(now * 0.004) * 3.0, -cell * 0.3), Color(Palette.DIM, 0.8), 1.5)
		if r > 2.0:
			o.draw_circle(centre + Vector2(wobble, 0), r, Color(accent, 0.9))
			o.draw_circle(centre + Vector2(-r * 0.35, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.45))
			o.draw_colored_polygon(PackedVector2Array([centre + Vector2(0, r), centre + Vector2(-4, r + 6), centre + Vector2(4, r + 6)]), Color(accent, 0.9))
		var paid: bool = size >= Balloon.line(run)
		var col: Color = Palette.MERCY if paid else Color(Palette.MERCY, 0.55)
		o.draw_arc(MiniView.at(o, 3.0, 2.6), ring, 0.0, TAU, 48, col, 2.5 if paid else 1.5)
	else:
		var burst: float = since * (Balloon.AFTER_MS / 450.0)
		if burst < 1.0:
			var r: float = _radius(cell, size)
			for i in 12:
				var a: float = TAU * i / 12.0
				var from: Vector2 = centre + Vector2(cos(a), sin(a)) * r * (0.6 + burst)
				var to: Vector2 = centre + Vector2(cos(a), sin(a)) * r * (1.0 + burst * 1.2)
				o.draw_line(from, to, Color(accent, 1.0 - burst), 3.0)
			o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.25 * (1.0 - burst)))
		o.draw_arc(centre, ring, 0.0, TAU, 48, Color(Palette.MERCY, 0.4), 1.5)
	MiniView.soul(o, run, anchor, 8.0)
