## Strike (the adder's third): the adder slithers toward you until it is lined up, rears and coils, and the three squares it
## will strike show where it is pointing. Then it strikes, slithers on from where the strike ended, and coils again. Step
## sideways out of the line as it coils.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const SLITHER_MS := 250.0 # a square
const SLITHER_LEAST_MS := 200.0
const COIL_MS := 600.0 # from rearing to the strike
const HIT_MS := 260.0
const REACH := 3 # squares the strike covers
const MOST_SLITHER := 5
const MUST_SLITHER := 2 # it slithers at least this far between strikes


static func begin(run, rng: Rng) -> void:
	var edge := []
	for c in Dodge.COLS:
		for r in Dodge.ROWS:
			if (c == 0 or r == 0 or c == Dodge.COLS - 1 or r == Dodge.ROWS - 1) and Kit.reach(Vector2i(c, r), run.soul) >= 3:
				edge.append(Vector2i(c, r))
	run.mem = {"at": rng.pick(edge), "next": run.t0 + 150.0 + rng.int_range(0, 400), "slid": 0, "must": 0}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	if t < m.next:
		return
	var step := Kit.ms(run, SLITHER_MS, SLITHER_LEAST_MS)
	var at: Vector2i = m.at
	var d: Vector2i = run.soul - at
	var aligned := d.x == 0 or d.y == 0
	if m.must > 0 or (m.slid < MOST_SLITHER and not (aligned and absi(d.x) + absi(d.y) <= REACH)):
		# slither: shrink the smaller gap first, so it lines up with you, then close in
		var to := at
		if d.x != 0 and d.y != 0:
			to = at + (Vector2i(signi(d.x), 0) if absi(d.x) < absi(d.y) else Vector2i(0, signi(d.y)))
		else:
			to = Kit.toward(at, run.soul)
		if to != run.soul:
			m.at = to
			m.slid += 1
			m.must = maxi(0, m.must - 1)
			Kit.land(run, t, t, [], step, "mark", {"at": Dodge.index(to.x, to.y), "mark": "head", "dir": to - at, "mark_warn": true})
			m.next = t + step
			return
	m.slid = 0
	m.must = MUST_SLITHER
	var dir := Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	if dir == Vector2i.ZERO:
		dir = Vector2i(1, 0) if at.x < Dodge.COLS - 1 else Vector2i(-1, 0)
	var line := []
	for i in range(0 if at == run.soul else 1, REACH + (0 if at == run.soul else 1)): # (on your square, it strikes from it)
		line.append(at + dir * i)
	var cells := Kit.cells_of(line)
	var warn := Kit.warn(run, COIL_MS, 1)
	if cells.is_empty():
		m.next = t + step
		return
	Kit.land(run, t, t + warn, cells, HIT_MS, "venom", {"at": Dodge.index(at.x, at.y), "mark": "head", "dir": dir, "mark_warn": true})
	for p in line: # it slithers on from where the strike ended
		if Dodge.in_box(p.x, p.y):
			m.at = p
	m.next = t + warn + HIT_MS
