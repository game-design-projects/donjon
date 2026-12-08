## Barricade (the spitter's trump, docs/MONSTER_GAMES.md): crates stand in a row across the box (row 5), and the spitter hangs a
## glob over a lane at the top: it will come down that lane, and a lane with a crate in it stops it (the crate is eaten: something
## done right, and another crate is put down somewhere else). A lane without one lets it through to the floor: a hit. You walk the
## box and push a crate along its row by walking into it from the side (it moves a square; it can't be pushed into another crate
## or off the box, and up and down don't push). The third glob let through ends it. A higher level hangs globs quicker, two
## at once, over lanes further from the crates.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ROW := 5 # the crates' row
const WARN_MS := [3200.0, 3100.0, 3000.0, 2900.0, 2800.0] # from the glob hanging to it coming down, by level, divided by tempo()
const WARN_LEAST_MS := 1900.0
const GAP_MS := [2000.0, 2000.0, 1900.0, 1850.0, 1800.0] # the least time between one glob hanging and the next, by level
const SIMUL := [2, 2, 2, 3, 3] # globs hanging at once, by level
const CRATES := [2, 2, 3, 3, 3] # crates standing, by level
const REACH := [2, 2, 3, 3, 4] # the most squares a crate has to be pushed, by level
const FALL_MS := 320.0 # a glob coming down: shown this long
const NEW_CRATE_MS := 800.0
const LET_THROUGH_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.soul = Vector2i(3, 6)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "crates": {}, "lanes": [], "next": run.t0 + 900.0, "respawn": [], "through": 0,
		"eaten": [], "splat": [], "pushed_at": -1e9}
	var placed := 0
	for tries in 60:
		if placed >= CRATES[run.level - 1]:
			break
		var c: int = run.mem.rng.int_range(1, 5) # none in a corner column: nobody could stand behind it
		if not run.mem.crates.has(c) and not run.mem.crates.has(c - 1) and not run.mem.crates.has(c + 1):
			run.mem.crates[c] = true
			placed += 1


static func warn_ms(run) -> float:
	return maxf(WARN_LEAST_MS, WARN_MS[run.level - 1] / run.tempo())


## Whether a crate at `cx` can be pushed to lane `c`: nothing between, room to stand behind it, and not further than the level asks.
static func can_push(run, crates: Dictionary, cx: int, c: int) -> bool:
	var dir: int = signi(c - cx)
	if dir == 0 or absi(c - cx) > REACH[run.level - 1]:
		return false
	var behind: int = cx - dir
	if behind < 0 or behind > 6 or crates.has(behind):
		return false
	for k in range(cx + dir, c + dir, dir):
		if crates.has(k):
			return false
	return true


static func _lane_cols(mem: Dictionary) -> Array:
	return mem.lanes.map(func(l): return l.col)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	# crates put down
	for i in range(mem.respawn.size() - 1, -1, -1):
		if t >= mem.respawn[i]:
			var options := []
			var lanes := _lane_cols(mem)
			for c in range(1, 6):
				if not mem.crates.has(c) and not mem.crates.has(c - 1) and not mem.crates.has(c + 1) and not lanes.has(c) and not (run.soul.x == c and run.soul.y == ROW):
					options.append(c)
			if options.is_empty():
				mem.respawn[i] = t + 300.0
			else:
				mem.crates[mem.rng.pick(options)] = true
				mem.respawn.remove_at(i)
	# globs coming down
	for l in mem.lanes.duplicate():
		if t < l.hit_at:
			continue
		mem.lanes.erase(l)
		if mem.crates.has(l.col):
			mem.crates.erase(l.col)
			mem.eaten.append([l.col, t])
			mem.respawn.append(t + NEW_CRATE_MS)
			run.win(events, 2, "good")
		else:
			mem.splat.append([l.col, t])
			mem.through += 1
			run.hurt(t, events)
			if mem.through >= LET_THROUGH_MOST:
				run.finish(t)
				mem.next = INF
	# a new glob over a lane some crate can be pushed to
	if mem.lanes.size() < SIMUL[run.level - 1] and t >= mem.next and t + warn_ms(run) < run.end_t:
		var lanes := _lane_cols(mem)
		var options := []
		for c in 7:
			if lanes.has(c) or mem.crates.has(c):
				continue
			for cx in mem.crates:
				if not lanes.has(cx) and can_push(run, mem.crates, cx, c):
					options.append(c)
					break
		if options.is_empty():
			mem.next = t + 300.0
		else:
			var c: int = mem.rng.pick(options)
			mem.lanes.append({"col": c, "warn_at": t, "hit_at": t + warn_ms(run)})
			mem.next = t + GAP_MS[run.level - 1]


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("crates"):
		return true
	var to: Vector2i = run.soul + d
	if not Dodge.in_box(to.x, to.y):
		return true
	if to.y == ROW and mem.crates.has(to.x):
		var dest: int = to.x + d.x
		if d.x == 0 or dest < 0 or dest > 6 or mem.crates.has(dest):
			run.tell({"type": "sound", "name": "bump"})
			return true
		mem.crates.erase(to.x)
		mem.crates[dest] = true
		mem.pushed_at = t
		run.tell({"type": "sound", "name": "tick"})
	run.move(d.x, d.y, t)
	return true


## The first step of a shortest walk from `from` to `to` round the crates (as a key), "" when there is none or it is there.
static func step_toward(crates: Dictionary, from: Vector2i, to: Vector2i) -> String:
	if from == to:
		return ""
	var dirs := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
	var first := {from: ""}
	var queue := [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for name in dirs:
			var n: Vector2i = c + dirs[name]
			if not Dodge.in_box(n.x, n.y) or first.has(n) or (n.y == ROW and crates.has(n.x)):
				continue
			first[n] = first[c] if first[c] != "" else name
			if n == to:
				return first[n]
			queue.append(n)
	return ""
