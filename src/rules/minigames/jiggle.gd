## Jiggle (the slime's third): it wobbles from side to side on a beat and each wobble slams four columns, the left four or the
## right four, so the middle column is never safe. The next wobble shows a beat ahead; it mostly goes the other way, now and then
## the same way twice. After a few it turns and wobbles up and down instead.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 620.0
const AHEAD := 2 # beats of warning
const EVERY := 2 # a wobble every this many beats (every beat when fierce)
const FIERCE := 1.3
const TURN_AFTER := 4 # wobbles before it turns the other way
const SAME_CHANCE := 0.25
const HIT_MS := 260.0


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0, "side": rng.int_range(0, 1), "rows": false, "count": 0}


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var beat := maxf(BEAT_MS / sqrt(Kit.speed(run)), 380.0)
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
