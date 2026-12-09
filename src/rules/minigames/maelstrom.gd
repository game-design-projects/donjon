## Maelstrom (the tide's trump): the box is water and only the eye of the whirlpool is dark, two squares of it, going round the middle
## (inside, then out, then in again) a square a beat, quicker and quicker: stay in the eye. A fixed chart (rules/chart.gd).
extends RefCounted

const Chart = preload("res://src/rules/chart.gd")
const Rng = preload("res://src/utils/rng.gd")

# round the middle: the ring of eight, out to the ring of sixteen, and in again
const ROUTE := [
	Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 4), Vector2i(3, 4), Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 2),
	Vector2i(4, 2), Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(4, 5), Vector2i(3, 5), Vector2i(2, 5),
	Vector2i(1, 5), Vector2i(1, 4), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1),
]


static func begin(run, _rng: Rng) -> void:
	run.mem = {"laid": false}


static func spawn(run, t: float, _rng: Rng, _events: Array) -> void:
	if run.mem.laid:
		return
	run.mem.laid = true
	Chart.chain(run, t, ROUTE, 700.0, Chart.gaps(8, 420.0, 15), "hole", "wave", {})
