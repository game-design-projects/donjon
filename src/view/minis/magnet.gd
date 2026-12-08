## Magnet's picture (rules/minigames/magnet.gd): the iron ball (dark, with a shine), the pad (a gold ring with a dot), and when the
## ball is in line with you a thread between you that quickens as the ball is about to roll by itself; a pull's thread shows arrows
## toward you, a push's away. Home on the pad, the pad shines; clamped on you, you flash.
extends RefCounted

const Magnet = preload("res://src/rules/minigames/magnet.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if not mem.has("plan"):
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var pad: Vector2 = MiniView.at(o, mem.pad.x, mem.pad.y)
	var won: float = MiniView.since(o, mem.won_at, Magnet.WON_MS)
	o.draw_arc(pad, cell * 0.38, 0.0, TAU, 28, Palette.MERCY, 2.5)
	o.draw_circle(pad, cell * 0.08, Palette.MERCY)
	if mem.won and won < 1.0:
		o.draw_circle(pad, cell * (0.4 + 0.3 * won), Color(Palette.MERCY, 0.5 * (1.0 - won)))
	var me: Vector2 = MiniView.at(o, run.soul.x, run.soul.y)
	var ball_at: Vector2 = MiniView.at(o, mem.ball.x, mem.ball.y)
	# the ball glides to where it rolled
	var glide: float = MiniView.since(o, mem.rolled_at, 140.0)
	if glide < 1.0:
		ball_at = MiniView.at(o, mem.rolled.x, mem.rolled.y).lerp(ball_at, glide)
	if Magnet.in_line(run.blocked, run.soul, mem.ball) and not mem.won and not mem.clamped:
		var due: float = clampf((now - float(mem.moved_at)) / maxf(1.0, Magnet.wait_ms(run)), 0.0, 1.0)
		o.draw_line(me, ball_at, Color(Palette.YOU, 0.2 + 0.6 * due), 1.5 + 2.0 * due)
		var u: Vector2 = (me - ball_at).normalized()
		var toward: bool = mem.pull if MiniView.since(o, mem.rolled_at, 400.0) < 1.0 else true
		MiniView.arrow(o, ball_at.lerp(me, 0.5), u if toward else -u, cell * 0.35, Color(Palette.YOU, 0.4 + 0.5 * due))
	var r: float = cell * 0.3
	o.draw_circle(ball_at, r, Color(0.16, 0.16, 0.18))
	o.draw_arc(ball_at, r, 0.0, TAU, 20, Color(0.7, 0.72, 0.78), 1.5)
	o.draw_circle(ball_at + Vector2(-r * 0.35, -r * 0.35), r * 0.22, Color(1, 1, 1, 0.6))
	o.draw_arc(ball_at, r + 3.0, -0.6, 0.6, 6, Color(accent, 0.9), 2.0)
	var clamped: float = MiniView.since(o, mem.clamp_at, Magnet.CLAMP_MS)
	if mem.clamped and clamped < 1.0:
		o.draw_circle(me, cell * (0.3 + 0.3 * clamped), Color(Palette.WARN, 0.6 * (1.0 - clamped)))
