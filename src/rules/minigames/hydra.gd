## Hydra (the twinhead's trump): heads grow on the walls, one on a row or a column each, and breathe down their line in turn.
## The first wave has two heads, and every wave has one more, up to five; the first head of a wave always looks down your own line.
## The heads show from the moment they grow, in the order they breathe.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before a head breathes (Kit.squeeze_gap)
const SQUEEZE_MS := 500.0
const HOT_GROW_MS := 900.0
const GROW_MS := 700.0 # from the heads growing to the first breath
const GAP_MS := 300.0 # between one head's breath and the next
const HIT_MS := 230.0
const REST_MS := 450.0
const FIRST_HEADS := 3
const MOST_HEADS := 5


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "wave": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var heads := mini(FIRST_HEADS + int(run.mem.wave), MOST_HEADS)
	run.mem.wave += 1
	var lead := Kit.warn(run, HOT_GROW_MS if Kit.speed(run) >= HOT else GROW_MS, 2)
	var gap := Kit.ms(run, GAP_MS, 300.0)
	var used := {}
	for i in heads:
		var rows := rng.chance(0.5)
		var line: int = (run.soul.y if rows else run.soul.x) if i == 0 else rng.int_range(0, (Dodge.ROWS if rows else Dodge.COLS) - 1)
		for tries in 6: # a line of its own, and not beside one already used (they would leave no gap to stand in)
			var key := "%s%d" % ["r" if rows else "c", line]
			if not used.has(key) and not used.has("%s%d" % ["r" if rows else "c", line - 1]) and not used.has("%s%d" % ["r" if rows else "c", line + 1]):
				break
			rows = rng.chance(0.5)
			line = rng.int_range(0, (Dodge.ROWS if rows else Dodge.COLS) - 1)
		used["%s%d" % ["r" if rows else "c", line]] = true
		var from_low := rng.chance(0.5)
		var dir := (Vector2i(1, 0) if from_low else Vector2i(-1, 0)) if rows else (Vector2i(0, 1) if from_low else Vector2i(0, -1))
		var head: Vector2i
		if rows:
			head = Vector2i(0 if from_low else Dodge.COLS - 1, line)
		else:
			head = Vector2i(line, 0 if from_low else Dodge.ROWS - 1)
		var k := Dodge.index(head.x, head.y)
		var lane := Kit.cells_of(Kit.ray(head, dir))
		Kit.land(run, t, t + lead + i * gap, lane, HIT_MS, "fire", {"at": k, "mark": "head", "dir": dir, "mark_warn": true})
		if Kit.speed(run) >= HOT:
			Kit.hold(run, t, lane, t + lead + i * gap - Kit.squeeze_gap(run, SQUEEZE_MS), "fire", 160.0)
	run.mem.next = t + lead + heads * gap + HIT_MS + Kit.ms(run, REST_MS, 300.0)
	print_verbose("hydra: wave %d, %d heads" % [run.mem.wave, heads])
