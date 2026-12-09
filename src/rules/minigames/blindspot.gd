## Blindspot (the gazer's third): it opens its eye and burns everything the eye can see, the whole box, except the squares right
## beside the eye. Get next to it before it burns. Where the eye opens is a few squares from you, a different place each time.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const EVERY_MS := 1700.0
const WARN_MS := 900.0
const HIT_MS := 320.0
const TRAP := 0.0 # how often the eye opens a step from you, with the way off shut first
const TRAP_MS := 260.0
const SHUT_GAP_MS := 60.0
const NEAREST := 1 # steps from you to the nearest square beside the eye
const FURTHEST := 3


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 300.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var warn := Kit.warn(run, WARN_MS, 3)
	run.mem.next = t + Kit.ms(run, EVERY_MS, 800.0)
	var most := mini(FURTHEST, floori((warn - 160.0) / 200.0)) # a step takes 200 ms, and reading it some more
	var soul: Vector2i = run.soul
	var picks := []
	var trap := rng.chance(TRAP) # the eye opens a step from you, and the one square off is shut until a moment before
	for k in Dodge.COLS * Dodge.ROWS:
		var eye := Kit.cell(k)
		var need := maxi(0, absi(soul.x - eye.x) - 1) + maxi(0, absi(soul.y - eye.y) - 1) # steps to the nearest square beside it
		if (need == 1 if trap else need == 2):
			picks.append(eye)
	if picks.is_empty():
		for k in Dodge.COLS * Dodge.ROWS:
			picks.append(Kit.cell(k))
	var eye: Vector2i = rng.pick(picks)
	var rings := {} # what burns, grouped by how many steps it is from the eye's side: each group shows as long as that takes
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Kit.cell(k)
		var n := maxi(0, absi(c.x - eye.x) - 1) + maxi(0, absi(c.y - eye.y) - 1)
		if n >= 1:
			if not rings.has(n):
				rings[n] = []
			rings[n].append(k)
	var near_k := Dodge.index(soul.x, soul.y)
	if trap:
		var hit := t + Kit.warn(run, 0.0, 1) + TRAP_MS
		if Kit.shut(run, t, hit, soul, [near_k], SHUT_GAP_MS, "beam"):
			warn = hit - t
	var first := true
	for d in rings:
		var extra := {}
		if first:
			extra = {"at": Dodge.index(eye.x, eye.y), "mark": "eye", "mark_warn": true}
			first = false
		Kit.land(run, t, t + warn, rings[d], Kit.ms(run, HIT_MS, 220.0), "beam", extra)
	print_verbose("blindspot: the eye opens at %s" % eye)
