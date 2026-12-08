## Sponge (the ooze's game, docs/MONSTER_GAMES.md): puddles seep up about the box, one after another. Walk onto one to soak it up; the
## sponge holds three, and the more it holds the slower each step (a full one is slow, and soaks no more). Walk onto the drain to
## wring it out (something done right). Too many puddles on the floor at once: it floods (a hit), and the floor is wiped; the
## third flood ends it. A higher level seeps quicker, floods sooner and slows the sponge more.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const MiniGrid = preload("res://src/rules/mini_grid.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8000.0
const CAPACITY := 3
const START := 3 # puddles when the floor is wiped
const FLOOD := [5, 5, 6, 6, 7] # puddles at once that flood it, by level
const DRIP_MS := [1300.0, 1200.0, 1100.0, 1000.0, 920.0] # between puddles, by level, divided by tempo()
const BASE_MS := 100.0 # a step with an empty sponge
const LOAD_MS := [50.0, 55.0, 60.0, 65.0, 70.0] # each held puddle slows a step this much, by level
const FLOODS := 3 # the third flood ends it


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	var mem := {"rng": Rng.new(rng.int_range(1, 1 << 30)), "puddles": [], "load": 0, "ready_at": run.t0, "next_drip": run.t0 + 700.0,
		"floods": 0, "flood_at": -1e9, "wrung_at": -1e9, "soaked_at": -1e9, "drain": Vector2i(3, 3)}
	run.mem = mem
	mem.drain = Vector2i(mem.rng.int_range(2, 4), mem.rng.int_range(2, 4))
	run.soul = _free_cell(run, [])
	_fill(run)


static func step_ms(run, load: int) -> float:
	return BASE_MS + LOAD_MS[run.level - 1] * load


static func _free_cell(run, avoid: Array) -> Vector2i:
	var mem: Dictionary = run.mem
	for tries in 60:
		var c := Vector2i(mem.rng.int_range(0, 6), mem.rng.int_range(0, 6))
		if c != mem.drain and c != run.soul and not mem.puddles.has(c) and not avoid.has(c):
			return c
	return Vector2i(0, 0)


static func _fill(run) -> void:
	var mem: Dictionary = run.mem
	mem.puddles = []
	for i in START:
		mem.puddles.append(_free_cell(run, mem.puddles))


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if t < float(mem.next_drip):
		return
	mem.next_drip = t + DRIP_MS[run.level - 1] / run.tempo()
	mem.puddles.append(_free_cell(run, mem.puddles))
	events.append({"type": "sound", "name": "tick"})
	if mem.puddles.size() >= FLOOD[run.level - 1]:
		mem.flood_at = t
		mem.floods += 1
		_fill(run)
		run.hurt(t, events)
		if mem.floods >= FLOODS:
			run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("puddles") or t < float(mem.ready_at):
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		run.tell({"type": "sound", "name": "bump"})
		return true
	run.soul = to
	var i: int = mem.puddles.find(to)
	if i >= 0 and mem.load < CAPACITY:
		mem.puddles.remove_at(i)
		mem.load += 1
		mem.soaked_at = t
		run.tell({"type": "sound", "name": "tick"})
	elif to == mem.drain and mem.load > 0:
		mem.load = 0
		mem.wrung_at = t
		run.win(null, 2, "good")
	mem.ready_at = t + step_ms(run, mem.load)
	return true
