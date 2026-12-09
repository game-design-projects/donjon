## Reunion (the splitter's trump): four blobs rush in from the four walls along one row and one column to meet at a point near
## you, every one timed to arrive together, and where they meet it bursts: the squares round the point and its four diagonals
## out to the corners. The point shows from the start; the blobs' squares show as they come. The knight's-move squares from the
## point are never lit. When it presses, a second meeting follows hard on the first.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const LEAD_MS := 520.0 # the point shows this long before the first blob sets off
const RUSH_MS := 760.0 # the blobs' whole run to the point
const BURST_MS := 280.0
const EVERY_MS := 1500.0
const SHOWS_MIN_MS := 380.0
const FIERCE := 1.3
const AXES := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func begin(run, _rng: Rng) -> void:
	run.mem = {"next": run.t0 + 100.0}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	if t < run.mem.next:
		return
	var rush := Kit.ms(run, RUSH_MS, 520.0)
	var lead := Kit.warn(run, LEAD_MS, 2)
	var meetings := 2 if Kit.speed(run) >= FIERCE else 1
	for n in meetings:
		var m := Vector2i(clampi(run.soul.x + rng.int_range(-1, 1), 1, Dodge.COLS - 2), clampi(run.soul.y + rng.int_range(-1, 1), 1, Dodge.ROWS - 2))
		var start := t + lead + n * rush * 0.7
		var burst := start + rush
		for d in AXES:
			var span := m.x if d.x < 0 else (Dodge.COLS - 1 - m.x if d.x > 0 else (m.y if d.y < 0 else Dodge.ROWS - 1 - m.y))
			if span <= 0:
				continue
			var each := rush / span
			var shows := maxf(3.0 * each, SHOWS_MIN_MS)
			for i in span: # the blob's i-th square, `span - i` from the point
				var c: Vector2i = m + d * (span - i)
				var k := Dodge.index(c.x, c.y)
				Kit.land(run, t, start + i * each, [k], each * 1.4, "goo", {"at": k, "mark": "ball", "dir": -d, "shows": shows})
		var cells := Kit.square(m, 1)
		for e in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			cells.append_array(Kit.cells_of(Kit.ray(m + e * 2, e)))
		Kit.land(run, t, burst, cells, BURST_MS, "goo", {"at": Dodge.index(m.x, m.y), "mark": "rock", "mark_warn": true})
		print_verbose("reunion: meeting at %s, burst in %.0f ms" % [m, burst - t])
	run.mem.next = t + Kit.ms(run, EVERY_MS, 1000.0)
