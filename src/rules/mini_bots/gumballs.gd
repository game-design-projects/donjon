## Gumballs' bot: throw the flap the way the next gumball to reach it must go.
extends RefCounted

const Gumballs = preload("res://src/rules/minigames/gumballs.gd")


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("balls") or mem.balls.is_empty():
		return ""
	var ball: Dictionary = mem.balls[0]
	var want: int = Gumballs.way_for(run, int(ball.shape), float(ball.at))
	if want == int(mem.flap):
		return ""
	return {Gumballs.LEFT: "left", Gumballs.RIGHT: "right", Gumballs.MIDDLE: "down"}[want]
