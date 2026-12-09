## Pendulum (the hypnocoil's third): a rod hangs from the top of the box and swings, and where it passes the squares are lit; its next
## places show ahead of it. Its hook slides along the top, so the corners the swing never reaches are not always the same ones:
## go to the one it has left for now, and cross while it is on the other side.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const PIVOT_Y := -2.5 # in squares: above the top row
const SWING := 0.6 # radians each way
const DRIFT := 1.7 # how far along the top its hook slides, each way
const PERIOD_MS := 3400.0
const DRIFT_BEATS := 1.7 # swings to one slide of the hook, there and back
const SAMPLE_MS := 90.0
const LEAD_MS := 720.0
const WIDTH := 0.55 # half the rod's width, in squares


static func begin(run, _rng: Rng) -> void:
	run.mem = {"due": run.t0 + Kit.warn(run, LEAD_MS, 3)}


static func _angle(run, at: float) -> float:
	return SWING * sin(TAU * (at - run.t0) / Kit.ms(run, PERIOD_MS, 2100.0))


## Where the rod hangs from at time `at`: it slides along the top, so the corners that are safe change sides.
static func _hook(run, at: float) -> Vector2:
	return Vector2(3.0 + DRIFT * sin(TAU * (at - run.t0) / (Kit.ms(run, PERIOD_MS, 2100.0) * DRIFT_BEATS)), PIVOT_Y)


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	var sample := Kit.ms(run, SAMPLE_MS, 60.0)
	var lead := Kit.warn(run, LEAD_MS, 3)
	while run.mem.due - lead <= t:
		var now: float = run.mem.due
		var a := _angle(run, now)
		var b := _angle(run, now - sample)
		var lo := minf(a, b)
		var hi := maxf(a, b)
		var cells := []
		for r in Dodge.ROWS:
			for c in Dodge.COLS:
				var off := Vector2(c, r) - _hook(run, now)
				var rho := off.length()
				var phi := atan2(off.x, off.y)
				var half := WIDTH / rho
				if phi >= lo - half and phi <= hi + half:
					cells.append(Dodge.index(c, r))
		if not cells.is_empty():
			Kit.land(run, t, now, cells, sample * 1.3, "bolt")
		run.mem.due += sample
