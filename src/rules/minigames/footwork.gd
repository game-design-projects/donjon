## Footwork (the duelist's game, docs/MONSTER_GAMES.md): she fences you along a row, her blade three squares long. She steps in and out;
## left and right step you, and the blade's length is the right distance: while the tip just touches you the touch builds up, and
## when it is full that is something done right. Further off and it drains (slower); closer and, once she has had a moment, she pricks you (a
## hit) and steps back to blade's length; the third prick ends it. A higher level has her step quicker and be quicker to prick.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROW := 3
const LASTS_MS := 8000.0
const BLADE := 3 # the right distance, in squares
const FILL_MS := 1100.0 # at the right distance this long fills it
const DRAIN := 0.5 # and away from it, it drains at this much of that
const STEP_MS := [1000.0, 900.0, 820.0, 740.0, 680.0] # between her steps, by level, divided by tempo(); each is a quarter more or less
const GRACE_MS := [520.0, 480.0, 440.0, 400.0, 360.0] # too close this long and she pricks, by level, divided by tempo()
const PRICKS := 3 # the third prick ends it
const NEAREST := 1 # her squares: she steps in and out between these
const FARTHEST := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "f": 2, "meter": 0.0, "last": run.t0, "close_since": -1.0, "next_step": run.t0 + 500.0,
		"stepped_at": -1e9, "from_f": 2, "pricked_at": -1e9, "filled_at": -1e9}
	run.soul = Vector2i(2 + BLADE, ROW)


static func distance(run) -> int:
	return run.soul.x - int(run.mem.f)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var dt: float = t - float(mem.last)
	mem.last = t
	if t >= float(mem.next_step):
		var f: int = mem.f
		var to: int = f + (1 if mem.rng.chance(0.5) else -1)
		if to < NEAREST or to > FARTHEST:
			to = f + (f - to) # at the end of her room she can only turn back
		mem.from_f = f
		mem.f = to
		mem.stepped_at = t
		mem.next_step = t + STEP_MS[run.level - 1] * lerpf(0.75, 1.25, mem.rng.real()) / run.tempo()
		if int(mem.f) >= run.soul.x: # she can't step onto you: you are pushed back
			run.soul.x = mini(Dodge.COLS - 1, int(mem.f) + 1)
	var d: int = distance(run)
	if d == BLADE:
		mem.meter = minf(FILL_MS, float(mem.meter) + dt)
		mem.close_since = -1.0
		if mem.meter >= FILL_MS:
			mem.meter = 0.0
			mem.filled_at = t
			run.win(events, 3, "good")
	else:
		mem.meter = maxf(0.0, float(mem.meter) - dt * DRAIN)
		if d < BLADE:
			if float(mem.close_since) < 0.0:
				mem.close_since = t
			elif t - float(mem.close_since) >= GRACE_MS[run.level - 1] / run.tempo():
				mem.pricked_at = t
				mem.close_since = -1.0
				mem.meter = 0.0
				mem.from_f = mem.f
				mem.f = clampi(run.soul.x - BLADE, NEAREST, FARTHEST) # she steps back to blade's length
				mem.stepped_at = t
				run.hurt(t, events)
				mem.pricks = int(mem.get("pricks", 0)) + 1
				if mem.pricks >= PRICKS:
					run.finish(t)
		else:
			mem.close_since = -1.0


static func key(run, d: Vector2i, _t: float) -> bool:
	var mem: Dictionary = run.mem
	if d.x == 0:
		return true
	var to: int = run.soul.x + d.x
	if to <= int(mem.f) or to >= Dodge.COLS:
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul.x = to
	return true
