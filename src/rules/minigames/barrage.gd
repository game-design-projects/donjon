## Barrage (the golem's trump): a fist every beat, on the line you are going along, so the clear square is where you were not heading: a staircase. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(6, 4), Vector2i(6, 5),
	Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 5), Vector2i(1, 5), Vector2i(0, 5),
	Vector2i(0, 4), Vector2i(0, 3), Vector2i(0, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
	Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(6, 2), Vector2i(5, 2),
]
static var spec := "500;3,330,hole;6,100,plus;2,330,hole;5,160,plus;10,120,hole"


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, spec, "rock", "fist")
