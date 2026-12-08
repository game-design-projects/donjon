## Lantern hunt (the snake's trump, docs/MONSTER_GAMES.md): the box is dark but for the little light of your lantern, which
## shows the squares near you. Eggs lie somewhere in the dark; walk onto one to take it (something done right). Squares your
## light has passed over stay faintly marked, so you can tell where you have looked. The oil lasts only so long from one egg to
## the next: run dry and the lantern gutters, and something in the dark bites (a hit). Time up with fewer found than asked: a hit.
## All found, another clutch lies further off. A higher level hides more eggs and gives you less oil: the light is smaller, and from level 4 it shrinks as it burns.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const EGGS := [2, 3, 3, 4, 4]
const LIGHT := [1.6, 1.6, 1.3, 1.3, 1.3] # how far it reaches, in squares, by level
const SHRINK_FROM := 4
const SHRINK_TO := 0.9 # at the end of a level 4 or 5 hunt the light reaches this far
const OIL_MS := [4200.0, 4000.0, 3800.0, 3600.0, 3400.0] # the lantern's oil lasts this long from one egg to the next, by level, divided by tempo()
const OIL_LEAST_MS := 2600.0


static func begin(run, rng: Rng) -> void:
	run.hearts = false
	run.needs = EGGS[run.level - 1]
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 3)
	run.mem = {"eggs": [], "seen": {}, "took": [], "charged": false, "rng": Rng.new(rng.int_range(1, 1 << 30)), "oil_from": run.t0, "out_at": -1e9}
	_clutch(run, EGGS[run.level - 1])
	_look(run, run.t0)


## `n` eggs in the dark, three squares or more from you, and the marks of where you have looked wiped.
static func _clutch(run, n: int) -> void:
	var mem: Dictionary = run.mem
	mem.seen = {}
	var tries := 0
	while mem.eggs.size() < n and tries < 200:
		tries += 1
		var e := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if not mem.eggs.has(e) and absi(e.x - run.soul.x) + absi(e.y - run.soul.y) >= 3:
			mem.eggs.append(e)


## How far the light reaches at `t`.
static func light(run, t: float) -> float:
	var r: float = LIGHT[run.level - 1]
	if run.level >= SHRINK_FROM:
		r = lerpf(r, SHRINK_TO, clampf((t - run.t0) / maxf(1.0, run.end_t - run.t0), 0.0, 1.0))
	return r


static func oil_ms(run) -> float:
	return maxf(OIL_LEAST_MS, OIL_MS[run.level - 1] / run.tempo())


static func lit(run, c: Vector2i, t: float) -> bool:
	return Vector2(c - run.soul).length() <= light(run, t) + 0.01


static func _look(run, t: float) -> void:
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Vector2i(k % Dodge.COLS, k / Dodge.COLS)
		if lit(run, c, t):
			run.mem.seen[k] = true


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	_look(run, t)
	if mem.eggs.has(run.soul):
		mem.eggs.erase(run.soul)
		mem.took.append([run.soul, t])
		mem.oil_from = t
		run.win(events, 3, "good")
		if mem.eggs.is_empty():
			_clutch(run, 2) # all found: another clutch, further off in the dark
	if t - float(mem.oil_from) >= oil_ms(run):
		mem.oil_from = t # the lantern gutters out: in the dark the snake's sister bites (a hit), and it is filled again
		mem.out_at = t
		run.hurt(t, events)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.hurt(t, events)
