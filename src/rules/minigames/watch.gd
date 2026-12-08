## Watch (the lookout's trump, docs/MONSTER_GAMES.md): figures stand along the horizon, a few of them, each of a shape and a size.
## They are shown a moment and the horizon blinks empty; when they are back, one of them is new (another shape, or another
## size). Point at it: left and right move the pointer along them, up picks. The new one: something done right; any other, or
## too long over it: a hit. The figures as they now stand are what the next blink changes one of, so the picture to remember is
## always the one just seen. The third miss ends it. A higher level has more figures and the new one differs less: a shape, then a size.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")
const Shapes = preload("res://src/view/mini_shapes.gd")

const LASTS_MS := 9000.0
const FIGURES := [4, 4, 5, 5, 6]
const FIRST_LOOK_MS := 1500.0 # the figures are shown this long before the first blink, divided by tempo()
const BLINK_MS := [420.0, 400.0, 380.0, 360.0, 340.0] # the horizon empty, by level
const CHOOSE_MS := [3600.0, 3300.0, 3000.0, 2700.0, 2500.0] # to point, by level, divided by tempo()
const CHOOSE_LEAST_MS := 1800.0
const REVEAL_MS := 650.0
const SIZES := [0.55, 0.78, 1.0]
const MISSED_MOST := 3
## How the new figure differs, by level: "shape" (another shape and size), "kind" (another shape), "any", "size" (one size step).
const CHANGE := ["shape", "kind", "any", "kind", "size"]


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "figs": [], "phase": "look", "until": run.t0 + FIRST_LOOK_MS / run.tempo() + 200.0, "point": 0, "changed": -1, "last": -1,
		"chosen": -1, "chosen_at": -1e9, "good": false, "missed": 0, "from": run.t0, "by": run.t0}
	var n: int = FIGURES[run.level - 1]
	for i in n:
		run.mem.figs.append({"kind": run.mem.rng.int_range(0, Shapes.COUNT - 1), "size": run.mem.rng.int_range(0, 2)})
	run.mem.point = n / 2


static func choose_ms(run) -> float:
	return maxf(CHOOSE_LEAST_MS, CHOOSE_MS[run.level - 1] / run.tempo())


## One figure of the horizon becomes another (not the one that changed last), by this level's kind of change.
static func _change(run) -> void:
	var mem: Dictionary = run.mem
	var n: int = mem.figs.size()
	var i: int = mem.rng.int_range(0, n - 1)
	if i == mem.last:
		i = (i + 1 + mem.rng.int_range(0, n - 2)) % n
	var fig: Dictionary = mem.figs[i]
	var how: String = CHANGE[run.level - 1]
	if how == "any":
		how = "kind" if mem.rng.chance(0.5) else "size"
	match how:
		"shape":
			fig.kind = (int(fig.kind) + mem.rng.int_range(1, Shapes.COUNT - 1)) % Shapes.COUNT
			fig.size = (int(fig.size) + mem.rng.int_range(1, 2)) % 3
		"kind":
			fig.kind = (int(fig.kind) + mem.rng.int_range(1, Shapes.COUNT - 1)) % Shapes.COUNT
		_:
			fig.size = int(fig.size) + 1 if int(fig.size) == 0 or (int(fig.size) == 1 and mem.rng.chance(0.5)) else int(fig.size) - 1
	mem.changed = i
	mem.last = i


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	match mem.phase:
		"look", "reveal":
			if t >= mem.until:
				if t + BLINK_MS[run.level - 1] + choose_ms(run) * 0.6 > run.end_t:
					mem.phase = "done"
					return
				mem.phase = "blink"
				mem.until = t + BLINK_MS[run.level - 1]
		"blink":
			if t >= mem.until:
				_change(run)
				mem.phase = "choose"
				mem.from = t
				mem.by = t + choose_ms(run)
				mem.point = mem.figs.size() / 2
				mem.chosen = -1
		"choose":
			if t >= mem.by:
				_pick(run, t, -1, events)


static func _pick(run, t: float, i: int, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.chosen = i
	mem.chosen_at = t
	mem.good = i == mem.changed
	mem.phase = "reveal"
	mem.until = t + REVEAL_MS
	if mem.good:
		run.win(events, 3, "good")
		return
	mem.missed += 1
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true
	if mem.missed >= MISSED_MOST:
		run.finish(t, REVEAL_MS)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return true
	if d.x != 0:
		mem.point = clampi(int(mem.point) + d.x, 0, mem.figs.size() - 1)
		run.tell({"type": "sound", "name": "tick"})
	elif d.y < 0:
		_pick(run, t, int(mem.point))
	return true


## The figure's place along the horizon, in squares.
static func place(i: int, n: int) -> float:
	var spacing: float = minf(1.4, 5.6 / maxf(1.0, n - 1.0))
	return 3.0 + (i - (n - 1) / 2.0) * spacing
