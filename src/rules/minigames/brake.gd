## Brake (the boulder's game, docs/MONSTER_GAMES.md): a boulder rolls down a slope across the box, faster every moment, and a flag stands
## on the slope. Any arrow is a tap on the brake, and each tap takes some speed off. Bring it to a stop with it on the flag's
## mat (something done right); it rolls on, quicker, if it stops short (it is downhill still), and out of the box's end, it flattens
## you (a hit): then another boulder starts. The third that gets away ends it. A steeper slope at a higher level.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const SLOPE := [2.6, 3.0, 3.5, 4.0, 4.6] # how fast it speeds up, by level (squares a second, each second), times tempo()
const TAP := 1.7 # a tap takes this much speed off (squares a second)
const FLAG_AT := [3, 4, 5] # where the flag may stand, in squares from the left
const TOLERANCE := [0.9, 0.8, 0.7, 0.6, 0.5] # how far from the flag's middle still counts as on it, in squares, by level
const START_MS := 250.0 # the boulder starts rolling this long after it appears
const NEXT_MS := 450.0
const FROM := 1.0 # where it starts, in squares from the left
const GONE := 6.7 # squares: past this it is out of the box
const AWAY := 3 # the third that gets away ends it


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "x": FROM, "v": 0.0, "flag": 4, "phase": "roll", "from": run.t0, "last": run.t0,
		"ended_at": -1e9, "result": "", "tapped_at": -1e9, "away": 0}
	_lay(run, run.t0)


static func slope(run) -> float:
	return SLOPE[run.level - 1] * run.tempo()


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	mem.x = FROM
	mem.v = 0.0
	mem.flag = FLAG_AT[mem.rng.int_range(0, FLAG_AT.size() - 1)]
	mem.phase = "roll"
	mem.from = t
	mem.last = t


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var dt: float = minf(50.0, t - float(mem.last)) / 1000.0
	mem.last = t
	match mem.phase:
		"roll":
			if t - float(mem.from) < START_MS:
				return
			mem.v = float(mem.v) + slope(run) * dt
			mem.x = float(mem.x) + float(mem.v) * dt
			if mem.x >= GONE:
				mem.phase = "gap"
				mem.ended_at = t
				mem.result = "away"
				mem.x = GONE
				mem.away += 1
				run.hurt(t, events)
				if mem.away >= AWAY:
					run.finish(t, NEXT_MS)
		"gap":
			if t - float(mem.ended_at) >= NEXT_MS:
				_lay(run, t)


## Whether the boulder is over the flag's square.
static func on_flag(run) -> bool:
	return absf(float(run.mem.x) - float(run.mem.flag)) <= TOLERANCE[run.level - 1]


static func key(run, _d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "roll" or t - float(mem.from) < START_MS or float(mem.v) <= 0.0:
		return true
	mem.v = maxf(0.0, float(mem.v) - TAP)
	mem.tapped_at = t
	run.tell({"type": "sound", "name": "tick"})
	if mem.v <= 0.0 and on_flag(run):
		mem.phase = "gap"
		mem.ended_at = t
		mem.result = "stopped"
		run.win(null, 2, "good")
	return true
