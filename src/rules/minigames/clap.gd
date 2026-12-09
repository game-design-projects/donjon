## Clap (the golem's second): its two hands come in from the two walls and clap in the middle: the outermost two lines on a beat,
## the next two on the next, and so on to the middle line, which the hands meet on. Stand in the middle until the hands are on it,
## and step into the line they have just left. It claps across the box and then, with no rest, down it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 520.0
const BEAT_LEAST_MS := 380.0
const LEAD_MS := 760.0
const HIT_MS := 160.0
const REST_BEATS := 1.5
const SHOWN_BEATS := 1.5 # a pair of lines shows this long before it lands


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var beat := maxf(BEAT_MS / sqrt(Kit.speed(run)), BEAT_LEAST_MS)
	var columns := rng.chance(0.5)
	var lead := Kit.warn(run, LEAD_MS, 3)
	for clap in 2:
		for i in 4:
			var cells: Array = Dodge.col_cells(i) if columns else Dodge.row_cells(i)
			if i < 3:
				cells.append_array(Dodge.col_cells(6 - i) if columns else Dodge.row_cells(6 - i))
			var hit := t + lead + (clap * 4 + i) * beat
			Kit.land(run, t, hit, cells, HIT_MS, "stomp", {"beat_hit": true, "shows": maxf(beat * SHOWN_BEATS, Kit.warn(run, 0.0, 2))})
		columns = not columns
	run.pulse = t + lead + 7 * beat
	run.mem.next = t + lead + 7 * beat + HIT_MS + beat * REST_BEATS
