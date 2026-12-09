## Doppelganger (the hypnocoil's trump): your double stands opposite and does what you do the other way; the clear square goes about a figure of eight, and the double's eye is on its mirror. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(5, 2), Vector2i(5, 1), Vector2i(4, 1),
	Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4),
	Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(3, 4), Vector2i(3, 3), Vector2i(4, 3),
	Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 5),
	Vector2i(1, 5), Vector2i(1, 4), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3),
	Vector2i(5, 3), Vector2i(5, 2), Vector2i(5, 1), Vector2i(4, 1), Vector2i(3, 1), Vector2i(2, 1),
	Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 5), Vector2i(2, 5),
	Vector2i(3, 5), Vector2i(3, 4), Vector2i(3, 3), Vector2i(4, 3),
]
const SPECS := ["500;1,330,hole;2,300,plus;2,330,hole;2,240,plus;1,330,hole;2,300,plus;1,330,hole;10,120,hole", "500;1,330,hole;2,200,plus;1,330,hole;3,200,plus;1,330,hole;3,200,plus;1,330,hole;10,120,hole", "500;1,330,hole;2,200,plus;1,330,hole;3,200,plus;1,330,hole;3,200,plus;1,330,hole;10,120,hole"] # the chart (rules/beat_chart.gd `play`): one of them a dodge, by the seed
static var forced := "" # tools try one


static func begin(run, rng: Rng) -> void:
	run.mem = {"laid": false, "spec": forced if forced != "" else str(SPECS[rng.int_range(0, SPECS.size() - 1)])}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, run.mem.spec, "bolt", "eye")
