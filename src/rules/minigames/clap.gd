## Clap (the golem's second): the hands close in from both walls, round and back across; the clear square is between them. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(2, 3), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1), Vector2i(1, 0),
	Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(5, 1), Vector2i(5, 2),
	Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6), Vector2i(4, 6), Vector2i(3, 6),
	Vector2i(2, 6), Vector2i(1, 6), Vector2i(1, 5), Vector2i(1, 4), Vector2i(1, 3), Vector2i(2, 3),
]
static var spec := "500;4,330,hole;5,110,plus;4,240,plus;10,120,hole"


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, spec, "rock", "hand")
