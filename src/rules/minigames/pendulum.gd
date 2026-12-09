## Pendulum (the hypnocoil's third): the clear square swings in a wide arc, from side to side. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3), Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5),
	Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6),
	Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(5, 3), Vector2i(4, 3),
	Vector2i(3, 3), Vector2i(3, 2), Vector2i(3, 1), Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0),
	Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5),
	Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6),
	Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(5, 3), Vector2i(4, 3),
	Vector2i(3, 3), Vector2i(3, 2), Vector2i(3, 1), Vector2i(3, 0),
]
const SPECS := ["500;1,330,hole;2,300,plus;2,330,hole;3,160,plus;1,330,hole;2,300,plus;1,330,hole;10,120,hole", "500;1,330,hole;2,200,plus;1,560,hole;3,110,plus;1,480,hole;2,140,plus;1,440,hole;10,120,hole;1,300,hole;3,100,plus", "500;1,330,hole;2,200,plus;1,560,hole;3,110,plus;1,480,hole;2,140,plus;1,440,hole;10,120,hole;1,300,hole;3,100,plus"] # the chart (rules/beat_chart.gd `play`): one of them a dodge, by the seed
static var forced := "" # tools try one


static func begin(run, rng: Rng) -> void:
	run.mem = {"laid": false, "spec": forced if forced != "" else str(SPECS[rng.int_range(0, SPECS.size() - 1)])}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, run.mem.spec, "bolt", "gear")
