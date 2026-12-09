## Orders (the captain's third): an arrow shows on a square beside you, and on the beat every square but that one fires. Do as the
## arrow says, one step, before the beat; do anything else and the whole box takes you. A beat's rest, and another order.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const WARN_MS := 900.0
const QUICK := 0.72 # every other order comes quicker
const HIT_MS := 250.0
const REST_MS := 480.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "n": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var options := []
	for d in Kit.DIRS:
		var c: Vector2i = run.soul + d
		if Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y)):
			options.append(d)
	var d: Vector2i = rng.pick(options)
	var to: Vector2i = run.soul + d
	var safe := Dodge.index(to.x, to.y)
	var cells := []
	for k in Dodge.COLS * Dodge.ROWS:
		if k != safe:
			cells.append(k)
	run.mem.n += 1
	var warn := Kit.warn(run, WARN_MS * (QUICK if run.mem.n % 2 == 0 else 1.0), 1)
	Kit.land(run, t, t + warn, cells, HIT_MS, "bolt", {"at": safe, "mark": "arrow", "mark_warn": true, "dir": d})
	run.mem.next = t + warn + HIT_MS + Kit.ms(run, REST_MS, 300.0)
