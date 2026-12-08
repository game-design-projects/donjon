## More or less' picture (rules/minigames/moreless.gd): two shelves, left and right; in the flash a heap of blobs (the monster's
## colour) piles up on each, from the foot up. Then they are gone and a bar runs down; when you have stepped, they show again and
## the bigger one is ringed (or the box flashes, when you chose the smaller).
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const MoreLess = preload("res://src/rules/minigames/moreless.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("counts"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var showing: bool = mem.phase == "show" or mem.phase == "reveal"
	for side in 2:
		var mid_c: float = 1.5 if side == 0 else 5.5
		var foot: Vector2 = MiniView.at(o, mid_c, 3.7)
		o.draw_line(foot + Vector2(-cell * 1.4, cell * 0.5), foot + Vector2(cell * 1.4, cell * 0.5), Palette.DIM, 2.0)
		if showing:
			var n: int = mem.counts[side]
			for i in n:
				var slot: Array = MoreLess.SLOTS[i]
				var p: Vector2 = foot + Vector2((float(slot[0]) - 2.0) * cell * 0.5, -float(slot[1]) * cell * 0.46) + Vector2(mem.jit[i]) * cell
				var pop: float = 1.0
				if mem.phase == "show":
					pop = clampf((now - float(mem.shown_at) - i * 22.0) / 120.0, 0.0, 1.0)
				o.draw_circle(p, cell * 0.2 * pop, accent)
				o.draw_circle(p + Vector2(-2, -2) * pop, 1.5, Color(1, 1, 1, 0.45))
			if mem.phase == "reveal" and side == mem.big:
				o.draw_arc(foot + Vector2(0, -cell * 0.9), cell * 1.5, 0.0, TAU, 28, Color(Palette.MERCY, 0.9), 2.0)
	if mem.phase == "show":
		var left: float = clampf((float(mem.show_end) - now) / maxf(1.0, MoreLess.show_ms(run)), 0.0, 1.0)
		var b: Rect2 = MiniView.box(o)
		o.draw_rect(Rect2(b.position.x + 8.0, b.position.y + 5.0, (b.size.x - 16.0) * left, 3.0), Color(accent, 0.8))
	elif mem.phase == "choose":
		var left: float = clampf((float(mem.choose_by) - now) / maxf(1.0, MoreLess.choose_ms(run)), 0.0, 1.0)
		var b: Rect2 = MiniView.box(o)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 4.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
		MiniView.diamond(o, MiniView.at(o, 1.0, 5.5), 4.0, Color(Palette.DIM, 0.6))
		MiniView.diamond(o, MiniView.at(o, 5.0, 5.5), 4.0, Color(Palette.DIM, 0.6))
	if mem.phase == "reveal" and not mem.good:
		o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.15 * (1.0 - MiniView.since(o, mem.chosen_at, MoreLess.REVEAL_MS))))
