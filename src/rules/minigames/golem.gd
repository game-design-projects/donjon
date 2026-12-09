## Golem (the signature): fists come down on the beat and the one place not hit is the square it has just left, marching. A fixed chart (rules/beat_chart.gd).
extends RefCounted

const Chart = preload("res://src/rules/beat_chart.gd")
const Rng = preload("res://src/utils/rng.gd")

const ROUTE := [
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5),
	Vector2i(3, 5), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 6), Vector2i(6, 5),
	Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(5, 2), Vector2i(4, 2), Vector2i(4, 1),
	Vector2i(4, 0), Vector2i(3, 0), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1),
]
static var spec := "500;4,330,hole;3,110,plus;2,330,hole;6,120,plus;11,120,hole"


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.play(run, t, ROUTE, spec, "rock", "fist")
