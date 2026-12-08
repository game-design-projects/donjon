## Balloon (a mini-game, docs/MONSTER_GAMES.md): a balloon on a string, and a ring round it. Up pumps it a size bigger; down cashes
## it in. Cashed in past the ring it pays, one done right and one more for each size beyond it (a bigger balloon, a bigger prize);
## cashed in short of the ring it pays nothing. It pops somewhere above the ring, and where you never know: a pop is a hit. Four
## balloons make a go. A higher level has the ring higher and the pop nearer above it.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const BALLOONS := 4 # a go
const LINE := [2, 3, 3, 4, 4] # the ring: the size from which a cash-in pays, by level
const SPREAD := [6, 5, 5, 4, 4] # how many sizes above the ring it may pop at, by level
const MOST := 10 # the biggest a balloon gets
const EVERY := 4 # things done right for each star: a balloon pays several
const AFTER_MS := 700.0 # the balloon floats off, or the pieces fall, this long before the next
const MISSES := 3


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "size": 0, "pop": 0, "phase": "live", "ended_at": -1e9, "end": "", "end_size": 0,
		"done": 0, "pumped_at": -1e9, "paid": 0}
	_tie(run, run.t0)


static func line(run) -> int:
	return LINE[run.level - 1]


## A new balloon, flat, with its pop somewhere above the ring.
static func _tie(run, t: float) -> void:
	var mem: Dictionary = run.mem
	mem.size = 0
	mem.pop = line(run) + 1 + mem.rng.int_range(0, SPREAD[run.level - 1] - 1)
	mem.phase = "live"
	print_verbose("balloon: level %d, ring at %d, pops at %d" % [run.level, line(run), mem.pop])


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	if mem.phase == "gone" and t - float(mem.ended_at) >= AFTER_MS:
		if mem.done >= BALLOONS:
			run.finish(t, 200.0)
			mem.phase = "over"
		else:
			_tie(run, t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("size") or mem.phase != "live" or d.x != 0:
		return true
	if d.y < 0:
		mem.size += 1
		mem.pumped_at = t
		run.tell({"type": "sound", "name": "tick"})
		if mem.size >= mem.pop:
			_end(run, t, "pop")
			mem.owed = true # a key's hit lands with the next update (rules/mini_demo.gd watches for it there)
	else:
		if mem.size >= line(run):
			_end(run, t, "paid")
			var prize: int = 1 + mem.size - line(run)
			mem.paid += prize
			for i in prize:
				run.win(null, EVERY, "good" if i == 0 else "tick")
		else:
			_end(run, t, "flat")
			run.tell({"type": "sound", "name": "bump"})
	return true


static func _end(run, t: float, how: String) -> void:
	var mem: Dictionary = run.mem
	mem.phase = "gone"
	mem.end = how
	mem.ended_at = t
	mem.end_size = mem.size
	mem.done += 1
