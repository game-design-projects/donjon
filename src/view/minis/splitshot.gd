## Split shot's picture (rules/minigames/splitshot.gd): the targets as rings on the floor, the big blob (the monster's colour) hanging
## over you and growing as it falls, with a mark on the floor where each of its four pieces will land from where you stand (a mark
## that lands on a target fills in). After the landing the pieces fly out and splash, a burst when all four are home.
extends RefCounted

const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")
const SplitShot = preload("res://src/rules/minigames/splitshot.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("targets", []).is_empty():
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var aiming: bool = mem.phase == "aim"
	var flying: bool = mem.phase == "fly"
	for k in mem.targets:
		var at: Vector2 = MiniView.at(o, int(k) % 7, int(k) / 7)
		o.draw_arc(at, cell * 0.3, 0.0, TAU, 20, Palette.INK, 2.0)
		o.draw_circle(at, 2.0, Palette.INK)
	var at_cell: Vector2i = run.soul if aiming else mem.get("at", run.soul)
	var centre: Vector2 = MiniView.at(o, at_cell.x, at_cell.y)
	var fall: float = clampf((now - float(mem.round_at)) / maxf(1.0, float(mem.drop_at) - float(mem.round_at)), 0.0, 1.0)
	if aiming or flying:
		var spots: Array = SplitShot.lands(mem.arms, at_cell)
		for i in 4:
			var k: int = int(spots[i])
			var end: Vector2 = centre + Vector2(SplitShot.DIRS[i]) * cell * float(mem.arms[i])
			var home: bool = k >= 0 and mem.targets.has(k)
			if flying:
				var p: float = clampf((now - float(mem.drop_at)) / SplitShot.FLY_MS, 0.0, 1.0)
				var piece: Vector2 = centre.lerp(end, p)
				o.draw_circle(piece, cell * 0.14, accent)
			else:
				o.draw_line(centre, centre.lerp(end, 0.8), Color(accent, 0.35), 1.5)
				if home:
					o.draw_circle(end, cell * 0.12, Color(accent, 0.9))
				else:
					o.draw_arc(end, cell * 0.12, 0.0, TAU, 12, Color(accent, 0.7), 1.5)
	if aiming:
		var r: float = cell * (0.55 - 0.3 * fall)
		var up: Vector2 = centre + Vector2(0, -cell * (2.4 * (1.0 - fall) + 0.2))
		o.draw_circle(up, r, accent)
		o.draw_circle(up + Vector2(-r * 0.3, -r * 0.3), r * 0.2, Color(1, 1, 1, 0.5))
		o.draw_line(up + Vector2(0, r), centre, Color(accent, 0.25), 1.0)
	var since: float = MiniView.since(o, mem.result_at, 450.0)
	if since < 1.0:
		if mem.result == "good":
			for i in 4:
				var end: Vector2 = centre + Vector2(SplitShot.DIRS[i]) * cell * float(mem.arms[i])
				o.draw_arc(end, cell * (0.2 + 0.4 * since), 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - since), 2.0)
		else:
			o.draw_rect(MiniView.box(o), Color(Palette.WARN, 0.18 * (1.0 - since)))
