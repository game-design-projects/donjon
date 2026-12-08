## Stuck (the slime's game, docs/MONSTER_GAMES.md): you are stuck in a pool of goo and a drop of it is falling on you. Wriggle:
## left, right, left, right, each change of side pulls you a little further out; once out you hop clear and the drop splats on
## nothing. Still stuck when it lands, it lands on you (a hit). Pressing the same side twice running does nothing, and from
## level 3 it lets you sink back a little. Then the goo takes you again and the next drop falls, until the time is up. A higher
## level asks more wriggles in less time.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 7200.0
const PULLS := [4, 5, 6, 7, 8] # wriggles to get out, by level
const DROP_MS := [2400.0, 2200.0, 2000.0, 1800.0, 1600.0] # from a drop showing to its landing, by level, divided by tempo()
const DROP_LEAST_MS := 1100.0
const REST_MS := 700.0 # after a drop has landed, before the goo takes you again
const AFTER_HIT_MS := 600.0 # and this much longer after one landed on you
const SINK_FROM := 3 # from this level a wriggle the same way as the last lets you sink back one
const HOP_MS := 260.0 # how long the hop clear of the pool takes (view)


static func begin(run, _rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"phase": "rest", "next": run.t0 + 200.0, "pulls": 0, "need": PULLS[run.level - 1], "last": 0, "land_at": INF,
		"drop_at": 0.0, "freed_at": -1e9, "landed_at": -1e9, "on_you": false, "rounds": 0}
	print_verbose("stuck: level %d, %d wriggles in %.0f ms" % [run.level, PULLS[run.level - 1], drop_ms(run)])


## How long a drop takes to land at this level and pace.
static func drop_ms(run) -> float:
	return maxf(DROP_LEAST_MS, DROP_MS[run.level - 1] / run.tempo())


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.phase == "rest" and t >= mem.next:
		if t + drop_ms(run) > run.end_t - 100.0:
			mem.phase = "done"
			return
		mem.phase = "stuck"
		mem.pulls = 0
		mem.last = 0
		mem.drop_at = t
		mem.land_at = t + drop_ms(run)
		mem.rounds += 1
		events.append({"type": "sound", "name": "bump"})
	elif mem.phase == "stuck" and t >= mem.land_at:
		mem.landed_at = t
		mem.on_you = true
		run.hurt(t, events)
		mem.phase = "rest"
		mem.next = t + REST_MS + AFTER_HIT_MS
		print_verbose("stuck: the drop landed on you, %d of %d wriggles" % [mem.pulls, mem.need])
	elif mem.phase == "free" and t >= mem.land_at:
		mem.landed_at = t
		mem.on_you = false
		mem.phase = "rest"
		mem.next = t + REST_MS


## Left and right wriggle; up and down do nothing.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "stuck" or d.x == 0:
		return true
	if d.x == mem.last:
		if run.level >= SINK_FROM:
			mem.pulls = maxi(0, mem.pulls - 1)
		run.tell({"type": "sound", "name": "bump"})
		return true
	mem.last = d.x
	mem.pulls += 1
	if mem.pulls >= mem.need:
		mem.phase = "free"
		mem.freed_at = t
		run.win(null, 2, "good")
		print_verbose("stuck: out, %.0f ms before the drop" % (mem.land_at - t))
	else:
		run.tell({"type": "sound", "name": "tick"})
	return true


## How far out of the goo you are: 0 sunk to the chest, 1 out.
static func out(run) -> float:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") == "free":
		return 1.0
	return clampf(float(mem.get("pulls", 0)) / maxf(1.0, float(mem.get("need", 1))), 0.0, 1.0)
