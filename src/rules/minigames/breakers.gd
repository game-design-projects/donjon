## Breakers (the tide's third): waves rush up the columns and pull back, one after another; the dry square runs up a column and down the next. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(4, 5),
	Vector2i(4, 4), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0), Vector2i(5, 0),
	Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6),
	Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1),
	Vector2i(6, 0), Vector2i(5, 0), Vector2i(4, 0), Vector2i(3, 0), Vector2i(3, 1), Vector2i(3, 2),
	Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(4, 5),
	Vector2i(4, 4), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0), Vector2i(5, 0),
	Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4),
]
const SPECS := ["500;1,330,hole;3,120,plus;1,440,hole;2,120,plus;1,560,hole;3,110,plus;1,440,hole;10,120,hole;1,300,hole;2,140,plus", "500;1,330,hole;4,120,plus;1,330,hole;2,100,plus;1,330,hole;2,120,plus;2,330,hole;2,240,plus;1,330,hole;10,120,hole", "500;1,330,hole;4,120,plus;1,330,hole;2,100,plus;1,330,hole;2,120,plus;2,330,hole;2,240,plus;1,330,hole;10,120,hole"] # the chart (rules/beat_chart.gd `play`): one of them a dodge, by the seed
static var forced := "" # tools try one


static func begin(run, rng: Rng) -> void:
	run.mem = {"laid": false, "spec": forced if forced != "" else str(SPECS[rng.int_range(0, SPECS.size() - 1)])}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, run.mem.spec, "wave", "mound")
