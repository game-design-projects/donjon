## Gumballs (the gumdrop's game, docs/MONSTER_GAMES.md): gumballs roll down a chute in the middle of the box, round ones and
## square ones (and from level 3 three-cornered ones), and at its foot a flap sends each into a jar: the left jar is for round,
## the right for square, the middle one (from level 3) for three-cornered. The arrows throw the flap that way. A gumball in its own
## jar is something done right; in the wrong jar it bursts on you (a hit), and the third wrong one jams the machine and ends it.
## A higher level rolls them quicker and closer together, and at level 5 the jars change places half way (you see them slide).
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8000.0
const EVERY_MS := [1300.0, 1150.0, 1050.0, 900.0, 800.0] # from one gumball to the next, by level, divided by tempo()
const EVERY_LEAST_MS := 520.0
const ROLL_MS := 1150.0 # down the chute, divided by tempo()
const ROLL_LEAST_MS := 750.0
const THREE_FROM := 3
const SWAP_AT := 5 # at this level the jars change places half way
const JAMS := 3
const LEFT := -1
const MIDDLE := 0
const RIGHT := 1


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 4
	run.lasts(LASTS_MS)
	var swap_at: float = run.t0 + LASTS_MS * 0.5 if run.level >= SWAP_AT else INF
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "balls": [], "next": run.t0 + 300.0, "flap": LEFT, "wrong": 0,
		"swap_at": swap_at, "landed": []}


## Which way a gumball of `shape` must go at `t`: round left, square right, three-cornered the middle; swapped after `swap_at`.
static func way_for(run, shape: int, t: float) -> int:
	var w: int = [LEFT, RIGHT, MIDDLE][shape]
	return -w if t >= float(run.mem.swap_at) else w


static func roll_ms(run) -> float:
	return maxf(ROLL_LEAST_MS, ROLL_MS / run.tempo())


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if t >= mem.next and t + roll_ms(run) < run.end_t - 100.0:
		mem.next = t + maxf(EVERY_LEAST_MS, EVERY_MS[run.level - 1] / run.tempo())
		var shapes: int = 3 if run.level >= THREE_FROM else 2
		mem.balls.append({"shape": mem.rng.int_range(0, shapes - 1), "in": t, "at": t + roll_ms(run)})
	var left := []
	for ball in mem.balls:
		if t < ball.at:
			left.append(ball)
			continue
		var went: int = mem.flap
		var good: bool = went == way_for(run, ball.shape, t)
		mem.landed.append({"shape": ball.shape, "way": went, "t": t, "good": good})
		if mem.landed.size() > 8:
			mem.landed.pop_front()
		if good:
			run.win(events, 2, "tick")
		else:
			run.iframes = 0.0 # each wrong one counts
			run.hurt(t, events)
			mem.wrong += 1
			if mem.wrong >= JAMS:
				run.finish(t)
				left = []
				break
	mem.balls = left


## Left, right (and from level 3 down, the middle) throw the flap.
static func key(run, d: Vector2i, _t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("flap"):
		return true
	if d.x != 0:
		mem.flap = d.x
	elif d.y > 0 and run.level >= THREE_FROM:
		mem.flap = MIDDLE
	run.tell({"type": "sound", "name": "tick"})
	return true
