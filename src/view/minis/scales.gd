## Scales' picture (rules/minigames/scales.gd): a balance on a post. The beam tilts toward the heavier pan, as far as it is
## heavier, and hangs level when they match. The heap on the left pan is pebbles of three sizes in a heap; yours on the right is
## small and big ones. Down in the corners a small pebble and a big one show which key puts which on. Level: the post shines;
## tipped out: the pan swings away in a red flash.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Scales = preload("res://src/rules/minigames/scales.gd")

const UNIT := 0.14 # a small pebble's radius in squares; weight w has radius UNIT * sqrt(w)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("heap") or mem.heap.is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var diff: int = Scales.mine(mem) - int(mem.weight)
	var tilt: float = clampf(diff * 0.07, -0.38, 0.38)
	var pivot: Vector2 = MiniView.at(o, 3.0, 1.2)
	var half: float = cell * 2.5
	var left_end: Vector2 = pivot + Vector2(-cos(tilt), -sin(tilt)) * half
	var right_end: Vector2 = pivot + Vector2(cos(tilt), sin(tilt)) * half
	var shine: float = 1.0 - MiniView.since(o, mem.done_at, Scales.REST_MS)
	var lost: float = MiniView.since(o, mem.lost_at, Scales.REST_MS)
	# the post
	var foot: float = b.end.y - cell * 0.9
	o.draw_colored_polygon(PackedVector2Array([pivot + Vector2(-cell * 0.12, 0), pivot + Vector2(cell * 0.12, 0), Vector2(pivot.x + cell * 0.45, foot), Vector2(pivot.x - cell * 0.45, foot)]), Color(0.3, 0.27, 0.22))
	o.draw_rect(Rect2(pivot.x - cell * 0.9, foot, cell * 1.8, cell * 0.14), Color(0.3, 0.27, 0.22))
	o.draw_line(left_end, right_end, Palette.INK, 4.0)
	o.draw_circle(pivot, cell * 0.14, Color(Palette.MERCY, 0.5 + 0.5 * shine) if shine > 0.0 else Palette.DIM)
	# the pans
	var drop: float = cell * 1.25
	var swing := Vector2(lost * cell * 2.0 * (1.0 if mem.why == "tip" else 0.0), lost * cell * 0.8 * (1.0 if mem.why == "tip" else 0.0)) if lost < 1.0 and mem.lost_at > 0.0 else Vector2.ZERO
	_pan(o, left_end, drop, cell, mem.heap, accent, Vector2.ZERO)
	_pan(o, right_end, drop, cell, mem.pan, accent, swing)
	# which key is which
	var small_at: Vector2 = Vector2(b.position.x + cell * 0.5, b.end.y - cell * 0.4)
	var big_at: Vector2 = Vector2(b.end.x - cell * 0.5, b.end.y - cell * 0.4)
	o.draw_circle(small_at, cell * UNIT * 1.0, Color(accent, 0.8))
	o.draw_circle(big_at, cell * UNIT * sqrt(3.0), Color(accent, 0.8))
	MiniView.arrow(o, small_at + Vector2(cell * 0.45, 0), Vector2(-1, 0), cell * 0.35, Palette.YOU, true)
	MiniView.arrow(o, big_at + Vector2(-cell * 0.45, 0), Vector2(1, 0), cell * 0.35, Palette.YOU, true)
	if mem.phase == "play":
		var left: float = clampf((float(mem.by) - now) / maxf(1.0, float(mem.by) - float(mem.from)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.position.y + 4.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.WARN, 0.8))
	if lost < 1.0 and mem.lost_at > 0.0:
		o.draw_rect(b, Color(Palette.WARN, 0.18 * (1.0 - lost)))


## A pan hanging `drop` under a beam end, with pebbles of `weights` heaped on it.
static func _pan(o, end: Vector2, drop: float, cell: float, weights: Array, accent: Color, swing: Vector2) -> void:
	var pan: Vector2 = end + Vector2(0, drop) + swing
	o.draw_line(end, pan + Vector2(-cell * 0.75, 0), Color(Palette.DIM, 0.8), 1.5)
	o.draw_line(end, pan + Vector2(cell * 0.75, 0), Color(Palette.DIM, 0.8), 1.5)
	o.draw_line(pan + Vector2(-cell * 0.75, 0), pan + Vector2(cell * 0.75, 0), Palette.INK, 4.0)
	var x := -cell * 0.62
	var row_y := 0.0
	var row_h := 0.0
	for w in weights:
		var r: float = cell * UNIT * sqrt(float(w))
		if x + r > cell * 0.7:
			x = -cell * 0.62
			row_y -= row_h * 1.7
			row_h = 0.0
		o.draw_circle(pan + Vector2(x + r, row_y - r - 2.0), r, accent.darkened(0.15 * (float(w) - 1.0)))
		o.draw_arc(pan + Vector2(x + r, row_y - r - 2.0), r, 0.0, TAU, 12, MiniView.ROCK_LINE, 1.0)
		x += r * 2.0 + 2.0
		row_h = maxf(row_h, r)
