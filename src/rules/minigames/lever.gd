## Lever (the rock's trump, docs/MONSTER_GAMES.md): a bar lies across a stone, a boulder on its left end and you at its right.
## Left and right slide the stone under the bar; up stamps on your end and throws the boulder. How high it goes is the lever's:
## the further the stone from the boulder, the higher a light one flies, and a heavy one needs the stone nearer. Thrown onto the
## ledge: something done right, and another boulder rolls on. Too low, it drops back on the bar; too high, it comes down on you
## (a hit). Left too long, it rolls down the bar onto you (a hit). A higher level brings heavier boulders and a narrower ledge.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const WEIGHTS := [[1, 2], [1, 3], [1, 3], [1, 4], [1, 4]] # the lightest and the heaviest boulder, by level
const LEDGE := [[3, 5], [3, 5], [4, 5], [4, 4], [4, 4]] # the throws that land on the ledge: [lowest, highest], by level
const WAIT_MS := [4200.0, 3900.0, 3600.0, 3300.0, 3000.0] # before an unthrown boulder rolls onto you, by level, divided by tempo()
const WAIT_LEAST_MS := 2200.0
const FLY_MS := 520.0 # a throw in the air
const BAR := 6 # the bar's length, in squares: the boulder at 0, you at BAR


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "f": 3, "w": 1, "since": run.t0, "flying": false, "throw": 0, "thrown_at": -1e9,
		"result": "", "rolled_at": -1e9}
	_boulder(run, run.t0)


static func _boulder(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var range_w: Array = WEIGHTS[run.level - 1]
	mem.w = mem.rng.int_range(range_w[0], range_w[1])
	mem.since = t
	mem.flying = false


## How high a stamp throws a boulder of weight `w` with the stone `f` squares from it: the nearer the stone to the boulder (your
## arm the longer), the higher; the heavier the boulder, the lower. Right for the ledge (4) with the stone at 5 - w.
static func throw_of(f: int, w: int) -> int:
	return 9 - w - f


static func lands(run, height: int) -> bool:
	var ledge: Array = LEDGE[run.level - 1]
	return height >= ledge[0] and height <= ledge[1]


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.flying:
		if t < float(mem.thrown_at) + FLY_MS:
			return
		mem.flying = false
		var ledge: Array = LEDGE[run.level - 1]
		if mem.throw > ledge[1]:
			mem.result = "over"
			run.hurt(t, events)
			_boulder(run, t)
		elif mem.throw >= ledge[0]:
			mem.result = "ledge"
			run.win(events, 3, "good")
			_boulder(run, t)
		else:
			mem.result = "short"
			events.append({"type": "sound", "name": "bump"})
		mem.result_at = t
		return
	if t - float(mem.since) >= maxf(WAIT_LEAST_MS, WAIT_MS[run.level - 1] / run.tempo()):
		mem.rolled_at = t
		run.hurt(t, events)
		_boulder(run, t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("f") or mem.flying:
		return true
	if d.x != 0:
		mem.f = clampi(int(mem.f) + d.x, 1, BAR - 1)
		run.tell({"type": "sound", "name": "tick"})
	elif d.y < 0:
		mem.throw = throw_of(mem.f, mem.w)
		mem.flying = true
		mem.thrown_at = t
		run.tell({"type": "sound", "name": "hit"})
	return true
