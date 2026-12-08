## Switchyard's picture (rules/minigames/switchyard.gd): the boulders at the top, each as big as it is, each with its track drawn down to
## where it ends now; switches as small pivots with a mark toward the side they send a boulder; holes at the foot, as big as the
## boulder they take, ringed bright when a boulder of their size is bound for them. At the roll the boulders run down their tracks.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Switchyard = preload("res://src/rules/minigames/switchyard.gd")

const BIG := 0.3
const SMALL := 0.17


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("starts", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var n: int = mem.starts.size()
	var ends := {}
	for i in n:
		var cells: Array = Switchyard.route(mem, i, mem.switches)
		var pts := PackedVector2Array()
		for c in cells:
			pts.append(MiniView.at(o, c.x, c.y))
		o.draw_polyline(pts, Color(accent, 0.35), 2.0)
		ends[cells.back().x] = int(mem.sizes[i])
	# holes at the foot
	for x in mem.holes:
		var at: Vector2 = MiniView.at(o, x, Switchyard.FOOT)
		var r: float = cell * (BIG if mem.holes[x] == 1 else SMALL) + 2.0
		o.draw_circle(at, r, Color.BLACK)
		var bound: bool = ends.has(x) and ends[x] == mem.holes[x]
		o.draw_arc(at, r, 0.0, TAU, 20, Palette.MERCY if bound else Palette.DIM, 2.0)
	# switches
	for c in mem.switches:
		var at: Vector2 = MiniView.at(o, c.x, c.y)
		var right: bool = mem.switches[c]
		var turn: float = MiniView.since(o, mem.thrown_at, 160.0) if c == mem.thrown else 1.0
		o.draw_circle(at, cell * 0.1, Palette.INK)
		var lean: float = (1.0 if right else -1.0)
		var from_lean: float = -lean if turn < 1.0 else lean
		var tip: Vector2 = at + Vector2(lerpf(from_lean, lean, turn) * cell * 0.38, cell * 0.3)
		o.draw_line(at, tip, Palette.YOU, 3.0)
		o.draw_circle(tip, 2.5, Palette.YOU)
	# the boulders: waiting, or rolling their tracks
	var rolled: float = now - float(mem.rolled_at)
	for i in n:
		var cells: Array = Switchyard.route(mem, i, mem.switches)
		var at: Vector2 = MiniView.at(o, cells[0].x, cells[0].y)
		if mem.phase != "set" and rolled >= 0.0:
			var u: float = clampf(rolled / Switchyard.ROW_MS, 0.0, float(Switchyard.FOOT))
			var k: int = mini(int(u), Switchyard.FOOT - 1)
			at = MiniView.at(o, cells[k].x, cells[k].y).lerp(MiniView.at(o, cells[k + 1].x, cells[k + 1].y), u - k)
		var r: float = cell * (BIG if mem.sizes[i] == 1 else SMALL)
		o.draw_circle(at, r, accent.darkened(0.25))
		o.draw_arc(at, r, 0.0, TAU, 18, MiniView.ROCK_LINE, 2.0)
	if mem.phase == "set":
		var left: float = clampf(1.0 - (now - float(mem.from)) / Switchyard.fuse_ms(run), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	else:
		var x: float = MiniView.since(o, mem.rolled_at + (Switchyard.FOOT + 1) * Switchyard.ROW_MS, 400.0)
		if x < 1.0:
			o.draw_rect(b, Color(Palette.MERCY if mem.result == "sorted" else Palette.WARN, 0.16 * (1.0 - x)))
