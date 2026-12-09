## Skipping stones (the pebbles' second): a stone skips along a row or a column, landing on every other square, and where it
## lands it falls on that square and the one each side across. Each landing shows just before it, a little ahead of the stone.
## The squares between the skips are safe: stand between them, or step into the gap as the stone comes.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const SKIP_MS := 320.0 # from one landing to the next
const SKIP_LEAST_MS := 280.0
const WARN_MS := 640.0
const HIT_MS := 260.0
const AIMED := 0.7 # how often the stone skips along your row or column, and onto your square
const GAP_MS := 120.0
const FIERCE := 1.3
const SECOND := 1.0 # how often a second stone skips the other way on another lane


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0 + rng.int_range(0, 400)}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var rows := rng.chance(0.5)
	var skip := Kit.ms(run, SKIP_MS, SKIP_LEAST_MS)
	var warn := Kit.warn(run, WARN_MS, 1)
	var aimed := rng.chance(AIMED)
	var lane: int = (run.soul.y if rows else run.soul.x) if aimed else rng.int_range(0, 6)
	var along: int = run.soul.x if rows else run.soul.y
	var parity: int = along % 2 if aimed else rng.int_range(0, 1) # an aimed stone lands on your square
	var forward := rng.chance(0.5)
	var last := t
	var lanes := [lane]
	if Kit.speed(run) >= FIERCE or rng.chance(SECOND):
		var other := (lane + rng.int_range(2, 4)) % Dodge.ROWS # a second stone on another lane, skipping the other way
		lanes.append(other)
	for li in lanes.size():
		var par: int = parity if li == 0 else 1 - parity
		var l: int = lanes[li]
		var count := 0
		for i in Dodge.COLS:
			var n := i if forward == (li == 0) else Dodge.COLS - 1 - i
			if n % 2 != par:
				continue
			var land := t + warn + count * skip
			count += 1
			var bar := []
			for d in [-1, 0, 1]:
				bar.append(Vector2i(n, l + d) if rows else Vector2i(l + d, n))
			var at := Vector2i(n, l) if rows else Vector2i(l, n)
			Kit.land(run, t, land, Kit.cells_of(bar), HIT_MS, "rock", {"at": Dodge.index(at.x, at.y), "mark": "rock", "shows": warn})
			last = maxf(last, land)
	run.mem.next = last - 2.0 * skip - warn + Kit.ms(run, GAP_MS, 100.0)
