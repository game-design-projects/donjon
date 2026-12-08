extends RefCounted

const Rng = preload("res://src/utils/rng.gd")


static func begin(run, _rng: Rng) -> void:
	run.lasts(3000.0)


static func spawn(_run, _t: float, _rng: Rng, _events: Array) -> void:
	pass
