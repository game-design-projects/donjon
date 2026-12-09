## Switch (the pickpocket's trump): a square lights with a crosshair on it and an arrow on a neighbour, and a moment later the
## floor swaps you onto the crosshair. The squares round you there spring, all but the one the arrow marked: step to it as you
## land. Then it picks another square.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const PREVIEW_MS := 560.0 # the marked square shows this long before you are swapped onto it
const SPRING_WARN_MS := 330.0
const HIT_MS := 300.0
const REST_MS := 60.0
const NEAR := 2 # the least distance (king's steps) it sends you
const FAR := 4


static func begin(run, rng: Rng) -> void:
	run.mem = {"next": run.t0 + 150.0 + rng.int_range(0, 400), "to": Vector2i(-1, -1), "door": Vector2i.ZERO, "swap": -1.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	if m.swap >= 0.0:
		if t < m.swap:
			return
		m.swap = -1.0
		var to: Vector2i = m.to
		run.soul = to # swapped; the traps spring around where you land
		var warn := Kit.warn(run, SPRING_WARN_MS, 1)
		var ring := Kit.square(to, 1)
		ring.erase(Dodge.index(to.x + m.door.x, to.y + m.door.y))
		Kit.land(run, t, t + warn, ring, HIT_MS, "blast", {"at": Dodge.index(to.x, to.y), "mark": "crosshair", "mark_warn": true})
		m.next = t + warn + HIT_MS + Kit.ms(run, REST_MS, 100.0)
		return
	if t < m.next:
		return
	var picks := []
	for r in Dodge.ROWS:
		for c in Dodge.COLS:
			var d := Kit.reach(Vector2i(c, r), run.soul)
			if d >= NEAR and d <= FAR and not run.blocked.has(Dodge.index(c, r)):
				picks.append(Vector2i(c, r))
	var to: Vector2i = rng.pick(picks)
	var doors := []
	for d in Kit.DIRS:
		if Dodge.in_box(to.x + d.x, to.y + d.y):
			doors.append(d)
	var door: Vector2i = rng.pick(doors)
	var preview := Kit.ms(run, PREVIEW_MS, 420.0)
	Kit.land(run, t, t, [], preview, "mark", {"at": Dodge.index(to.x, to.y), "mark": "crosshair", "mark_warn": true})
	Kit.land(run, t, t, [], preview, "mark", {"at": Dodge.index(to.x + door.x, to.y + door.y), "mark": "arrow", "dir": door, "mark_warn": true})
	m.to = to
	m.door = door
	m.swap = t + preview
