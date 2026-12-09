## Breakers (the tide's third): waves rush up the columns and pull back, one after another; the dry square runs up a column and down the next. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(4, 5),
	Vector2i(4, 4), Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(4, 0), Vector2i(5, 0),
	Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6),
	Vector2i(6, 6), Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1),
]
static var spec := "500;2,330,hole;3,160,plus;5,160,plus;2,330,hole;10,120,hole"


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, spec, "wave", "mound")
