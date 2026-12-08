## Juggle (the gumdrop's game, docs/MONSTER_GAMES.md): you walk the floor, the bottom row, and gumdrops bounce in arcs above it.
## Each comes down on a square of the floor, its shadow growing there as it falls: be on that square and it bounces off your
## head (something done right) toward another square; be elsewhere and it lands on you anyway in a splash (a hit) and rolls off,
## to come back in a while; the third on the floor ends it. Two come from level 3 and three at level 5, never landing too close together for you to get from
## one to the next; a higher level also throws them further and quicker.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROW := 6 # the floor
const LASTS_MS := 8000.0
const DROPS := [1, 1, 2, 2, 3] # gumdrops in the air, by level
const FLIGHT_MS := [1500.0, 1350.0, 1350.0, 1200.0, 1150.0] # an arc, by level, divided by tempo()
const FLIGHT_LEAST_MS := 820.0
const STEP_MS := [240.0, 225.0, 205.0, 185.0, 165.0] # what a person is given for a square, by level: higher, a quicker step
const SEE_MS := 300.0
const GAP_MS := 420.0 # the least time between two landings
const REACH := [2, 3, 3, 4, 4] # how far a bounce may send it, by level
const BACK_MS := 1300.0 # a gumdrop that hit the floor comes back after this long
const HOLD_MS := 700.0 # after a hit, every landing waits this much longer
const DROPPED_MOST := 3 # three on the floor and the juggling is over


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = 4
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, ROW)
	run.mem = {"drops": [], "rng": Rng.new(rng.int_range(1, 1 << 30)), "last_t": run.t0, "last_c": 3, "splash": [], "bounced": []}
	for i in DROPS[run.level - 1]:
		run.mem.drops.append({"from": rng.int_range(0, 6), "at": -1, "launch": run.t0, "land": 0.0, "out": false})
		_aim(run, run.mem.drops[-1], run.t0 + 300.0 * i, true)


static func flight_ms(run) -> float:
	return maxf(FLIGHT_LEAST_MS, FLIGHT_MS[run.level - 1] / run.tempo())


## Sends `drop` off from `t` toward a square you can reach from the last landing before it, landing after every landing already set.
static func _aim(run, drop: Dictionary, t: float, first := false) -> void:
	var mem: Dictionary = run.mem
	var land: float = maxf(t + flight_ms(run) * (1.3 if first else 1.0), float(mem.last_t) + GAP_MS)
	var room: int = clampi(floori((land - float(mem.last_t) - SEE_MS) / STEP_MS[run.level - 1]), 0, REACH[run.level - 1])
	var from: int = int(mem.last_c)
	var lo: int = maxi(0, from - room)
	var hi: int = mini(Dodge.COLS - 1, from + room)
	var at: int = mem.rng.int_range(lo, hi)
	if at == from and hi > lo and mem.rng.chance(0.7):
		at = lo if at == hi else hi # a bounce mostly sends it somewhere new
	drop.from = drop.at if drop.at >= 0 else drop.from
	drop.at = at
	drop.launch = t
	drop.land = land
	drop.out = false
	mem.last_t = land
	mem.last_c = at


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	for drop in mem.drops:
		if drop.out:
			if t >= drop.back:
				drop.at = -1
				drop.from = mem.rng.int_range(0, 6)
				_aim(run, drop, t, true)
			continue
		if t < drop.land:
			continue
		if run.soul.x == drop.at:
			run.win(events, 2, "tick")
			mem.bounced.append([drop.at, t])
			if drop.land + flight_ms(run) > run.end_t:
				drop.out = true
				drop.back = INF
				continue
			_aim(run, drop, t)
		else:
			mem.splash.append([drop.at, t])
			drop.out = true
			drop.back = t + BACK_MS
			mem.dropped = int(mem.get("dropped", 0)) + 1
			if mem.dropped >= DROPPED_MOST:
				run.hurt(t, events)
				run.finish(t)
				for other in mem.drops:
					other.out = true
					other.back = INF
				return
			if run.hurt(t, events):
				for other in mem.drops: # a moment to get your feet back
					if not other.out:
						other.land += HOLD_MS
				mem.last_t = float(mem.last_t) + HOLD_MS


## Only left and right: you walk the floor.
static func key(run, d: Vector2i, t: float) -> bool:
	if d.x != 0:
		run.move(d.x, 0, t)
	return true


## Where `drop` is at `t`, in squares (x across, y down), on its arc from where it last bounced to where it lands.
static func where(run, drop: Dictionary, t: float) -> Vector2:
	var p: float = clampf((t - float(drop.launch)) / maxf(1.0, float(drop.land) - float(drop.launch)), 0.0, 1.0)
	var x: float = lerpf(float(drop.from), float(drop.at), p)
	var top: float = 0.6
	var y: float = ROW - 0.9 - (ROW - 0.9 - top) * 4.0 * p * (1.0 - p)
	return Vector2(x, y)
