## Ping-pong (the splitter's third): its two halves bounce, one back and forth along a row and one up and down a column, a square
## at a time, each leaving a short tail. A lane shows its next few squares; at each end the half turns back, and now and then
## the lane moves over to where you stand, so keep an eye on where both are heading.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before it lands (Kit.squeeze_gap: shorter the faster it runs)
const SQUEEZE_MS := 200.0
const STEP_MS := 250.0 # a square
const TAIL := 2.0 # steps a square stays lit
const SHOWS := 3.0 # steps ahead a square shows
const SHOWS_MIN_MS := 380.0
const CREATE_AHEAD_MS := 400.0 # squares are made this much before they show, so what lands beside them is known when they are drawn
const AIM := 0.5 # how often a lane that has turned moves to your line


static func begin(run, rng: Rng) -> void:
	var due: float = run.t0 + Kit.warn(run, 600.0, 1)
	run.mem = {"lanes": [
		{"rows": true, "line": run.soul.y, "pos": 0, "dir": 1, "due": due},
		{"rows": false, "line": run.soul.x, "pos": Dodge.ROWS - 1, "dir": -1, "due": due + 0.5 * Kit.ms(run, STEP_MS, 150.0)},
	]}
	print_verbose("pingpong: lanes row %d and column %d" % [run.soul.y, run.soul.x])


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var step := Kit.ms(run, STEP_MS, 140.0)
	var shows := maxf(SHOWS * step, Kit.warn(run, 0.0, 2))
	for lane in run.mem.lanes:
		while lane.due - shows - CREATE_AHEAD_MS <= t:
			var n := Dodge.COLS if lane.rows else Dodge.ROWS
			var c := Vector2i(lane.pos, lane.line) if lane.rows else Vector2i(lane.line, lane.pos)
			var k := Dodge.index(c.x, c.y)
			var dir := Vector2i(lane.dir, 0) if lane.rows else Vector2i(0, lane.dir)
			Kit.land(run, t, lane.due, [k], step * TAIL, "goo", {"at": k, "mark": "ball", "dir": dir, "shows": shows})
			if Kit.speed(run) >= HOT:
				Kit.hold(run, t, [k], lane.due - Kit.squeeze_gap(run, SQUEEZE_MS), "goo", 100.0)
			lane.due += step
			var nxt: int = lane.pos + lane.dir
			if nxt < 0 or nxt >= n:
				lane.dir = -lane.dir
				nxt = lane.pos + lane.dir
				if rng.chance(AIM):
					var aim: int = run.soul.y if lane.rows else run.soul.x
					lane.line = clampi(aim + rng.int_range(-1, 1), 0, (Dodge.ROWS if lane.rows else Dodge.COLS) - 1)
			lane.pos = nxt
