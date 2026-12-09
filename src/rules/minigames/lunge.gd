## Lunge (the bandit's second): the bandit stands at the edge of the box, lined up with you, and dashes straight across to the
## other side; then it turns there and lines up again from where it stopped. Its line shows while it crouches, and the dash
## sweeps across it fast, so get out of the line, not ahead of the dash. Now and then it takes a side wall instead.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const CROUCH_MS := 900.0 # how long its line shows before it goes
const DASH_MS := 100.0 # a square of the dash
const REST_MS := 380.0 # at the far side, before it lines up again
const TURN_CHANCE := 0.3 # that it takes a wall at right angles to the last
const HIT_MS := 160.0


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0, "rows": rng.chance(0.5), "from_low": rng.chance(0.5)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	if rng.chance(TURN_CHANCE):
		run.mem.rows = not run.mem.rows
		run.mem.from_low = rng.chance(0.5)
	var rows: bool = run.mem.rows
	var n := Dodge.COLS if rows else Dodge.ROWS
	var dir := Vector2i(1, 0) if rows else Vector2i(0, 1)
	if not run.mem.from_low:
		dir = -dir
	var start := Vector2i(0 if dir.x > 0 else Dodge.COLS - 1, run.soul.y) if rows else Vector2i(run.soul.x, 0 if dir.y > 0 else Dodge.ROWS - 1)
	var crouch := Kit.warn(run, CROUCH_MS, 1)
	var dash := Kit.ms(run, DASH_MS, 30.0)
	for i in n:
		var c := start + dir * i
		var k := Dodge.index(c.x, c.y)
		var extra := {"at": k, "mark": "arrow", "dir": dir}
		if i == 0:
			extra.mark_warn = true # the bandit, crouched where it will set off from
		Kit.land(run, t, t + crouch + i * dash, [k], HIT_MS, "bolt", extra)
	run.mem.from_low = not run.mem.from_low # it ends at the other side, and sets off back from there
	run.mem.next = t + crouch + n * dash + Kit.ms(run, REST_MS, 220.0) * (0.6 + 0.9 * rng.real())
