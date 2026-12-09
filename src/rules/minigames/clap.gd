## Clap (the golem's second): the hands close in from both walls, round and back across; the clear square is between them. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1), Vector2i(1, 0),
	Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(5, 1), Vector2i(5, 2),
	Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6), Vector2i(4, 6), Vector2i(3, 6),
	Vector2i(2, 6), Vector2i(1, 6), Vector2i(1, 5), Vector2i(1, 4), Vector2i(1, 3), Vector2i(2, 3),
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(5, 4), Vector2i(4, 4), Vector2i(3, 4),
	Vector2i(2, 4), Vector2i(1, 4), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1), Vector2i(1, 0),
	Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(5, 1), Vector2i(5, 2),
	Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6),
]
const SPECS := ["500;1,330,hole;2,200,plus;2,330,hole;3,160,plus;1,330,hole;3,240,plus;1,330,hole;11,120,hole", "500;1,330,hole;2,200,plus;1,330,hole;3,160,plus;2,330,hole;3,240,box;1,330,hole;10,120,hole", "500;1,330,hole;2,200,plus;1,330,hole;3,160,plus;2,330,hole;3,240,box;1,330,hole;10,120,hole"] # the chart (rules/beat_chart.gd `play`): one of them a dodge, by the seed
static var forced := "" # tools try one


static func begin(run, rng: Rng) -> void:
	run.mem = {"laid": false, "spec": forced if forced != "" else str(SPECS[rng.int_range(0, SPECS.size() - 1)])}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, run.mem.spec, "rock", "hand")
