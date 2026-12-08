## Brake's bot: tap whenever the boulder would not stop before the flag's square if it only tapped from here on, and once it creeps over
## the flag, tap it to a stop. Its slip (the WATCH card's mistake) never taps.
extends RefCounted

const Brake = preload("res://src/rules/minigames/brake.gd")

const TAP_GAP_S := 0.1 # how often the bot can tap, seconds


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "roll" or t - float(mem.from) < Brake.START_MS or float(mem.v) <= 0.0:
		return ""
	var v: float = mem.v
	var x: float = mem.x
	var flag: float = mem.flag
	if Brake.on_flag(run) and v <= Brake.TAP:
		return "up"
	if x > flag + 0.45 and v > 0.0:
		return "up" # past it: all there is left to do
	# tapping from now on slows it by (TAP / gap) less the slope; where would it stop?
	var slow: float = Brake.TAP / TAP_GAP_S - Brake.slope(run)
	var stop_at: float = x + v * v / (2.0 * slow)
	return "up" if stop_at >= flag - 0.1 else ""


static func slip(_run, _t: float) -> String:
	return ""
