## Tug (the cobra's game, docs/MONSTER_GAMES.md): you and the cobra hold the two ends of a rope. It goes slack and taut by turns, and
## you see it in the rope: it straightens a moment before it tightens. Any arrow is a pull. A pull while the rope is slack takes some
## in; enough of them hauls the cobra in (something done right). A pull while it is taut drags you across the floor (a hit, and
## some of what you hauled is lost); the third drag ends it. Not hauled in by the end: a hit. A higher level slackens for less
## time and asks for more pulls.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8000.0
const HAUL := [6, 6, 7, 7, 8] # pulls that haul it in, by level
const SLACK_MS := [[1300.0, 2000.0], [1200.0, 1800.0], [1000.0, 1600.0], [900.0, 1400.0], [800.0, 1200.0]] # how long it stays slack, by level, divided by tempo()
const TAUT_MS := [[700.0, 1100.0], [650.0, 1000.0], [600.0, 950.0], [550.0, 850.0], [500.0, 800.0]]
const RISE_MS := 520.0 # it straightens over this long before it tightens
const FALL_MS := 300.0 # and goes slack over this long
const SLACK_BELOW := 0.5 # a pull is safe while the tension is below this
const DRAGS := 3 # the third drag ends it


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	var mem := {"rng": Rng.new(rng.int_range(1, 1 << 30)), "segs": [], "hauled": 0, "drags": 0, "dragged_at": -1e9, "pulled_at": -1e9, "hauled_at": -1e9, "charged": false}
	run.mem = mem
	var x := 0.0
	var slack := true
	while x < LASTS_MS + 4000.0:
		var span: Array = SLACK_MS[run.level - 1] if slack else TAUT_MS[run.level - 1]
		var d: float = lerpf(span[0], span[1], mem.rng.real()) / run.tempo()
		if slack and x == 0.0:
			d += 500.0 # a moment to see the rope before the first tightening
		mem.segs.append([x, x + d, slack])
		x += d
		slack = not slack


## How tight the rope is at `t`, 0 (limp) to 1 (taut): slack segments tighten over their last RISE_MS, taut ones loosen over their last
## FALL_MS.
static func tension(run, t: float) -> float:
	var x: float = t - run.t0
	for s in run.mem.segs:
		if x < s[1]:
			if s[2]:
				var k: float = clampf((x - (s[1] - RISE_MS)) / RISE_MS, 0.0, 1.0)
				return lerpf(0.1, 0.9, k * k * (3.0 - 2.0 * k))
			var k2: float = clampf((x - (s[1] - FALL_MS)) / FALL_MS, 0.0, 1.0)
			return lerpf(0.9, 0.1, k2 * k2 * (3.0 - 2.0 * k2))
	return 0.1


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func key(run, _d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("segs"):
		return true
	mem.pulled_at = t
	if tension(run, t) < SLACK_BELOW:
		mem.hauled += 1
		run.tell({"type": "sound", "name": "tick"})
		if mem.hauled >= HAUL[run.level - 1]:
			mem.hauled = 0
			mem.hauled_at = t
			run.win(null, 3, "good")
	else:
		mem.hauled = maxi(0, int(mem.hauled) - 2)
		mem.dragged_at = t
		mem.drags += 1
		mem.owed = true # the hit lands with the next update
		if mem.drags >= DRAGS:
			run.finish(t)
	return true
