## Sniper (the lookout's trump): a crosshair creeps toward you a square at a time and then stops. When it stops, it fires:
## the square it is on and one each side of it along the way it came. It stopped where you were a moment ago, so move on as it locks. After a while a
## second crosshair joins the first.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 340.0 # a square of its creep
const LOCK_WARN_MS := 460.0
const HIT_MS := 280.0
const REST_MS := 150.0 # after it fires, before it creeps again
const MOST_STEPS := 4
const SECOND_AT_MS := 1400.0 # the second crosshair joins this long in
const FIERCE := 1.3


static func begin(run, rng: Rng) -> void:
	run.mem = {"snipers": [_new(run, rng, run.t0 + 150.0)], "second": run.t0 + SECOND_AT_MS / maxf(0.6, Kit.speed(run))}
	if Kit.speed(run) >= FIERCE:
		run.mem.second = run.t0 + 600.0


static func _new(run, rng: Rng, due: float) -> Dictionary:
	var edge := []
	for c in Dodge.COLS:
		for r in Dodge.ROWS:
			if (c == 0 or r == 0 or c == Dodge.COLS - 1 or r == Dodge.ROWS - 1) and Kit.reach(Vector2i(c, r), run.soul) >= 3:
				edge.append(Vector2i(c, r))
	return {"at": rng.pick(edge), "due": due, "dir": Vector2i(1, 0), "steps": 0, "goal": rng.int_range(2, MOST_STEPS)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	if m.second >= 0.0 and t >= m.second:
		m.snipers.append(_new(run, rng, t + 100.0))
		m.second = -1.0
	var step := Kit.ms(run, STEP_MS, 230.0)
	for s in m.snipers:
		if t < s.due:
			continue
		var at: Vector2i = s.at
		if s.steps < s.goal and at != run.soul:
			var to := Kit.toward(at, run.soul)
			s.dir = to - at
			s.at = to
			s.steps += 1
			Kit.land(run, t, t, [], step, "mark", {"at": Dodge.index(to.x, to.y), "mark": "crosshair", "mark_warn": true})
			s.due = t + step
			continue
		var warn := Kit.warn(run, LOCK_WARN_MS, 1)
		var cells := Kit.cells_of([at + s.dir, at, at - s.dir])
		var clash := false
		for k in cells:
			clash = clash or Kit.busy(run, k, t + warn - 300.0, t + warn + HIT_MS + 300.0)
		if clash:
			s.due = t + 120.0 # another one is landing there: it waits
			continue
		Kit.land(run, t, t + warn, cells, HIT_MS, "bolt", {"at": Dodge.index(at.x, at.y), "mark": "crosshair", "mark_warn": true})
		s.steps = 0
		s.goal = rng.int_range(2, MOST_STEPS)
		s.due = t + warn + HIT_MS + Kit.ms(run, REST_MS, 200.0)
