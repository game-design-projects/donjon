## Brood (the mother's signature): her babies hop after you, a square a beat; where they are not is the one safe place, and it hops on, a square at a time, round the box. A fixed chart (rules/beat_chart.gd): quick short hops, then a run of fast ones.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5),
	Vector2i(3, 5), Vector2i(2, 5), Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2),
	Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(6, 3), Vector2i(6, 4), Vector2i(6, 5),
	Vector2i(6, 6), Vector2i(5, 6), Vector2i(4, 6), Vector2i(3, 6), Vector2i(2, 6), Vector2i(1, 6),
	Vector2i(0, 6), Vector2i(0, 5), Vector2i(0, 4), Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1),
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0),
	Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5),
	Vector2i(3, 5), Vector2i(2, 5), Vector2i(2, 4), Vector2i(2, 3),
]
const SPECS := ["500;1,330,hole;2,200,box;2,330,hole;3,200,box;1,330,hole;3,240,box;1,330,hole;10,120,hole", "500;1,330,hole;3,110,plus;1,400,hole;2,140,plus;1,520,hole;3,140,plus;1,520,hole;10,120,hole;1,300,hole;2,110,plus", "500;1,330,hole;3,110,plus;1,400,hole;2,140,plus;1,520,hole;3,140,plus;1,520,hole;10,120,hole;1,300,hole;2,110,plus"] # the chart (rules/beat_chart.gd `play`): one of them a dodge, by the seed
static var forced := "" # tools try one


static func begin(run, rng: Rng) -> void:
	run.mem = {"laid": false, "spec": forced if forced != "" else str(SPECS[rng.int_range(0, SPECS.size() - 1)])}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, run.mem.spec, "blast", "egg")
