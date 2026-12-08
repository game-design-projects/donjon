## Crossing's bot: step up when the square above is clear of bolts for the moment it takes to be there and go on; otherwise wait
## where it stands, or step aside (or back) if a bolt is about to meet it. Its slip (the WATCH card's mistake) walks straight up
## into the traffic.
extends RefCounted

const Crossing = preload("res://src/rules/minigames/crossing.gd")

const AHEAD_MS := [450.0, 450.0, 450.0, 340.0, 330.0] # how long a square must stay clear, by level (denser traffic leaves less)
const STEP_MS := 50.0


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("lanes"):
		return ""
	var s: Vector2i = run.soul
	if _clear(run, s.x, s.y - 1, t):
		return "up"
	if _clear(run, s.x, s.y, t):
		return ""
	for option in [["left", Vector2i(-1, 0)], ["right", Vector2i(1, 0)], ["down", Vector2i(0, 1)]]:
		var c: Vector2i = s + option[1]
		if c.x >= 0 and c.x <= 6 and c.y <= 6 and _clear(run, c.x, c.y, t):
			return option[0]
	return ""


static func slip(run, _t: float) -> String:
	return "up"


static func _clear(run, col: int, row: int, t: float) -> bool:
	if not Crossing.has_lane(run, row):
		return true
	var tau := 0.0
	while tau <= AHEAD_MS[run.level - 1]:
		if Crossing.met(run, row, float(col), t + tau):
			return false
		tau += STEP_MS
	return true
