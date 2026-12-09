## Embrace (the brood mother's trump): the mother hops round the box and her babies circle her, so the square that is clear goes round the ring of sixteen, quicker every lap. A fixed chart.
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(3, 2), Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(5, 2),
	Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 5),
	Vector2i(1, 5), Vector2i(1, 4), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 1),
	Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(5, 2), Vector2i(5, 3), Vector2i(6, 3),
]
static var spec := "500;2,330,hole;6,100,plus;1,330,hole;4,160,plus;11,120,hole"


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, spec, "rock", "egg")
