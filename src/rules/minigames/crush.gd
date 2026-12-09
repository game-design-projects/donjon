## Crush: a press closes two opposite walls in, a pair of lines at a time, until only the middle line is left, then stamps
## that line too but for a gap. The gap shows early. The next press closes from the other two sides.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before it lands (Kit.squeeze_gap: shorter the faster it runs)
const SQUEEZE_EVERY := 1 # one press in this many is squeezed
const SQUEEZE_MS := 350.0
const BEAT_MS := 440.0
const STAMPS := 1 # in a press, each with its gap a step along from the last
const STAMP_GAP_MS := 90.0
const NOT_YOU := 1
const GAP_SPREAD := 2 # how far along the line from you the gap may be
const STAMP_SHOWS_MS := 600.0 # how long before it lands the stamp shows
const BEAT_LEAST_MS := 340.0 # a wall is drawn a beat before it closes
const STAMP_MS := 300.0
const PRESS_BEATS := 5 # the press runs four beats, the fifth is its rest
const START_BEAT := 1
const ONE_CELL_GAP := 1.0 # from this intensity the gap is one square, not two


static func begin(run, _rng: Rng) -> void:
	run.mem = {"press": 0, "gap": 0}
	print_verbose("crush: beat %.0f ms, press every %d beats" % [BEAT_MS / sqrt(run.intensity * run.pace), PRESS_BEATS])


## The lines of the press: `wall(d)` is the two lines at depth `d`, from the sides (columns when `cols`).
static func _wall(cols: bool, d: int) -> Array:
	var out := []
	for k in [d, Dodge.COLS - 1 - d]:
		out.append_array(Dodge.col_cells(k) if cols else Dodge.row_cells(k))
	return out


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	var beat_ms := maxf(BEAT_MS / sqrt(run.intensity * run.pace), BEAT_LEAST_MS)
	var b := floori((t - run.t0) / beat_ms)
	while run.beat < b:
		run.beat += 1
		var n: int = run.beat
		if n == b:
			run.pulse = t
			events.append({"type": "beat"})
			events.append({"type": "sound", "name": "tick"})
		_on_beat(run, t, n, beat_ms, rng)


## What beat `n` of the run sets going. `t` is now, and beat `n` falls at t0 + n * beat_ms.
static func _on_beat(run, t: float, n: int, beat_ms: float, rng: Rng) -> void:
	if n < START_BEAT or (n - START_BEAT) % PRESS_BEATS > 2:
		return
	var local := (n - START_BEAT) % PRESS_BEATS
	var press := (n - START_BEAT) / PRESS_BEATS
	var cols := press % 2 == 0
	var start_ms: float = run.t0 + float(n - local) * beat_ms # the press began here
	var stamp_ms := start_ms + beat_ms * 4.0 # the middle line lands
	var release := stamp_ms + STAMP_MS + (STAMPS - 1) * (STAMP_MS + STAMP_GAP_MS)
	# the wall at depth `local` closes one beat after it is drawn and stays lit until the press ends
	var land: float = run.t0 + float(n + 1) * beat_ms
	run.add_hazard(t, _wall(cols, local), (land - t) * run.pace, release - land, "wall")
	if local != 2:
		return
	# the stamp is drawn two beats ahead; the gap goes within a step of the soul, along the line
	var size := 1 if run.intensity >= ONE_CELL_GAP else 2
	var along: int = run.soul.y if cols else run.soul.x
	var off := rng.int_range(-GAP_SPREAD - (size - 1), GAP_SPREAD)
	if NOT_YOU == 1 and off == 0: # the gap is never right where you stand
		off = 1 if rng.chance(0.5) else -1
	var first := clampi(along + off, 0, Dodge.COLS - size)
	var gap := first
	for q in STAMPS:
		var cells := []
		for k in Dodge.COLS:
			if k < gap or k >= gap + size:
				cells.append(Dodge.index(3, k) if cols else Dodge.index(k, 3))
		run.mem.gap = gap
		print_verbose("crush: press %d (%s), stamp %d, gap at %d" % [press, "columns" if cols else "rows", q, gap])
		var hit := stamp_ms + q * (STAMP_MS + STAMP_GAP_MS)
		Kit.land(run, t, hit, cells, STAMP_MS, "wall", {"shows": STAMP_SHOWS_MS if q == 0 else Kit.warn(run, 0.0, 1)})
		if Kit.speed(run) >= HOT and press % SQUEEZE_EVERY == 0:
			Kit.hold(run, t, cells, hit - Kit.squeeze_gap(run, SQUEEZE_MS), "wall", 100.0)
		gap = clampi(gap + (1 if rng.chance(0.5) else -1), 0, Dodge.COLS - size) # the next stamp's gap is a step along
