## Fire: Vexalith's own attack. He breathes a stream three lanes wide over where you stand, down the columns one time and along the
## rows the next, and the middle lane of each stream keeps burning for a while after. The burning lane always lies along the way
## you step to leave the next stream, so it is never between you and safety; and it is out before the stream after that.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const BREATH_MS := 1600.0
const WARN_MS := 900.0
const HIT_MS := 260.0
const BURN_MS := 850.0 # how long the middle lane burns on after the stream; shorter than a breath, so one lane burns at a time
const HALF := 1 # lanes each side of the middle one


static func begin(run, _rng: Rng) -> void:
	run.mem = {"n": 0}
	print_verbose("fire: a breath every %.0f ms, %d lanes wide" % [BREATH_MS / (run.intensity * run.pace), 2 * HALF + 1])


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.next_t:
		return
	var ip: float = run.intensity * run.pace
	run.next_t = t + BREATH_MS * (0.9 + 0.2 * rng.real()) / ip
	var down: bool = run.mem.n % 2 == 0 # down the columns, then along the rows
	run.mem.n += 1
	var size: int = Dodge.COLS if down else Dodge.ROWS
	var mid: int = clampi(run.soul.x if down else run.soul.y, HALF, size - 1 - HALF)
	var from_start := rng.chance(0.5)
	var stream := []
	for lane in range(mid - HALF, mid + HALF + 1):
		stream.append_array(Dodge.col_cells(lane) if down else Dodge.row_cells(lane))
	var edge := Vector2i(mid, 0 if from_start else Dodge.ROWS - 1) if down else Vector2i(0 if from_start else Dodge.COLS - 1, mid)
	var dir := Vector2i(0, 1 if from_start else -1) if down else Vector2i(1 if from_start else -1, 0)
	run.add_hazard(t, stream, WARN_MS, HIT_MS, "fire", {"at": Dodge.index(edge.x, edge.y), "mark": "arrow", "dir": dir, "mark_warn": true})
	var middle: Array = Dodge.col_cells(mid) if down else Dodge.row_cells(mid)
	run.add_hazard(t, middle, WARN_MS + HIT_MS / run.pace, BURN_MS / ip, "fire") # lit with the stream, and burning on when it has passed
	print_verbose("fire: a breath %s over lane %d" % ["down" if down else "across", mid])
