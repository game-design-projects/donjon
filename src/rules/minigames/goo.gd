## Goo rain: blobs fall, some aimed at you; each splashes a small cross where its squares glow. A champion's goo comes down
## faster: the same splash lands on less warning, so its rain has to be read as it starts (#170). Now and then one lands right
## beside you, and the squares you would step to are wet from a drop of its own until the last moment before it splashes.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const CROSS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const WARN_MS := 820.0
const BOSS_WARN_MS := 700.0
const HIT_MS := 260.0
const EVERY_MS := 330.0
const SPLASH_EVERY_MS := 1700.0 # from one splash beside you to the next
const SPLASH_GAP_MS := Vector2(50.0, 100.0) # how long before it lands the squares to step to clear


static func begin(run, _rng: Rng) -> void:
	run.mem = {"splash": run.t0 + 1000.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t >= run.mem.splash:
		run.mem.splash = t + Kit.ms(run, SPLASH_EVERY_MS, 600.0) * (0.8 + 0.5 * rng.real())
		_splash(run, t, rng)
	if t < run.next_t:
		return
	run.next_t = t + EVERY_MS / (run.intensity * run.pace)
	var aimed := rng.chance(0.4)
	var c: int = run.soul.x if aimed else rng.int_range(0, Dodge.COLS - 1)
	var r: int = run.soul.y if aimed else rng.int_range(0, Dodge.ROWS - 1)
	var cells := []
	for d in CROSS:
		if Dodge.in_box(c + d.x, r + d.y):
			cells.append(Dodge.index(c + d.x, r + d.y))
	run.add_hazard(t, cells, BOSS_WARN_MS if run.boss else WARN_MS, HIT_MS, "goo", {"at": Dodge.index(c, r)})


## A cross that lands with you on one of its arms, and the squares round you it leaves dry lit until just before it comes.
static func _splash(run, t: float, rng: Rng) -> void:
	var d: Vector2i = rng.pick(Kit.DIRS)
	var c: Vector2i = run.soul + d
	if not Dodge.in_box(c.x, c.y):
		c = run.soul - d
	var cells := []
	for o in CROSS:
		if Dodge.in_box(c.x + o.x, c.y + o.y):
			cells.append(Dodge.index(c.x + o.x, c.y + o.y))
	var gap := Kit.squeeze_gap(run, SPLASH_GAP_MS.x + (SPLASH_GAP_MS.y - SPLASH_GAP_MS.x) * rng.real())
	Kit.squeeze(run, t, Kit.squeeze_at(t, gap), cells, HIT_MS, "goo", gap, 160.0, {"at": Dodge.index(c.x, c.y)})
