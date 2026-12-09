## Constrict (the cobra's trump): it coils round a square near you. Ring after ring of its body closes in, outermost first, each
## ring shown a beat before it takes, and stays tight until the whole coil lets go. The one square at the heart is never taken.
## Be in it, or beside it, when the last ring comes; the heart is two or three steps from you at the start.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const RING_MS := 270.0 # between one ring and the next
const WARN_MS := 540.0
const HOLD_MS := 600.0
const GAP_MS := 400.0
const RINGS := 4 # the outermost ring that closes, in steps from the heart: it and everything beyond go first


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 200.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var step := Kit.ms(run, RING_MS, 250.0)
	var warn := Kit.warn(run, WARN_MS, 2)
	var soul: Vector2i = run.soul
	var near := []
	for k in Dodge.COLS * Dodge.ROWS:
		var c := Kit.cell(k)
		var d := absi(c.x - soul.x) + absi(c.y - soul.y)
		if d >= 2 and d <= 3:
			near.append(k)
	var heart := Kit.cell(rng.pick(near))
	var top := RINGS
	var first := t + warn
	var last := first + (top - 1) * step
	var done := last + Kit.ms(run, HOLD_MS, 400.0)
	for i in top: # ring `top - i` steps from the heart goes at the i-th beat (the first takes everything beyond it too)
		var ring := top - i
		var cells := []
		for k in Dodge.COLS * Dodge.ROWS:
			var c := Kit.cell(k)
			var d := absi(c.x - heart.x) + absi(c.y - heart.y)
			if d == ring or (i == 0 and d > ring):
				cells.append(k)
		var hit := first + i * step
		Kit.land(run, t, hit, cells, done - hit, "venom")
	run.add_hazard(t, [], 0.0, done - t, "venom", {"at": Dodge.index(heart.x, heart.y), "mark": "head", "mark_warn": true, "dir": Vector2i(0, 1)})
	run.mem.next = done + Kit.ms(run, GAP_MS, 250.0)
	print_verbose("constrict: coils round %s, %d rings" % [heart, top])
