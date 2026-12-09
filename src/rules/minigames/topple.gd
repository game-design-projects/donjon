## Topple (the golem's third): it falls the long way, down a column and along the floor, and the clear square is just ahead of its fall. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6),
	Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1),
	Vector2i(6, 0), Vector2i(5, 0), Vector2i(4, 0), Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0),
	Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4), Vector2i(0, 5),
]
static var spec := "500;3,330,hole;5,100,plus;2,330,hole;4,200,plus;11,120,hole"


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, spec, "rock", "rock")
