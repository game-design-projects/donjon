## Embrace (the brood mother's trump): the mother herself, three squares by three, hops after you a square a hop, and her babies
## circle her, dropping on the ring of squares round her body half a hop after she lands, an eighth of a turn further round each hop. Her
## next landing and the babies' squares show before she comes. Keep out of her and off the ring; behind her is clear.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOP_MS := 800.0
const LEAD_MS := 760.0
const BODY_HOLD := 0.42 # of a hop, how long her landing stays lit
const BABY_AT := 0.52 # of a hop after she lands, the babies drop
const BABY_HOLD := 0.3
const BABY_SHOWN_MS := 520.0 # a baby's square shows this long before it drops
const FIERCE := 1.4 # from this speed a fifth baby joins the four
const RING := 16 # squares on the ring round a 3x3 body


static func begin(run, rng: Rng) -> void:
	var corners := [Vector2i(1, 1), Vector2i(5, 1), Vector2i(1, 5), Vector2i(5, 5)].filter(func(c): return Kit.reach(c, run.soul) >= 2)
	var at: Vector2i = rng.pick(corners)
	run.mem = {"at": at, "due": run.t0 + Kit.warn(run, LEAD_MS, 3), "phase": rng.int_range(0, RING - 1), "rested": false}
	print_verbose("embrace: the mother starts at %s" % at)


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	Kit.flush(run, t)
	var hop := Kit.ms(run, HOP_MS, 540.0)
	var lead := maxf(Kit.warn(run, LEAD_MS, 3), hop * 0.9)
	while run.mem.due - lead <= t:
		var to := Vector2i(clampi(run.soul.x, 1, Dodge.COLS - 2), clampi(run.soul.y, 1, Dodge.ROWS - 2))
		var next: Vector2i = Kit.toward(run.mem.at, to)
		var stays: bool = next == run.mem.at # she is on you already: she does not land again until you move
		run.mem.at = next
		var due: float = run.mem.due
		if not stays or run.mem.rested:
			Kit.land(run, t, due, Kit.square(next, 1), hop * BODY_HOLD, "rock", {"at": Dodge.index(next.x, next.y), "mark": "egg", "mark_warn": true})
		run.mem.rested = stays and not run.mem.rested
		var babies := 6 if Kit.speed(run) >= FIERCE else 5
		var ring := _ring()
		for b in babies:
			var o: Vector2i = ring[(run.mem.phase + b * RING / babies) % RING]
			var c := next + o
			if Dodge.in_box(c.x, c.y):
				var k := Dodge.index(c.x, c.y)
				var hit := due + hop * BABY_AT
				Kit.later(run, hit - Kit.warn(run, BABY_SHOWN_MS, 1), hit, [k], hop * BABY_HOLD, "bolt", {"at": k, "mark": "ball"})
		run.mem.phase = (run.mem.phase + 2) % RING
		run.mem.due += hop
	Kit.flush(run, t)


## The 16 squares at two from a body's middle, clockwise from the top left.
static func _ring() -> Array:
	var out := []
	for x in range(-2, 3):
		out.append(Vector2i(x, -2))
	for y in range(-1, 3):
		out.append(Vector2i(2, y))
	for x in range(1, -3, -1):
		out.append(Vector2i(x, 2))
	for y in range(1, -2, -1):
		out.append(Vector2i(-2, y))
	return out
