## Yo-yo (the gumdrop's third): it shoots down your row or your column from one end to the other, waits there a moment, and comes
## back the same way. The lane stays lit until it is home, so step out and stay out. When fierce a second one goes down the
## other line at once.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_MS := 820.0 # the lane shows this long before it leaves the hand
const STEP_MS := 55.0 # a square
const DWELL_MS := 420.0 # at the far end
const EVERY_MS := 2300.0 # from one throw to the next
const FIERCE := 1.35
const GAP_MS := Vector2(40.0, 100.0) # how long before it reaches you the squares beside your lane clear (Kit.hold)


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0 + 400.0 * rng.real(), "rows": rng.chance(0.5)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	run.mem.next = t + Kit.ms(run, EVERY_MS, 1250.0)
	var lead := Kit.warn(run, LEAD_MS, 2)
	_throw(run, t, lead, run.mem.rows, rng)
	if Kit.speed(run) >= FIERCE:
		_throw(run, t, lead + 160.0, not run.mem.rows, rng)
	run.mem.rows = not run.mem.rows


## One yo-yo down the soul's row (or column), from the end `rng` picks: every square of the lane hurts as it goes out and as it
## comes back, and the lane shows from now until it is home.
static func _throw(run, t: float, lead: float, rows: bool, rng: Rng) -> void:
	var step := Kit.ms(run, STEP_MS, 60.0)
	var dwell := Kit.ms(run, DWELL_MS, 260.0)
	var n := Dodge.COLS if rows else Dodge.ROWS
	var forward := rng.chance(0.5)
	var lane := []
	for i in n:
		var j := i if forward else n - 1 - i
		lane.append(Vector2i(j, run.soul.y) if rows else Vector2i(run.soul.x, j))
	var dir := Vector2i(1 if forward else -1, 0) if rows else Vector2i(0, 1 if forward else -1)
	var back_start := t + lead + n * step + dwell
	var cells := []
	for i in n:
		cells.append(Dodge.index(lane[i].x, lane[i].y))
	var here := cells.find(Dodge.index(run.soul.x, run.soul.y))
	if here >= 0:
		var gap := Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real())
		Kit.hold(run, t, cells, t + lead + here * step - gap, "yoyo", 160.0)
	for i in n:
		var k := Dodge.index(lane[i].x, lane[i].y)
		Kit.land(run, t, t + lead + i * step, [k], step * 1.5, "yoyo", {"at": k, "mark": "ball"})
		Kit.land(run, t, back_start + (n - 1 - i) * step, [k], step * 1.5, "yoyo", {"at": k, "mark": "ball", "dir": -dir})
