## Jiggle (the slime's third): it wobbles from side to side on a beat and each wobble slams four columns, the left four or the
## right four, so the middle column is never safe. The next wobble shows a beat ahead; it mostly goes the other way, now and then
## the same way twice. After a few it turns and wobbles up and down instead. Every wobble is a beat after the last, and each
## now and then flings a drop at you, the squares you would step to wet until the last moment before it lands.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 440.0
const AHEAD := 1 # beats of warning
const EVERY := 1 # a wobble every this many beats (every beat when fierce)
const FIERCE := 1.3
const TURN_AFTER := 4 # wobbles before it turns the other way
const SAME_CHANCE := 0.25
const HIT_MS := 200.0
const DROP_EVERY_MS := 1900.0
const DROP_GAP_MS := Vector2(30.0, 85.0)
const DROP_HIT_MS := 240.0


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0, "side": rng.int_range(0, 1), "rows": false, "count": 0, "drop": run.t0 + 1000.0}


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var beat := maxf(BEAT_MS / sqrt(Kit.speed(run)), 300.0)
	if t >= run.mem.drop:
		run.mem.drop = t + Kit.ms(run, DROP_EVERY_MS, 700.0) * (0.8 + 0.5 * rng.real())
		_drop(run, t, rng)
	if t < run.mem.next:
		return
	var every := 1 if Kit.speed(run) >= FIERCE else EVERY
	run.mem.next = t + beat * every
	run.pulse = t
	events.append({"type": "beat"})
	events.append({"type": "sound", "name": "tick"})
	if run.mem.count > 0 and run.mem.count % TURN_AFTER == 0:
		run.mem.rows = not run.mem.rows
	run.mem.count += 1
	if not rng.chance(SAME_CHANCE):
		run.mem.side = 1 - run.mem.side
	var lines: Array = range(0, 4) if run.mem.side == 0 else range(3, 7)
	var cells := []
	for i in lines:
		cells.append_array(Dodge.row_cells(i) if run.mem.rows else Dodge.col_cells(i))
	Kit.land(run, t, t + maxf(beat * AHEAD, Kit.warn(run, 0.0, 3)), cells, HIT_MS, "stomp", {"beat_hit": true})


## A drop on your square and the one beside it, along the way the wobble goes.
static func _drop(run, t: float, rng: Rng) -> void:
	var dir: Vector2i = Vector2i(0, 1) if run.mem.rows else Vector2i(1, 0)
	var cells := Kit.cells_of([run.soul, run.soul + dir])
	var gap := Kit.squeeze_gap(run, DROP_GAP_MS.x + (DROP_GAP_MS.y - DROP_GAP_MS.x) * rng.real())
	Kit.squeeze(run, t, Kit.squeeze_at(t, gap), cells, DROP_HIT_MS, "goo", gap, 160.0, {"at": Dodge.index(run.soul.x, run.soul.y), "mark": "ball"})
