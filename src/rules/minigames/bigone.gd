## The big one (the sapper's trump): one huge bomb is set down in the middle and counts down; its blast reaches every square
## within four steps of it, so only the far corners are safe. The count is long enough to run there. When it presses, a second
## bomb is set down while the first still ticks, and the corners that are safe from both are fewer.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const FUSE_MS := 1350.0
const HIT_MS := 360.0
const REACH := 4 # Manhattan: the blast takes every square this close
const EVERY_MS := 600.0 # after one blows, before the next is set down
const FIERCE := 9.0
const MOST_STEPS := 5
const SHOWS_AHEAD_MS := 150.0 # the splinters are aimed this long before the blast lands
const AFTER_MS := 160.0 # and land this long after it has
const SPLINTER_MS := 200.0
const EVERY_AFTER := 1 # 1: the next waits for the last to blow
const EVERY_LEAST_MS := 300.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "stings": [], "n": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	_shrapnel(run, t)
	if t < run.mem.next:
		return
	var spots := _spots(run)
	if spots.is_empty():
		run.mem.next = t + 300.0
		return
	var bombs := 2 if Kit.speed(run) >= FIERCE else 1
	var last := t
	var taken := [] # what the bombs still ticking will take
	for h in run.hazards:
		if h.kind == "blast" and h.hit > t:
			taken = _union(taken, h.cells.keys())
	var placed := 0
	for n in bombs:
		var pick: Dictionary = rng.pick(spots)
		var lit: Array = pick.lit
		var steps: int = pick.steps
		for tries in 6:
			pick = rng.pick(spots)
			lit = _union(taken, pick.lit)
			steps = Dodge.steps_to_clear(run.soul, lit, run.blocked)
			if steps >= 0 and steps <= MOST_STEPS and lit.size() < 38:
				break
			steps = -1
		if steps < 0:
			break
		placed += 1
		var fuse := Kit.warn(run, FUSE_MS, steps) + n * 450.0
		var at: Vector2i = pick.at
		var before: int = run.hazards.size()
		var inner := []
		var rim := [] # the blast's last ring, which shows only a moment before: stand a step beyond the bomb's reach, not on the edge of it
		for k in pick.lit:
			if absi(k % Dodge.COLS - at.x) + absi(k / Dodge.COLS - at.y) >= REACH:
				rim.append(k)
			else:
				inner.append(k)
		Kit.land(run, t, t + fuse, rim, HIT_MS, "blast")
		Kit.land(run, t, t + fuse, inner, HIT_MS, "blast", {"at": Dodge.index(at.x, at.y), "mark": "bomb", "mark_warn": true})
		if run.hazards.size() > before:
			var h: Dictionary = run.hazards.back()
			h["beat"] = (h.hit - h.warn) / 3.0
		taken = lit
		run.mem.stings.append({"due": t + fuse - SHOWS_AHEAD_MS, "hit": t + fuse + HIT_MS + AFTER_MS})
		last = maxf(last, t + fuse + HIT_MS)
		print_verbose("bigone: a bomb on %s, %d squares, %d steps to the corner, fuse %.0f ms" % [at, pick.lit.size(), steps, fuse])
	run.mem.next = (last if EVERY_AFTER == 1 else t) + Kit.ms(run, EVERY_MS, EVERY_LEAST_MS)


## The splinters of a blast: as it lands, the row (or the column, the next time) you stand in is struck, a moment after, so the
## corner you ran to has one safe square beside it.
static func _shrapnel(run, t: float) -> void:
	var left := []
	for q in run.mem.stings:
		if t < q.due:
			left.append(q)
			continue
		var rows: bool = int(run.mem.n) % 2 == 0
		run.mem.n += 1
		var cells := Dodge.row_cells(run.soul.y) if rows else Dodge.col_cells(run.soul.x)
		Kit.land(run, t, maxf(q.hit, t + Kit.warn(run, 0.0, 1)), cells, SPLINTER_MS, "bolt")
	run.mem.stings = left


## Where a big bomb may go: near the middle, with a corner you can reach in a few steps.
static func _spots(run) -> Array:
	var out := []
	for y in range(2, 5):
		for x in range(2, 5):
			var at := Vector2i(x, y)
			var lit := []
			for c in Dodge.COLS * Dodge.ROWS:
				if absi(c % Dodge.COLS - x) + absi(c / Dodge.COLS - y) <= REACH and not run.blocked.has(c):
					lit.append(c)
			var steps := Dodge.steps_to_clear(run.soul, lit, run.blocked)
			if steps >= 2 and steps <= MOST_STEPS - 1:
				out.append({"at": at, "lit": lit, "steps": steps})
	if out.is_empty():
		for y in range(2, 5):
			for x in range(2, 5):
				var lit2 := []
				for c in Dodge.COLS * Dodge.ROWS:
					if absi(c % Dodge.COLS - x) + absi(c / Dodge.COLS - y) <= REACH:
						lit2.append(c)
				var s := Dodge.steps_to_clear(run.soul, lit2, run.blocked)
				if s >= 0 and s <= MOST_STEPS:
					out.append({"at": Vector2i(x, y), "lit": lit2, "steps": s})
	return out


static func _union(a: Array, b: Array) -> Array:
	var seen := {}
	for k in a:
		seen[k] = true
	for k in b:
		seen[k] = true
	return seen.keys()
