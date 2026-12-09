## Blindspot (the gazer's third): it opens its eye and burns everything the eye can see, the whole box, except the squares right
## beside the eye. Get next to it before it burns. Where the eye opens is a few squares from you, a different place each time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const EVERY_MS := 1700.0
const WARN_MS := 900.0
const HIT_MS := 320.0
const NEAREST := 1 # steps from you to the nearest square beside the eye
const FURTHEST := 3


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 300.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var warn := Kit.warn(run, WARN_MS, 3)
	run.mem.next = t + Kit.ms(run, EVERY_MS, 1100.0)
	var most := mini(FURTHEST, floori((warn - 160.0) / 200.0)) # a step takes 200 ms, and reading it some more
	var soul: Vector2i = run.soul
	var picks := []
	for k in Dodge.COLS * Dodge.ROWS:
		var eye := Kit.cell(k)
		var need := maxi(0, absi(soul.x - eye.x) - 1) + maxi(0, absi(soul.y - eye.y) - 1) # steps to the nearest square beside it
		if need >= NEAREST and need <= most:
			picks.append(eye)
	if picks.is_empty():
		for k in Dodge.COLS * Dodge.ROWS:
			picks.append(Kit.cell(k))
	var eye: Vector2i = rng.pick(picks)
	var cells := []
	for k in Dodge.COLS * Dodge.ROWS:
		if Kit.reach(Kit.cell(k), eye) >= 2:
			cells.append(k)
	run.add_hazard(t, cells, warn, Kit.ms(run, HIT_MS, 220.0), "beam", {"at": Dodge.index(eye.x, eye.y), "mark": "eye", "mark_warn": true})
	print_verbose("blindspot: the eye opens at %s, %d squares burn" % [eye, cells.size()])
