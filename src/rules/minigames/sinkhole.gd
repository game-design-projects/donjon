## Sinkhole (the quakestone's third): the floor opens a hole a few squares off and pulls you a square toward it every beat,
## and the hole grows a ring at a time. Walk against the pull, more than a square a beat; stand still and it drags you to the
## edge, and the next ring takes you. The pull will not carry you onto a square that is already burning.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const HOT := 1.2 # the speed from which the squares beside you clear only a moment before a ring lights (Kit.squeeze_gap)
const SQUEEZE_MS := 200.0
const HOT_OPEN_MS := 900.0
const OPEN_MS := 700.0 # before the hole's middle opens
const BEAT_MS := 540.0 # a pull, and a ring
const RINGS := 3
const HOLD_BEATS := 1.0
const REST_MS := 200.0
const SHOWS_MS := 300.0 # a ring shows this long before it lights
const GUARD_MS := 380.0 # the pull will not take you onto a square that burns this soon
const NEAREST := 2 # Manhattan, from you
const FARTHEST := 5


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0, "hole": Vector2i(-1, -1), "pull": 0.0, "until": 0.0}


static func spawn(run, t: float, rng: Rng, events: Array) -> void:
	if t >= run.mem.next and t >= run.mem.until:
		_open(run, t, rng)
	if t >= run.mem.pull and t < run.mem.until:
		var beat := Kit.ms(run, BEAT_MS, 430.0)
		run.mem.pull = t + beat
		var to: Vector2i = Kit.toward(run.soul, run.mem.hole)
		if to != run.soul and not run.blocked.has(Dodge.index(to.x, to.y)) and not Kit.busy(run, Dodge.index(to.x, to.y), t, t + GUARD_MS):
			run.soul = to
			run.pulse = t
			events.append({"type": "beat"})
			print_verbose("sinkhole: pulled you to %s" % to)


static func _open(run, t: float, rng: Rng) -> void:
	var beat := Kit.ms(run, BEAT_MS, 430.0)
	var options := []
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Kit.cell(k)
		var d := absi(c.x - run.soul.x) + absi(c.y - run.soul.y)
		if d >= NEAREST and d <= FARTHEST and not run.blocked.has(k):
			options.append(c)
	if options.is_empty():
		run.mem.next = t + 300.0
		return
	var hole: Vector2i = rng.pick(options)
	var open := Kit.warn(run, HOT_OPEN_MS if Kit.speed(run) >= HOT else OPEN_MS, 2)
	var last := t + open + beat * RINGS + beat * HOLD_BEATS
	for ring in range(0, RINGS + 1):
		var cells := []
		for k in Dodge.COLS * Dodge.ROWS:
			var c := Kit.cell(k)
			if absi(c.x - hole.x) + absi(c.y - hole.y) == ring:
				cells.append(k)
		var hit := t + open + beat * ring
		var extra := {"shows": SHOWS_MS}
		if ring == 0:
			extra = {"at": Dodge.index(hole.x, hole.y), "mark": "eye", "mark_warn": true}
		Kit.land(run, t, hit, cells, last - hit, "rock", extra)
		if Kit.speed(run) >= HOT and ring > 0:
			Kit.hold(run, t, cells, hit - Kit.squeeze_gap(run, SQUEEZE_MS), "rock", 160.0)
	run.mem.hole = hole
	run.mem.pull = t + beat
	run.mem.until = last
	run.mem.next = last + Kit.ms(run, REST_MS, 300.0)
	print_verbose("sinkhole: a hole on %s, open from %.0f to %.0f ms" % [hole, open, last - t])
