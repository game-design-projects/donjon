## Ambush (the adder's trump, docs/MONSTER_GAMES.md): you are the adder, lying coiled in the middle of a row of long grass, and mice
## run along the row toward you from one side or the other, in the open at first and then behind the grass where they can't
## be seen (the grass only rustles, a moment after). Strike (left or right, the side it comes from) as it reaches you: a mouse
## within the margin of you when you strike is caught (something done right). A strike at nothing leaves you winded a moment (no
## strike), and a mouse that runs past you is gone (a hit); the third gone ends it. A higher level has quicker mice, a narrower
## margin, and from level 4 two on the way at once.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ROW := 4
const MID := 3.0 # where you lie
const SPEED := [1.9, 2.1, 2.3, 2.5, 2.7] # squares a second, by level, times tempo()
const MARGIN := [0.6, 0.55, 0.5, 0.47, 0.45] # how near the mouse's middle to yours a strike catches it, by level
const GAP_MS := [2000.0, 1900.0, 1800.0, 1500.0, 1300.0] # from one mouse setting out to the next, by level
const GRASS := 1.4 # a mouse is out of sight (in the grass) while it is this near your middle or nearer
const WINDED_MS := 480.0
const LUNGE_MS := 180.0
const GONE_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "mice": [], "next": run.t0 + 250.0, "winded_until": -1e9, "struck_at": -1e9, "struck": 0, "caught_at": -1e9,
		"caught_x": MID, "gone": 0, "gone_at": -1e9, "last_side": 0}


static func speed(run) -> float:
	return SPEED[run.level - 1] * run.tempo()


static func x_of(mouse: Dictionary, t: float) -> float:
	return float(mouse.x0) + int(mouse.dir) * float(mouse.v) * (t - float(mouse.born)) / 1000.0


## Whether the mouse is out in the open (and so seen) at `t`: not within the grass round you.
static func seen(mouse: Dictionary, t: float) -> bool:
	return absf(x_of(mouse, t) - MID) > GRASS


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	for m in mem.mice.duplicate():
		var past: float = int(m.dir) * (x_of(m, t) - MID)
		if past > MARGIN[run.level - 1]:
			mem.mice.erase(m)
			mem.gone += 1
			mem.gone_at = t
			run.hurt(t, events)
			if mem.gone >= GONE_MOST:
				run.finish(t)
				mem.next = INF
	if t >= mem.next:
		var side: int = 1 if mem.rng.chance(0.5) else -1
		var v: float = speed(run)
		var flight: float = (MID + 1.0) / v * 1000.0
		if t + flight + 300.0 < run.end_t:
			mem.mice.append({"dir": -side, "x0": MID + side * (MID + 1.0), "v": v * (0.92 + 0.16 * mem.rng.real()), "born": t})
			mem.last_side = side
		mem.next = t + GAP_MS[run.level - 1] * (0.85 + 0.3 * mem.rng.real())


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if d.x == 0 or not mem.has("mice") or t < float(mem.winded_until):
		return true
	mem.struck_at = t
	mem.struck = d.x
	var side: int = d.x
	for m in mem.mice:
		if int(m.dir) == -side and absf(x_of(m, t) - MID) <= MARGIN[run.level - 1]:
			mem.mice.erase(m)
			mem.caught_at = t
			mem.caught_x = x_of(m, t)
			run.win(null, 3, "good")
			run.tell({"type": "sound", "name": "hit"})
			return true
	mem.winded_until = t + WINDED_MS # a strike at nothing
	run.tell({"type": "sound", "name": "bump"})
	return true
