## Riptide (the tide's second): a current shoves you a square toward the surf every beat, and the surf (the edge it is flowing to,
## drawn with arrows) breaks on a rhythm. Every other beat a drop is aimed at the square the current will take you to next, so
## standing and drifting, or only walking against it, lands you in it: step across the current, or hold your ground a beat early.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 780.0
const DROP_BEATS := 1.25 # from a push to the drop it aims at where the next push takes you
const DROP_HIT_MS := 240.0
const SURF_BEATS := 2.6 # from a beat to the surf it plans: two pushes on and a little after
const SURF_EVERY := 3 # pushes
const SURF_HIT_MS := 240.0


static func begin(run, rng: Rng) -> void:
	var d: Vector2i = rng.pick(Kit.DIRS)
	run.mem = {"dir": d}
	for k in _edge(d): # the arrows along the edge the current runs to: the surf, always there
		run.add_hazard(run.t0, [], 100000.0, 1000.0, "current", {"at": k, "mark": "arrow", "mark_warn": true, "dir": d})
	print_verbose("riptide: the current runs %s" % d)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var beat := Kit.ms(run, BEAT_MS, 500.0)
	var d: Vector2i = run.mem.dir
	var b := floori((t - run.t0) / beat)
	if b <= run.beat:
		return
	run.beat = b
	run.pulse = t
	events.append({"type": "beat"})
	events.append({"type": "sound", "name": "tick"})
	var to: Vector2i = run.soul + d
	if b >= 1 and Dodge.in_box(to.x, to.y) and not run.blocked.has(Dodge.index(to.x, to.y)):
		run.soul = to
	var aim: Vector2i = run.soul + d # a drop aimed at where the next push takes you
	if not Dodge.in_box(aim.x, aim.y):
		aim = run.soul # at the edge there is nowhere to be taken: it falls on you
	if b % 2 == 0:
		var k := Dodge.index(aim.x, aim.y)
		Kit.land(run, t, t + beat * DROP_BEATS, [k], DROP_HIT_MS, "goo", {"at": k})
	if (b + 2) % SURF_EVERY == 0: # the surf breaks on the edge a moment after a push has brought you to it
		for k in _edge(d):
			Kit.land(run, t, t + beat * (SURF_BEATS), [k], SURF_HIT_MS, "wave", {"line": true, "dir": d})


## The squares along the edge the current runs toward.
static func _edge(d: Vector2i) -> Array:
	var out := []
	for i in 7:
		if d.x != 0:
			out.append(Dodge.index(Dodge.COLS - 1 if d.x > 0 else 0, i))
		else:
			out.append(Dodge.index(i, Dodge.ROWS - 1 if d.y > 0 else 0))
	return out
