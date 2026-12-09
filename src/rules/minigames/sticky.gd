## Sticky bomb (the sapper's third): bombs stick to the squares you have just left. Every beat one is left where you stood a
## moment ago, counts down and blows in a plus, so what is behind you is never safe to stand on or to walk back over. Keep ahead
## of them, and don't circle.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before it lands (Kit.squeeze_gap: shorter the faster it runs)
const HOT_EASE := 1.3 # one a little less often on the hate route, where it squeezes
const SQUEEZE_MS := 500.0
const BEAT_MS := 300.0
const FUSE_BEATS := 3
const EVERY_MS := 1100.0 # one is left this often
const LAG_MS := 520.0 # it sticks where you stood this long ago
const HIT_MS := 300.0
const REACH := 2
const REACH_HARD := 3
const LINES := true # the blast runs the whole row and column
const TRAILS := 2 # bombs left at each beat, the later one where you stood longer ago
const NEAR_SAFE := 2 # squares within two steps of you that no bomb takes
const FIERCE := 1.35


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "trail": [[run.t0, run.soul]]}


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var trail: Array = run.mem.trail
	if trail[-1][1] != run.soul:
		trail.append([t, run.soul])
	if trail.size() > 40:
		trail.pop_front()
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS * (HOT_EASE if Kit.speed(run) >= HOT else 1.0), 520.0)
	for n in TRAILS:
		var lag := Kit.ms(run, LAG_MS, 300.0) * (1.0 + 1.6 * n)
		var at: Vector2i = trail[0][1]
		for e in trail:
			if e[0] <= t - lag:
				at = e[1]
		_stick(run, t, at, events)


static func _stick(run, t: float, at: Vector2i, events: Array) -> void:
	var reach := REACH_HARD if Kit.speed(run) >= FIERCE else REACH
	var cells := Kit.plus(at)
	for d in Kit.DIRS:
		for j in range(2, (Dodge.COLS if LINES else reach) + 1):
			cells.append_array(Kit.cells_of([at + d * j]))
	if _near_safe(run, cells) < NEAR_SAFE:
		print_verbose("sticky: a bomb on %s would leave no way out, skipped" % at)
		return
	var beat := maxf(BEAT_MS / sqrt(Kit.speed(run)), 300.0)
	var before: int = run.hazards.size()
	var fuse := Kit.warn(run, FUSE_BEATS * beat, 2)
	var hub := Dodge.index(at.x, at.y)
	cells.erase(hub)
	Kit.land(run, t, t + fuse, cells, HIT_MS, "blast") # the arms show only a moment before: one step off them is all it takes
	if Kit.speed(run) >= HOT:
		Kit.hold(run, t, cells, t + fuse - Kit.squeeze_gap(run, SQUEEZE_MS), "blast", 100.0)
	Kit.land(run, t, t + fuse, [hub], HIT_MS, "blast", {"at": hub, "mark": "bomb", "mark_warn": true, "shows": fuse})
	if run.hazards.size() > before:
		var h: Dictionary = run.hazards.back()
		h["beat"] = fuse / FUSE_BEATS
	events.append({"type": "sound", "name": "tick"})
	print_verbose("sticky: a bomb stuck on %s (you are on %s), reach %d" % [at, run.soul, reach])


## How many open squares within two steps of the soul stay clear of every bomb still to blow, `cells` (the new one) included.
static func _near_safe(run, cells: Array) -> int:
	var taken := {}
	for k in cells:
		taken[k] = true
	for h in run.hazards:
		if h.kind == "blast":
			for k in h.cells:
				taken[k] = true
	var n := 0
	for r in range(run.soul.y - 2, run.soul.y + 3):
		for c in range(run.soul.x - 2, run.soul.x + 3):
			if absi(c - run.soul.x) + absi(r - run.soul.y) <= 2 and Dodge.in_box(c, r):
				if not taken.has(Dodge.index(c, r)) and not run.blocked.has(Dodge.index(c, r)):
					n += 1
	return n
