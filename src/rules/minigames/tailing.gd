## Tailing (the snake's second): it comes in from the edge and then follows your tracks exactly, square for square, slower than
## you walk; its head and the two squares behind it hurt, and its next two squares show. Keep moving and it never catches you, but don't double back over your
## own tracks, where its body is. Stand still and it reaches you.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Kit = preload("res://src/rules/attack_kit.gd")
const Rng = preload("res://src/utils/rng.gd")

const STEP_MS := 360.0 # a square of its crawl
const BODY := 3 # squares that hurt: its head and the two behind
const LEAD := 3 # squares in from the edge before it is on your tracks
const GAP_MS := Vector2(40.0, 105.0) # how long before its head reaches the square you stand on the squares beside it clear (Kit.hold)


static func begin(run, rng: Rng) -> void:
	var edge := []
	for c in Dodge.COLS:
		for r in Dodge.ROWS:
			if (c == 0 or r == 0 or c == Dodge.COLS - 1 or r == Dodge.ROWS - 1) and Kit.reach(Vector2i(c, r), run.soul) >= 3:
				edge.append(Vector2i(c, r))
	var from: Vector2i = rng.pick(edge)
	# the way in: a straight crawl from the edge to where you stood when it began
	var path := [from]
	var c := from
	while c != run.soul:
		c = Kit.toward(c, run.soul)
		path.append(c)
	run.mem = {"path": path, "head": -1, "due": run.t0 + Kit.warn(run, 0.0, 2), "lag": 120.0 * rng.real()}


static func spawn(run, t: float, rng: Rng, _events: Array) -> void:
	var path: Array = run.mem.path
	if path[-1] != run.soul: # you moved: your tracks grow
		if path.size() >= 2 and path[-2] == run.soul and run.mem.head < path.size() - 2:
			path.pop_back() # a step straight back undoes the last of your tracks, as long as it isn't where its head is
		else:
			path.append(run.soul)
	var step := Kit.ms(run, STEP_MS, 220.0)
	var warn := maxf(2.0 * step, Kit.warn(run, 0.0, 2)) # its next two squares show
	while run.mem.head + 1 < path.size() and run.mem.due - warn <= t:
		run.mem.head += 1
		var at: Vector2i = path[run.mem.head]
		var land: float = maxf(run.mem.due, t + warn + (run.mem.lag if run.mem.head == 0 else 0.0)) # a square you only just stepped onto still gets its full warning
		var k := Dodge.index(at.x, at.y)
		var dir: Vector2i = at - (path[run.mem.head - 1] if run.mem.head > 0 else at)
		if at == run.soul:
			Kit.hold(run, t, [k], land - Kit.squeeze_gap(run, GAP_MS.x + (GAP_MS.y - GAP_MS.x) * rng.real()), "venom", 160.0)
		Kit.land(run, t, land, [k], step * BODY, "venom", {"at": k, "mark": "head", "dir": dir if dir != Vector2i.ZERO else Vector2i(0, 1), "shows": warn})
		run.mem.due = land + step
	if run.mem.head + 1 >= path.size() and run.mem.due < t:
		run.mem.due = t # caught up with you: it goes on the moment you do
