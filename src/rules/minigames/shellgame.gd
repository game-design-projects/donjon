## Shell game (the pickpocket's second): three cups stand in the box and a ball shows under one of them. Then the cups
## shuffle, two of them swapping places, and swap again. The cup the ball is under blows up, on its own square and the four diagonal to it, and again a moment later on the four beside it (not its own). Follow
## the ball and be out of its square when it goes.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const SHOW_MS := 200.0 # the ball under its cup
const SWAP_MS := 230.0 # a shuffle
const SWAPS := 1
const SWAPS_FIERCE := 2
const FIERCE := 1.25
const BOOM_WARN_MS := 380.0
const HIT_MS := 300.0
const REST_MS := 150.0
const TWICE_MS := 340.0 # and it blows again, as a plus, this long after
const FOLLOWED := 0.9 # how often the ball is under the cup nearest you


static func begin(run, rng: Rng) -> void:
	run.mem = {"phase": "rest", "next": run.t0 + 100.0 + rng.int_range(0, 400), "cups": [], "ball": 0, "swaps": 0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var m: Dictionary = run.mem
	if t < m.next:
		return
	var cups: Array = m.cups
	var swap := Kit.ms(run, SWAP_MS, 190.0)
	match m.phase:
		"rest":
			m.cups = _cups(run, rng)
			m.ball = 0 if rng.chance(FOLLOWED) else rng.int_range(1, 2)
			m.phase = "show"
			var show := Kit.ms(run, SHOW_MS, 180.0)
			_cups_stand(run, t, m.cups, show, m.ball)
			m.next = t + show
		"show", "swap":
			if m.phase == "show":
				m.swaps = 0
			if m.swaps < (SWAPS_FIERCE if Kit.speed(run) >= FIERCE else SWAPS):
				var a := rng.int_range(0, 2)
				var b := (a + rng.int_range(1, 2)) % 3
				var tmp: Vector2i = cups[a]
				cups[a] = cups[b]
				cups[b] = tmp
				if m.ball == a:
					m.ball = b
				elif m.ball == b:
					m.ball = a
				m.swaps += 1
				m.phase = "swap"
				_cups_stand(run, t, cups, swap, -1)
				m.next = t + swap
			else:
				var at: Vector2i = cups[m.ball]
				var warn := Kit.warn(run, BOOM_WARN_MS, 1)
				Kit.land(run, t, t + warn, Kit.cells_of([at, at + Vector2i(1, 1), at + Vector2i(-1, 1), at + Vector2i(1, -1), at + Vector2i(-1, -1)]), HIT_MS, "blast", {"at": Dodge.index(at.x, at.y), "mark": "cup", "mark_warn": true})
				for i in 3:
					if i != m.ball:
						var c: Vector2i = cups[i]
						Kit.land(run, t, t, [], warn + HIT_MS, "mark", {"at": Dodge.index(c.x, c.y), "mark": "cup", "mark_warn": true})
				Kit.land(run, t, t + warn + Kit.ms(run, TWICE_MS, 240.0), Kit.cells_of([at + Vector2i(1, 0), at + Vector2i(-1, 0), at + Vector2i(0, 1), at + Vector2i(0, -1)]), HIT_MS, "blast", {"at": Dodge.index(at.x, at.y), "mark": "cup", "mark_warn": true})
				m.phase = "rest"
				m.next = t + warn + Kit.ms(run, TWICE_MS, 240.0) + HIT_MS + Kit.ms(run, REST_MS, 100.0)


## Where the three cups stand: the first on a diagonal from you, so its blast reaches you; the
## other two far from you and from each other, so that their blasts miss. All inside the box, so a blast is a whole 3x3.
static func _cups(run, rng: Rng) -> Array:
	var offset: Vector2i = [Vector2i(0, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)][rng.int_range(0, 4)]
	var near := Vector2i(clampi(run.soul.x + offset.x, 1, Dodge.COLS - 2), clampi(run.soul.y + offset.y, 1, Dodge.ROWS - 2))
	var out := [near]
	var tries := 0
	while out.size() < 3 and tries < 60:
		tries += 1
		var c := Vector2i(rng.int_range(1, Dodge.COLS - 2), rng.int_range(1, Dodge.ROWS - 2))
		var far := Kit.reach(c, run.soul) >= 3 if out.size() > 0 else true
		for o in out:
			far = far and Kit.reach(c, o) >= 3
		if far:
			out.append(c)
	while out.size() < 3: # a corner of the box is always three clear of the others
		out.append(Vector2i(1 if out.size() == 1 else Dodge.COLS - 2, Dodge.ROWS - 2 if run.soul.y < 3 else 1))
	return out


## The three cups drawn for `ms`; `ball` (an index) shows its ball instead of a cup, -1 for none.
static func _cups_stand(run, t: float, cups: Array, ms: float, ball: int) -> void:
	for i in 3:
		var c: Vector2i = cups[i]
		Kit.land(run, t, t, [], ms, "mark", {"at": Dodge.index(c.x, c.y), "mark": "ball" if i == ball else "cup", "mark_warn": true})
