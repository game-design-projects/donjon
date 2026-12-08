## Dam's picture (rules/minigames/dam.gd): the ooze as blobs in the monster's colour, each squares fading in as it spreads; your walls
## are the box's grey blocks. It dries to a pale crust when sealed, and the whole box flashes when it leaks.
extends RefCounted

const Dam = preload("res://src/rules/minigames/dam.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("ooze", {}).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var dry: bool = mem.result == "dry" and mem.phase == "over"
	for c in mem.ooze:
		var born: float = float(mem.born.get(c, -1e9))
		var grow: float = clampf((now - born) / 220.0, 0.0, 1.0)
		var at: Vector2 = MiniView.at(o, c.x, c.y)
		var col: Color = accent.lerp(Palette.MERCY, 0.55) if dry else accent
		var r: float = cell * (0.28 + 0.2 * grow)
		MiniView.rounded(o, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), cell * 0.18, Color(col, 0.85))
		var wob: float = sin(now / 260.0 + c.x * 1.7 + c.y * 2.3) * cell * 0.05
		o.draw_circle(at + Vector2(-cell * 0.12, -cell * 0.12 + wob), cell * 0.07, Color(1, 1, 1, 0.35))
	# the spread to come: a ring on each square beside the ooze that is free, brightening towards the tick
	if mem.phase == "play":
		var left: float = clampf(1.0 - (float(mem.next_tick) - now) / Dam.period_ms(run), 0.0, 1.0)
		var walls: Dictionary = {}
		for k in run.blocked:
			walls[Vector2i(int(k) % 7, int(k) / 7)] = true
		for c in mem.ooze:
			for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
				var n: Vector2i = c + d
				if n.x >= 0 and n.y >= 0 and n.x < 7 and n.y < 7 and not walls.has(n) and not mem.ooze.has(n):
					o.draw_arc(MiniView.at(o, n.x, n.y), cell * 0.3, 0.0, TAU, 14, Color(accent, 0.2 + 0.5 * left), 1.5)
	var since: float = MiniView.since(o, mem.ended_at, Dam.DONE_MS)
	if mem.phase == "over" and since < 1.0:
		var flash: Color = Palette.MERCY if mem.result == "dry" else Palette.WARN
		o.draw_rect(MiniView.box(o), Color(flash, 0.16 * (1.0 - since)))
