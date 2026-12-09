## Hypnosis (the signature): left is right and up is down, and the clear square winds in and out in a spiral. A fixed chart (rules/beat_chart.gd).
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(3, 2), Vector2i(3, 1), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
	Vector2i(6, 0), Vector2i(6, 1), Vector2i(6, 2), Vector2i(6, 3), Vector2i(6, 4), Vector2i(6, 5),
	Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6), Vector2i(3, 6), Vector2i(2, 6), Vector2i(1, 6),
	Vector2i(0, 6), Vector2i(0, 5), Vector2i(0, 4), Vector2i(0, 3), Vector2i(0, 2), Vector2i(1, 2),
	Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4),
	Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(2, 1),
	Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(6, 0), Vector2i(6, 1),
	Vector2i(6, 2), Vector2i(6, 3), Vector2i(6, 4), Vector2i(6, 5),
]
const SPECS := ["500;1,330,hole;2,200,box;2,330,hole;3,300,box;1,330,hole;2,100,box;1,330,hole;10,120,hole", "500;1,330,hole;4,200,plus;1,330,hole;4,100,plus;1,330,hole;2,300,plus;1,330,hole;11,120,hole", "500;1,330,hole;4,200,plus;1,330,hole;4,100,plus;1,330,hole;2,300,plus;1,330,hole;11,120,hole"] # the chart (rules/beat_chart.gd `play`): one of them a dodge, by the seed
static var forced := "" # tools try one


static func begin(run, rng: Rng) -> void:
	run.mirror = true
	run.mem = {"laid": false, "spec": forced if forced != "" else str(SPECS[rng.int_range(0, SPECS.size() - 1)])}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, run.mem.spec, "goo", "eye")
