## Pile-up's picture (rules/minigames/pileup.gd): three beds in a row on the floor, and the babies as rounded blocks in the
## monster's colour, a bigger baby a wider block; your hand, your soul's diamond, hangs over the bed you are at, with the baby you
## hold under it. A pile that topples scatters; one moved over flashes gold.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const Pileup = preload("res://src/rules/minigames/pileup.gd")

const BED_COLS := [1.0, 3.0, 5.0]
const FLOOR_ROW := 5.6


static func _baby(o, at: Vector2, size: int, accent: Color) -> void:
	var cell: float = MiniView.cell_size(o)
	var w: float = cell * (0.46 + 0.28 * size)
	var h: float = cell * 0.5
	var r := Rect2(at - Vector2(w / 2.0, h), Vector2(w, h))
	MiniView.rounded(o, r, h * 0.4, accent.lightened(0.05 * (3 - size)))
	o.draw_circle(at + Vector2(-w * 0.18, -h * 0.58), cell * 0.04, Color.BLACK)
	o.draw_circle(at + Vector2(w * 0.18, -h * 0.58), cell * 0.04, Color.BLACK)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("stacks", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	for b in 3:
		var base: Vector2 = MiniView.at(o, BED_COLS[b], FLOOR_ROW)
		var bed := Rect2(base - Vector2(cell * 0.95, 0), Vector2(cell * 1.9, cell * 0.16))
		o.draw_rect(bed, Color(accent, 0.3))
		o.draw_rect(bed, accent if b == 2 else Palette.DIM, false, 1.5)
		var st: Array = mem.stacks[b]
		for i in st.size():
			_baby(o, base + Vector2(0, -cell * 0.5 * i), int(st[i]), accent)
	var hand: Vector2 = MiniView.at(o, BED_COLS[mem.cur], 1.2)
	var hold_at: Vector2 = hand + Vector2(0, cell * 0.9)
	o.draw_line(hand + Vector2(0, 6), hold_at - Vector2(0, cell * 0.5), Color(Palette.DIM, 0.6), 1.0)
	MiniView.soul(o, run, hand, 7.0)
	if mem.hand > 0:
		_baby(o, hold_at + Vector2(0, cell * 0.3), int(mem.hand), accent)
	var fall: float = MiniView.since(o, mem.topple_at, 450.0)
	if fall < 1.0:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.25 * (1.0 - fall)))
		for i in 6:
			var from: Vector2 = MiniView.at(o, 1.0 + i * 0.9, 4.8)
			o.draw_line(from, from + Vector2(sin(i * 2.3) * 24.0 * fall, 30.0 * fall), Color(accent, 1.0 - fall), 2.0)
	var done: float = MiniView.since(o, mem.done_at, 450.0)
	if done < 1.0:
		var at: Vector2 = MiniView.at(o, BED_COLS[2], 4.6)
		o.draw_arc(at, cell * (0.6 + 0.9 * done), 0.0, TAU, 24, Color(Palette.MERCY, 1.0 - done), 2.0)
	var b: Rect2 = MiniView.box(o)
	var limit: float = Pileup.round_ms(run)
	if limit > 0.0 and not mem.pending:
		var left: float = 1.0 - clampf((now - float(mem.from)) / limit, 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 6.0, b.end.y - 6.0, (b.size.x - 12.0) * left, 3.0), Color(Palette.MERCY, 0.7))

