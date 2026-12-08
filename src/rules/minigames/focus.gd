## Focus (the gazer's trump, docs/MONSTER_GAMES.md): the gazer's eye hangs in the middle of the box, and a lens slides on a rail under it.
## Left and right slide the lens a notch. How blurred the eye looks is how far the lens is from where it is sharp, and that is all
## it tells you: not which way. Find the sharp notch and hold it a moment (something done right); not in time, and the eye fixes on you (a
## hit). Another notch is hidden each time. A longer rail, and a narrower sharp, at a higher level; the third miss ends it.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8500.0
const NOTCHES := [9, 9, 11, 11, 13]
const SHARP := [1, 1, 0, 0, 0] # how far from the sharp notch still looks sharp, by level
const FAR := [5, 6, 7, 8, 9] # the furthest the next sharp notch is laid from the lens, by level
const NEAR := 3
const TIME_MS := [3400.0, 3300.0, 3200.0, 3100.0, 3000.0] # a try's time, by level, divided by tempo()
const HOLD_MS := 450.0 # sharp this long is done
const NEXT_MS := 500.0
const MISSES := 3 # the third miss ends it
const STEP_MS := 130.0 # what a notch is made fair for: a hand's step


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "p": NOTCHES[run.level - 1] / 2, "prev_p": -1, "prev_b": 0, "target": 0, "phase": "play",
		"from": run.t0, "held": 0.0, "last": run.t0, "ended_at": -1e9, "result": "", "misses": 0, "moved_at": -1e9}
	_lay(run, run.t0)


static func time_ms(run) -> float:
	return TIME_MS[run.level - 1] / run.tempo()


## How blurred the eye looks with the lens at notch `p`: the notches from sharp, less what still looks sharp.
static func blur(run, p: int) -> int:
	return maxi(0, absi(p - int(run.mem.target)) - SHARP[run.level - 1])


static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var n: int = NOTCHES[run.level - 1]
	var options := []
	for to in n:
		var d: int = absi(to - int(mem.p))
		if d >= NEAR and d <= FAR[run.level - 1] and (d + 2) * STEP_MS <= 0.55 * TIME_MS[run.level - 1]:
			options.append(to)
	if options.is_empty():
		options.append(0 if int(mem.p) > n / 2 else n - 1)
	mem.target = options[mem.rng.int_range(0, options.size() - 1)]
	mem.prev_p = -1
	mem.phase = "play"
	mem.from = t
	mem.held = 0.0
	mem.last = t


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var dt: float = t - float(mem.last)
	mem.last = t
	if mem.phase == "gap":
		if t - float(mem.ended_at) >= NEXT_MS:
			_lay(run, t)
		return
	if blur(run, mem.p) == 0:
		mem.held += dt
		if mem.held >= HOLD_MS:
			mem.phase = "gap"
			mem.ended_at = t
			mem.result = "sharp"
			run.win(events, 2, "good")
			return
	else:
		mem.held = 0.0
	if t - float(mem.from) >= time_ms(run):
		mem.phase = "gap"
		mem.ended_at = t
		mem.result = "late"
		mem.misses += 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t, NEXT_MS)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "play" or d.x == 0:
		return true
	var to: int = clampi(int(mem.p) + d.x, 0, NOTCHES[run.level - 1] - 1)
	if to == int(mem.p):
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.prev_p = mem.p
	mem.prev_b = blur(run, mem.p)
	mem.p = to
	mem.moved_at = t
	run.tell({"type": "sound", "name": "tick"})
	return true
