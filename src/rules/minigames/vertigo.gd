## Vertigo (the hypnocoil's second): the keys turn a quarter every beat; the little arrow beside you is where UP goes just now and the
## rest follow round. The box is lit but for the clear square, which goes round the middle (an eye marks the next), so read the
## arrow and step on the beat.
## A fixed chart (rules/beat_chart.gd).
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const BEAT_MS := 900.0 # the keys turn this often (at the hate route's speed)
const UP := Vector2i(0, -1)
const ROUTE := [
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(2, 3),
	Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 4),
	Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 3),
	Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2),
	Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(2, 3),
	Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 4),
	Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 3),
	Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(2, 3),
]
const SPECS := ["500;2,330,hole;4,120,plus;2,330,hole;3,160,plus;1,330,hole;2,160,plus;1,330,hole;11,120,hole", "500;1,330,hole;2,110,plus;1,440,hole;3,200,plus;1,440,hole;2,120,plus;1,400,hole;11,120,hole;1,300,hole;2,140,plus", "500;1,330,hole;2,110,plus;1,440,hole;3,200,plus;1,440,hole;2,120,plus;1,400,hole;11,120,hole;1,300,hole;2,140,plus"] # the chart (rules/beat_chart.gd `play`): one of them a dodge, by the seed
static var forced := "" # tools try one


static func begin(run, rng: Rng) -> void:
	run.mem = {"laid": false, "q": 0, "spec": forced if forced != "" else str(SPECS[rng.int_range(0, SPECS.size() - 1)])}
	run.add_hazard(run.t0, [], 100000.0, 1000.0, "compass", {"at": Dodge.index(run.soul.x, run.soul.y), "mark": "compass", "mark_warn": true, "dir": UP})
	run.mem.compass = run.hazards[-1]


static func _beat(run) -> float:
	return Chart.scaled(run, BEAT_MS)


## A key turned `q` quarter turns round (clockwise on the screen).
static func _turned(d: Vector2i, q: int) -> Vector2i:
	var out := d
	for i in posmod(q, 4):
		out = Vector2i(-out.y, out.x)
	return out


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	if not run.mem.laid:
		run.mem.laid = true
		Chart.play(run, t, ROUTE, run.mem.spec, "goo", "eye") # the eye marks the next clear square in good time; the compass says which key gets you there
	var b := floori((t - run.t0) / _beat(run))
	if b > run.beat:
		run.beat = b
		run.pulse = t
		events.append({"type": "beat"})
		events.append({"type": "sound", "name": "tick"})
	run.mem.q = posmod(maxi(b, 0), 4)
	var compass: Dictionary = run.mem.compass
	compass.at = Dodge.index(run.soul.x, run.soul.y)
	compass.dir = _turned(UP, run.mem.q)


static func key(run, d: Vector2i, t: float) -> bool:
	var q: int = posmod(floori((t - run.t0) / _beat(run)), 4) if t >= 0.0 else run.mem.q
	var c: Vector2i = run.soul + _turned(d, q)
	if Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y)):
		if t >= 0.0:
			run._close_call(Dodge.index(run.soul.x, run.soul.y), Dodge.index(c.x, c.y), t)
		run.soul = c
	return true


## The key to press to go `want`: turned back the other way.
static func unmap(run, want: Vector2i) -> Vector2i:
	return _turned(want, -int(run.mem.q))
