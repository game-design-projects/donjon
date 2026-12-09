## Stampede (the boulder's trump): a wave of boulders runs down every lane of the box but one. The wave after it leaves the lane
## beside that one free, and the next the one beyond: the free lane drifts a square every wave, and a wave shows long enough to reach its free lane from where you stand.
## Wait for a wave to pass, then slip across to where the next will leave room. Fierce, the waves turn to run across the rows.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const GAP_MS := 320.0 # from one wave to the next one showing
const HIT_MS := 380.0
const WARN_MS := 640.0 # how long before it lands a wave shows, at the least: longer, the further you are from the free lane
const FIERCE := 1.3
const TRAP := 0.85 # how often a free lane a step from you is shut until a moment before the wave
const TRAP_MS := 260.0
const SHUT_GAP_MS := 60.0


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "free": -1, "drift": 1 if rng.chance(0.5) else -1, "n": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var mem: Dictionary = run.mem
	var vertical: bool = Kit.speed(run) >= FIERCE and mem.n % 2 == 1 # a wave of rows
	mem.n += 1
	var size := Dodge.ROWS if vertical else Dodge.COLS
	var at: int = run.soul.y if vertical else run.soul.x
	if mem.get("vertical", false) != vertical:
		mem.free = -1 # turned round: the free lane starts again beside where you stand
	mem.vertical = vertical
	if mem.free < 0:
		mem.free = clampi(at + (1 if rng.chance(0.5) else -1), 0, size - 1)
	else:
		mem.free = clampi(mem.free, 0, size - 1)
		if mem.free + mem.drift < 0 or mem.free + mem.drift > size - 1 or rng.chance(0.2):
			mem.drift = -mem.drift
		mem.free = clampi(mem.free + mem.drift, 0, size - 1)
		if mem.free == at: # it never leaves the lane you stand in free: that lane is the last the wave leaves
			mem.free = clampi(at - mem.drift, 0, size - 1) if at - mem.drift != at else at
	# a wave shows long enough to reach its free lane from where you stand, a step at a time, and a little over
	var warn := Kit.warn(run, WARN_MS, absi(at - mem.free))
	var hit := t + warn
	if absi(at - mem.free) == 1 and rng.chance(TRAP):
		# the free lane is the one way off, a step from you, and it is lit until a moment before the wave
		var lit := []
		for lane in size:
			if lane != mem.free:
				lit.append_array(Dodge.row_cells(lane) if vertical else Dodge.col_cells(lane))
		var late := t + Kit.warn(run, 0.0, 1) + TRAP_MS
		if Kit.shut(run, t, late, run.soul, lit, SHUT_GAP_MS, "rock"):
			hit = late
			warn = late - t
	mem.next = hit + Kit.ms(run, HIT_MS, 280.0) + Kit.ms(run, GAP_MS, 250.0)
	for lane in size:
		if lane == mem.free:
			continue
		var cells := Dodge.row_cells(lane) if vertical else Dodge.col_cells(lane)
		Kit.land(run, t, hit, cells, Kit.ms(run, HIT_MS, 280.0), "rock", {"at": cells[0], "mark": "rock", "mark_warn": true})
	print_verbose("stampede: free %s %d" % ["row" if vertical else "column", mem.free])
