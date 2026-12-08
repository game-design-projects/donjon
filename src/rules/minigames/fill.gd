## Fill (the spitter's game, docs/MONSTER_GAMES.md): the spitter's spout spits a steady stream down one lane, and you hold a jar
## under it along the foot of the box (left and right move you). The jar fills while it is under the stream and has a line on
## its side: step out from under it at the line, not before it (the jar is emptied, nothing gained) and not over it (it spills:
## a hit). Pulled away at the line: something done right; the spout then moves to another lane and you follow it. A higher level
## fills quicker, and the line is hit within a narrower margin.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ROW := 6
const FILL_MS := [2300.0, 2100.0, 1900.0, 1700.0, 1500.0] # a whole jar, by level, divided by tempo()
const LINE := [[0.5, 0.8], [0.5, 0.82], [0.45, 0.85], [0.45, 0.85], [0.4, 0.85]] # where the line may stand, by level
const MARGIN := [0.22, 0.19, 0.16, 0.14, 0.12] # how far over the line the jar may go before it spills, by level (of a jar)
const MOVE_MS := 900.0 # the spout going to its next lane: no stream
const SPILL_MS := 450.0


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.free = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, ROW)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "col": 3, "from": 3, "to": 3, "level": 0.0, "line": 0.6, "last": run.t0, "moving_until": run.t0 + 400.0,
		"spilled_at": -1e9, "done_at": -1e9, "short_at": -1e9, "moved_at": run.t0, "owed": false}
	_relocate(run, run.t0, 400.0)


static func fill_ms(run) -> float:
	return FILL_MS[run.level - 1] / run.tempo()


## The spout goes to another lane, two to four away; the jar starts empty and a new line is drawn.
static func _relocate(run, t: float, after := MOVE_MS) -> void:
	var mem: Dictionary = run.mem
	var options := []
	for c in 7:
		if absi(c - int(mem.col)) >= 2 and absi(c - int(mem.col)) <= 4:
			options.append(c)
	mem.from = mem.col
	mem.to = mem.rng.pick(options)
	mem.moved_at = t
	mem.moving_until = t + after
	var range_l: Array = LINE[run.level - 1]
	mem.line = range_l[0] + mem.rng.real() * (range_l[1] - range_l[0])
	mem.level = 0.0
	mem.last = t


static func flowing(mem: Dictionary, t: float) -> bool:
	return t >= float(mem.moving_until)


## The jar takes what the stream has given since the last look; over the line by more than the margin, it spills.
static func _advance(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var dt: float = t - float(mem.last)
	mem.last = t
	if not flowing(mem, t):
		return
	if mem.col != mem.to:
		mem.col = mem.to # the spout has arrived
	if run.soul.x == mem.col:
		mem.level = float(mem.level) + dt / fill_ms(run)
		if mem.level >= float(mem.line) + MARGIN[run.level - 1]:
			mem.spilled_at = t
			mem.owed = true
			_relocate(run, t)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	_advance(run, t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if d.x == 0 or not mem.has("col"):
		return true
	_advance(run, t)
	var was: int = run.soul.x
	run.move(d.x, 0, t)
	if was == mem.col and run.soul.x != was and flowing(mem, t) and float(mem.level) > 0.0:
		if float(mem.level) >= float(mem.line):
			mem.done_at = t
			run.win(null, 2, "good")
		else:
			mem.short_at = t # pulled away too soon: the jar is emptied
			run.tell({"type": "sound", "name": "bump"})
		mem.level = 0.0
		if float(mem.done_at) == t:
			_relocate(run, t)
	return true
