## Frog's picture (rules/minigames/frog.gd): a squat frog in the monster's colour with two eyes, on its square; crouched (and
## trembling) once you are close, hopping in an arc from square to square, a gold ring when caught and a red puff where one got away.
extends RefCounted

const Frog = preload("res://src/rules/minigames/frog.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("frog"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var caught: float = MiniView.since(o, mem.caught_at, 450.0)
	if caught < 1.0:
		o.draw_arc(MiniView.at(o, mem.caught.x, mem.caught.y), cell * (0.3 + 0.6 * caught), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - caught), 3.0)
	var gone: float = MiniView.since(o, mem.gone_at, 500.0)
	if gone < 1.0:
		var gp: Vector2 = MiniView.at(o, mem.gone.x, mem.gone.y)
		for i in 5:
			var a: float = TAU * i / 5.0
			o.draw_circle(gp + Vector2(cos(a), sin(a)) * cell * (0.2 + 0.7 * gone), cell * 0.12 * (1.0 - gone), Color(Palette.WARN, 1.0 - gone))
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.12 * (1.0 - gone)))
	if mem.frog.x < 0:
		return
	var hop: float = clampf((now - float(mem.hop_at)) / Frog.HOP_MS, 0.0, 1.0)
	var at: Vector2 = MiniView.at(o, mem.frog.x, mem.frog.y)
	var from: Vector2 = MiniView.at(o, mem.from.x, mem.from.y)
	var pos: Vector2 = from.lerp(at, hop) - Vector2(0, sin(hop * PI) * cell * 0.7) if hop < 1.0 else at
	var tense: bool = Frog.alerted(mem)
	var tremble: float = sin(now / 22.0) * 1.2 if tense else 0.0
	var w: float = cell * (0.4 if not tense else 0.46)
	var h: float = cell * (0.26 if not tense else 0.18)
	o.draw_colored_polygon(_ellipse(pos + Vector2(tremble, cell * 0.08), w, h), accent)
	o.draw_colored_polygon(_ellipse(pos + Vector2(tremble, cell * 0.08), w * 0.65, h * 0.55), accent.lightened(0.35))
	for s in [-1.0, 1.0]:
		var eye: Vector2 = pos + Vector2(s * w * 0.55 + tremble, -h * 0.65 + cell * 0.08)
		o.draw_circle(eye, cell * 0.11, accent)
		o.draw_circle(eye, cell * 0.07, Color.WHITE)
		o.draw_circle(eye + Vector2(0, 1.0), cell * 0.035, Color.BLACK)
	if tense:
		o.draw_arc(pos + Vector2(0, cell * 0.05), cell * 0.62, 0.0, TAU, 20, Color(Palette.WARN, 0.55), 1.5)


static func _ellipse(mid: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(mid + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
