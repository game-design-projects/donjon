## Swarm (the brood mother's second): the flock swoops back and forth across the box in a zig-zag and the dark gap in it is where it has just been; a run of quick swoops, then a long flight.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1),
	Vector2i(5, 1), Vector2i(4, 1), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(1, 2),
	Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5),
	Vector2i(5, 5), Vector2i(5, 4), Vector2i(5, 3), Vector2i(4, 3), Vector2i(3, 3), Vector2i(2, 3),
]
static var spec := "500;2,330,hole;5,100,plus;4,160,plus;3,200,plus;10,120,hole"


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, spec, "bolt", "arrow")
