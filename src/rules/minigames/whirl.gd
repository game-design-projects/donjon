## Whirl (the duelist's third): the duelist stands on a square and spins a blade round itself, three squares out each way,, an eighth of a
## turn at a time, the next turn shown ahead. Every few turns it steps a square toward you. Keep out of the blade's path or run
## round behind it; the squares beside the duelist are only hit when the blade comes by.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const TURN_MS := 300.0 # an eighth of a turn
const TRAP := 0.5 # how often a blade over you shuts the squares beside you first
const SHUT_GAP_MS := 60.0
const ARM := 3 # squares of blade
const WALK_EVERY := 2 # turns between its steps
const EIGHT := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


static func begin(run, rng: Rng) -> void:
	var far := []
	for k in Dodge.COLS * Dodge.ROWS:
		if Kit.reach(Kit.cell(k), run.soul) in [3, 4]:
			far.append(k)
	run.mem = {"at": Kit.cell(rng.pick(far)), "a": rng.int_range(0, 7), "spin": 1 if rng.chance(0.5) else -1, "n": 0, "due": run.t0 + Kit.warn(run, 0.0, 1) + 200.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var mem: Dictionary = run.mem
	var turn := Kit.ms(run, TURN_MS, 260.0)
	var warn := maxf(2.0 * turn, Kit.warn(run, 0.0, 1))
	while mem.due - warn <= t:
		if mem.n > 0 and mem.n % WALK_EVERY == 0:
			var next := Kit.toward(mem.at, run.soul)
			if next != run.soul: # it comes up beside you, not onto you
				mem.at = next
		var at: Vector2i = mem.at
		var dir: Vector2i = EIGHT[mem.a % 8]
		var cells := []
		for arm in [dir, -dir]: # a blade out of each side
			for i in range(1, ARM + 1):
				var c: Vector2i = at + arm * i
				if Dodge.in_box(c.x, c.y):
					cells.append(Dodge.index(c.x, c.y))
		if not cells.is_empty():
			var hit := maxf(mem.due, t + Kit.warn(run, 0.0, 1))
			if cells.has(Dodge.index(run.soul.x, run.soul.y)) and rng.chance(TRAP):
				Kit.shut(run, t, hit, run.soul, cells, SHUT_GAP_MS, "chess") # the blade comes for you, and the squares beside you are shut till a moment before
			Kit.land(run, t, hit, cells, turn, "chess", {"glyph": "B", "at": Dodge.index(at.x, at.y)})
		mem.a = (mem.a + mem.spin + 8) % 8
		mem.n += 1
		mem.due += turn
