## Fault (the quakestone's second): a jagged crack runs down the box beside you and the ground on one side of it drops. When it
## has dropped the floor tilts the other way: a new crack beside where you stand, and the side that dropped is the safe one now,
## or is it? Each crack shows the side that will go. Stand beside the crack, ready to cross it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before it lands (Kit.squeeze_gap: shorter the faster it runs)
const SQUEEZE_MS := 350.0
const WARN_MS := 800.0 # the first crack's
const TILT_MS := 760.0 # the cracks after it, which come as the last one lands
const HIT_MS := 260.0
const CRACKS := 3 # in a run before it rests
const REST_MS := 700.0


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "n": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var n: int = run.mem.n
	var warn := Kit.warn(run, WARN_MS if n == 0 else TILT_MS, 2)
	# the crack: for each row, the last column of the left side; it passes beside the soul
	var crack := []
	crack.resize(Dodge.ROWS)
	var here: int = clampi(run.soul.x - 1 + rng.int_range(0, 1), 1, Dodge.COLS - 3)
	var c: int = here
	for r in range(run.soul.y, -1, -1):
		crack[r] = c
		c = clampi(c + rng.int_range(-1, 1), 1, Dodge.COLS - 3)
	c = here
	for r in range(run.soul.y, Dodge.ROWS):
		crack[r] = c
		c = clampi(c + rng.int_range(-1, 1), 1, Dodge.COLS - 3)
	var left := []
	var right := []
	for r in Dodge.ROWS:
		for col in Dodge.COLS:
			(left if col <= crack[r] else right).append(Dodge.index(col, r))
	var drops_left := rng.chance(0.5)
	var hit := t + warn
	var side: Array = left if drops_left else right
	var other: Array = right if drops_left else left
	var near := [] # the squares along the crack show only a moment before, so the crack itself is not given away
	var deep := []
	for k in side:
		var edge := false
		for d in Kit.DIRS:
			var nb: Vector2i = Kit.cell(k) + d
			if Dodge.in_box(nb.x, nb.y) and other.has(Dodge.index(nb.x, nb.y)):
				edge = true
		(near if edge else deep).append(k)
	Kit.land(run, t, hit, near, HIT_MS, "rock")
	if Kit.speed(run) >= HOT:
		Kit.hold(run, t, near, hit - Kit.squeeze_gap(run, SQUEEZE_MS), "rock", 100.0)
	if not deep.is_empty():
		Kit.land(run, t, hit, deep, HIT_MS, "rock", {"shows": warn})
	run.mem.n = (n + 1) % CRACKS
	# the next crack is laid as this one lands; after the last one it rests
	run.mem.next = hit + (0.0 if run.mem.n != 0 else HIT_MS + Kit.ms(run, REST_MS, 400.0))
	print_verbose("fault: crack %d %s, the %s drops in %.0f ms" % [n, str(crack), "left" if drops_left else "right", warn])
