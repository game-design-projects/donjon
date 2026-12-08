## Outguess's picture (rules/minigames/outguess.gd): two heads (the monster's colour) at the top, left and right, and you at the
## foot with a shield held to the left or the right. A bite is a head's lunge down to you: in the rehearsal the heads' eyes are shut
## and the bite is pale (the air); then their eyes open, they show fangs and the bites are bright. A block rings on the shield;
## a bite you didn't guard flashes the box.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Outguess = preload("res://src/rules/minigames/outguess.gd")
const Palette = preload("res://src/view/palette.gd")


static func _home(o, side: int) -> Vector2:
	return MiniView.at(o, 1.0 if side == 0 else 5.0, 1.3)


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("habit"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var real: bool = int(mem.landed) >= int(mem.show) or (int(mem.landed) == int(mem.show) - 1 and false)
	var you: Vector2 = MiniView.at(o, 3, 5)
	# the bite in the air: the next one to land
	var k: int = mem.landed
	var land: float = Outguess.land_at(run, k)
	var swing: float = clampf(1.0 - (land - now) / Outguess.SWING_MS, 0.0, 1.0)
	var live: bool = k >= int(mem.show)
	for side in 2:
		var home := _home(o, side)
		var at := home
		if side == Outguess.side_of(run, k) and swing > 0.0:
			var strike: Vector2 = you + Vector2(-cell * 0.9 if side == 0 else cell * 0.9, -cell * 0.2)
			at = home.lerp(strike, swing * swing)
		var col: Color = accent if (live or real) else Color(accent, 0.45)
		o.draw_line(MiniView.at(o, 3, 0.2), at, Color(col, 0.5), cell * 0.18)
		o.draw_circle(at, cell * 0.32, col)
		var open: bool = live or real
		if open:
			o.draw_circle(at + Vector2(-cell * 0.1, -cell * 0.06), 2.4, Color.BLACK)
			o.draw_circle(at + Vector2(cell * 0.1, -cell * 0.06), 2.4, Color.BLACK)
			if swing > 0.2 and side == Outguess.side_of(run, k):
				o.draw_colored_polygon(PackedVector2Array([at + Vector2(-cell * 0.14, cell * 0.12), at + Vector2(-cell * 0.06, cell * 0.3), at + Vector2(0, cell * 0.12)]), Palette.INK)
				o.draw_colored_polygon(PackedVector2Array([at + Vector2(cell * 0.14, cell * 0.12), at + Vector2(cell * 0.06, cell * 0.3), at + Vector2(0, cell * 0.12)]), Palette.INK)
		else:
			o.draw_line(at + Vector2(-cell * 0.16, -cell * 0.04), at + Vector2(-cell * 0.04, -cell * 0.04), Color.BLACK, 2.0)
			o.draw_line(at + Vector2(cell * 0.04, -cell * 0.04), at + Vector2(cell * 0.16, -cell * 0.04), Color.BLACK, 2.0)
	MiniView.soul(o, run, you, 8.0)
	if int(mem.guard) >= 0:
		var dir: float = -1.0 if int(mem.guard) == 0 else 1.0
		var sx: Vector2 = you + Vector2(dir * cell * 0.5, 0)
		o.draw_line(sx + Vector2(0, -cell * 0.38), sx + Vector2(0, cell * 0.38), Palette.MERCY, 5.0)
		o.draw_line(sx + Vector2(dir * 4.0, -cell * 0.3), sx + Vector2(dir * 4.0, cell * 0.3), Color(Palette.MERCY, 0.4), 3.0)
	var since: float = MiniView.since(o, mem.result_at, 400.0)
	if since < 1.0:
		if mem.result == "block":
			o.draw_arc(you + Vector2((-1.0 if int(mem.guard) == 0 else 1.0) * cell * 0.5, 0), cell * (0.2 + 0.5 * since), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - since), 2.0)
		else:
			o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.2 * (1.0 - since)))
