## Brace (the quakestone's game, docs/MONSTER_GAMES.md): the floor trembles, one tremor after another, and you stand or crouch.
## Before each lands the floor shakes: a small shake means small pebbles skipping along the floor, so stay on your feet; a big
## shake means rocks coming down from above, so crouch (up stands, down crouches, and you stay as you are till you change).
## The right stance when it lands: something done right. The wrong one: a hit. The third wrong ends it. A higher level has
## shakes closer in size and quicker tremors.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8400.0
const WARN_MS := [900.0, 820.0, 740.0, 680.0, 620.0] # the shaking before a tremor lands, by level, divided by tempo()
const WARN_LEAST_MS := 420.0
const GAP_MS := [350.0, 320.0, 290.0, 260.0, 240.0] # from a landing to the next shaking, by level, divided by tempo()
const GAP_LEAST_MS := 160.0
const SMALL := 0.12 # how far the floor jumps (squares), a small one's
const BIG := [0.5, 0.46, 0.42, 0.37, 0.33] # a big one's, by level
const MISSES := 3
const LANDED_MS := 420.0


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 4
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "sizes": [], "warn_at": [], "land_at": [], "landed": 0, "stance": 0, "stance_at": -1e9,
		"result": "", "result_at": -1e9, "misses": 0, "run_len": 0, "last_size": -1}
	_extend(run, run.t0 + 250.0)


static func warn_ms(run) -> float:
	return maxf(WARN_LEAST_MS, WARN_MS[run.level - 1] / run.tempo())


static func gap_ms(run) -> float:
	return maxf(GAP_LEAST_MS, GAP_MS[run.level - 1] / run.tempo())


static func amp(run, size: int) -> float:
	return SMALL if size == 0 else BIG[run.level - 1]


## Plans tremors from `from` until the end: each a size (0 small, 1 big, never more than three alike running), when it starts shaking and when it lands.
static func _extend(run, from: float) -> void:
	var mem: Dictionary = run.mem
	var t: float = from
	var span: float = LASTS_MS
	while t + warn_ms(run) < run.t0 + span:
		var size: int = mem.rng.int_range(0, 1)
		if mem.run_len >= 3 and size == mem.last_size:
			size = 1 - size
		mem.run_len = (mem.run_len + 1) if size == mem.last_size else 1
		mem.last_size = size
		mem.sizes.append(size)
		mem.warn_at.append(t)
		mem.land_at.append(t + warn_ms(run))
		t += warn_ms(run) + gap_ms(run)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	while int(mem.landed) < mem.sizes.size() and t >= float(mem.land_at[mem.landed]):
		var k: int = mem.landed
		mem.landed = k + 1
		mem.result_at = float(mem.land_at[k])
		mem.result_size = mem.sizes[k]
		if int(mem.stance) == int(mem.sizes[k]):
			mem.result = "good"
			run.win(events, 3, "good")
		else:
			mem.result = "hit"
			mem.misses = int(mem.misses) + 1
			run.hurt(t, events)
			if mem.misses >= MISSES:
				run.finish(t)


## Up stands, down crouches; left and right do nothing.
static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("stance") or d.y == 0:
		return true
	var stance: int = 0 if d.y < 0 else 1
	if stance != int(mem.stance):
		mem.stance = stance
		mem.stance_at = t
		run.tell({"type": "sound", "name": "tick"})
	return true
