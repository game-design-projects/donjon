## Range (the lookout's game, docs/MONSTER_GAMES.md): the lookout's tower stands at the left of the box, a figure stands somewhere
## along the ground, and a ruler runs along the foot with a marker on it: the range the bolt will be fired at (a dotted arc from
## the tower shows where it would come down). Left and right set the marker, half a square at a time; up fires. The bolt flies to
## the marker whether you press or not when the time is up. It comes down on the figure (within the margin): something done
## right; anywhere else: the figure gets away (a hit). The third one lost ends it. A higher level has less time and a narrower margin.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const MARGIN := [1.0, 0.5, 0.5, 0.25, 0.25] # how far from the figure the bolt may come down, in squares, by level
const AIM_MS := [5000.0, 4500.0, 4000.0, 3600.0, 3300.0] # to set it, by level, divided by tempo()
const AIM_LEAST_MS := 2300.0
const FLY_MS := 480.0
const REST_MS := 650.0 # the result stays this long
const LOST_MOST := 3
const NEAR := 3.0 # a figure is never further than this from where the marker is


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "marker": 3.0, "target": 3.0, "phase": "next", "next": run.t0 + 200.0, "by": run.t0, "from": run.t0, "fired_at": -1e9,
		"landed": 3.0, "good": false, "lost": 0, "result_at": -1e9}


static func aim_ms(run) -> float:
	return maxf(AIM_LEAST_MS, AIM_MS[run.level - 1] / run.tempo())


static func margin(run) -> float:
	return MARGIN[run.level - 1]


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	match mem.phase:
		"next":
			if t < mem.next:
				return
			if t + aim_ms(run) * 0.5 > run.end_t:
				mem.phase = "done"
				return
			var options := []
			for k in range(2, 13):
				var x: float = k * 0.5
				var d: float = absf(x - float(mem.marker))
				if d >= margin(run) + 0.5 and d <= NEAR:
					options.append(x)
			mem.target = mem.rng.pick(options)
			mem.phase = "aim"
			mem.from = t
			mem.by = t + aim_ms(run)
		"aim":
			if t >= mem.by:
				_fire(run, t)
		"fly":
			if t >= float(mem.fired_at) + FLY_MS:
				mem.good = absf(float(mem.landed) - float(mem.target)) <= margin(run) + 0.001
				mem.result_at = t
				mem.phase = "result"
				if mem.good:
					run.win(events, 3, "good")
				else:
					mem.lost += 1
					run.hurt(t, events)
					if mem.lost >= LOST_MOST:
						run.finish(t, REST_MS)
		"result":
			if t >= float(mem.result_at) + REST_MS:
				mem.phase = "next"
				mem.next = t


static func _fire(run, t: float) -> void:
	var mem: Dictionary = run.mem
	mem.landed = mem.marker
	mem.fired_at = t
	mem.phase = "fly"


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "aim":
		return true
	if d.x != 0:
		mem.marker = clampf(float(mem.marker) + 0.5 * d.x, 0.5, 6.5)
		run.tell({"type": "sound", "name": "tick"})
	elif d.y < 0:
		_fire(run, t)
		run.tell({"type": "sound", "name": "hit"})
	return true
