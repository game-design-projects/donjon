## Searchlight (the lookout's second): a pool of light, three squares by three, wanders the box, edging toward you. It is only
## light: step in and out of it as you like. But if it settles on you, the lookout has found you, and bolts come down your row
## and your column both. Keep out of the light, or be gone from your square before the bolts land.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const MOVE_MS := 1000.0 # how long the light rests on a spot
const SHOWS_MS := 720.0 # a spot shows this long before the light gets there
const SEEN_MS := 100.0 # in the light this long and you are found
const BOLT_WARN_MS := 480.0
const BOLT_HIT_MS := 220.0
const BOLT_GAP_MS := 350.0 # the column comes down this long after the row
const QUIET_MS := 1000.0 # after it finds you the light finds no one for this long
const CHASE := 0.9 # how often a move is a step toward you


static func begin(run, rng: Rng) -> void:
	var at := Vector2i(clampi(run.soul.x + rng.int_range(-2, 2), 1, Dodge.COLS - 2), clampi(run.soul.y + rng.int_range(-2, 2), 1, Dodge.ROWS - 2))
	run.mem = {"at": at, "due": run.t0 + Kit.warn(run, SHOWS_MS, 3), "lit": [], "quiet": 0.0} # lit: {at, from, to, found}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	var warn := Kit.warn(run, SHOWS_MS, 3)
	var rest := Kit.ms(run, MOVE_MS, 560.0)
	while m.due - warn <= t:
		var at: Vector2i = m.at
		var before: int = run.hazards.size()
		Kit.land(run, t, m.due, Kit.square(at, 1), rest, "sight", {"at": Dodge.index(at.x, at.y), "demo": true})
		m.lit.append({"at": at, "from": m.due, "to": m.due + rest, "found": false, "h": run.hazards.back() if run.hazards.size() > before else null})
		m.due += rest
		var next := at
		if rng.chance(CHASE):
			next = Kit.toward(at, Vector2i(clampi(run.soul.x, 1, Dodge.COLS - 2), clampi(run.soul.y, 1, Dodge.ROWS - 2)))
		else:
			next = at + Kit.DIRS[rng.int_range(0, 3)]
		m.at = Vector2i(clampi(next.x, 1, Dodge.COLS - 2), clampi(next.y, 1, Dodge.ROWS - 2))
	var keep := []
	for l in m.lit:
		if t >= l.to:
			continue
		keep.append(l)
		if l.found or t < l.from + SEEN_MS or t < m.quiet or Kit.reach(run.soul, l.at) > 1:
			continue
		l.found = true
		m.quiet = t + Kit.ms(run, QUIET_MS, 800.0) # it has found you: a bolt down your row and your column
		var bolt := Kit.warn(run, BOLT_WARN_MS, 1)
		var at := Dodge.index(run.soul.x, run.soul.y)
		var gap := Kit.ms(run, BOLT_GAP_MS, 240.0)
		Kit.land(run, t, t + bolt, Dodge.row_cells(run.soul.y), BOLT_HIT_MS, "bolt", {"at": at, "mark": "eye", "mark_warn": true})
		Kit.land(run, t, t + bolt + gap, Dodge.col_cells(run.soul.x), BOLT_HIT_MS, "bolt", {"at": at, "mark": "eye", "mark_warn": true})
		for o in m.lit: # the light goes out, and comes back once the bolts have come down
			if o.h != null:
				o.h.end = minf(o.h.end, t)
		m.due = t + bolt + gap + Kit.warn(run, SHOWS_MS, 3) * 0.5 # the next light shows as the column comes down
		m.lit = []
		print_verbose("searchlight: found you at %s, bolts in %.0f ms" % [run.soul, bolt])
		break
	if not m.lit.is_empty():
		m.lit = keep
