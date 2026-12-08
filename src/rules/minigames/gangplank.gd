## Gangplank (the captain's trump, docs/MONSTER_GAMES.md): you stand on a plank across the middle of the box and his crew board
## it from the ends, one at a time. A crewman walks up to you and, next to you, winds up for a moment and shoves you a square
## along the plank. Press toward one next to you first and you shove him: a square back, and he is stunned a while. Press toward
## empty plank and you step. A crewman shoved off the end of the plank: something done right. You off the end (shoved or
## stepping): a hit, and you are back in the middle; the third ends it. A higher level has quicker, harder-shoving crew, from
## both ends, two at once.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const ROW := 3
const MIDDLE := 3
const NEEDS := [2, 2, 3, 3, 3]
const MOST := [1, 1, 1, 2, 2] # crew on the plank at once, by level
const STEP_MS := [500.0, 470.0, 440.0, 410.0, 380.0] # a crewman's step, by level, divided by tempo()
const STEP_LEAST_MS := 230.0
const GRAB_MS := [750.0, 700.0, 650.0, 600.0, 560.0] # from reaching you to his shove, by level, divided by tempo()
const GRAB_LEAST_MS := 380.0
const STUN_MS := 750.0
const REST_MS := 320.0 # after shoving you, before he winds up again
const BOARD_MS := 800.0 # from one crewman gone to the next boarding
const FALLS := 3


static func begin(run, rng: Rng) -> void:
	run.taps = true
	run.hearts = false
	run.needs = NEEDS[run.level - 1]
	run.lasts(LASTS_MS)
	print_verbose("gangplank: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.soul = Vector2i(MIDDLE, ROW)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "crew": [], "board_at": run.t0 + 700.0, "falls": 0, "fall_at": -1e9, "fell_at": -1e9,
		"fell": Vector2i(-1, -1), "shoved_at": -1e9, "owed": false, "charged": false, "last_side": 1}


static func step_ms(run) -> float:
	return maxf(STEP_LEAST_MS, STEP_MS[run.level - 1] / run.tempo())


static func grab_ms(run) -> float:
	return maxf(GRAB_LEAST_MS, GRAB_MS[run.level - 1] / run.tempo())


static func crew_at(run, x: int) -> int:
	for i in run.mem.crew.size():
		if run.mem.crew[i].x == x:
			return i
	return -1


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.crew.size() < MOST[run.level - 1] and t >= mem.board_at:
		_board(run, t)
	for c in mem.crew.duplicate():
		if not mem.crew.has(c) or t < c.stun_end:
			continue
		var dx: int = run.soul.x - c.x
		if absi(dx) == 1:
			if c.wind_end < 0.0 and t >= c.rest_end:
				c.wind_end = t + grab_ms(run)
			elif c.wind_end >= 0.0 and t >= c.wind_end:
				c.wind_end = -1.0
				c.rest_end = t + REST_MS
				mem.shoved_at = t
				_push_you(run, signi(dx), t, events)
				if run.soul.x < 0:
					break
		else:
			c.wind_end = -1.0
			if t >= c.next_step and crew_at(run, c.x + signi(dx)) < 0:
				c.x += signi(dx)
				c.next_step = t + step_ms(run)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs and mem.falls == 0:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func _board(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var side := 1
	if run.level == 3:
		side = 1 if mem.rng.chance(0.5) else -1
	elif run.level >= 4:
		side = -int(mem.last_side) if not mem.crew.is_empty() or mem.rng.chance(0.3) else (1 if mem.rng.chance(0.5) else -1)
	var x: int = 6 if side > 0 else 0
	if crew_at(run, x) >= 0 or run.soul.x == x:
		mem.board_at = t + 300.0
		return
	mem.last_side = side
	print_verbose("gangplank: a crewman boards at %d" % x)
	mem.crew.append({"x": x, "side": side, "next_step": t + step_ms(run), "wind_end": -1.0, "stun_end": 0.0, "rest_end": 0.0})
	mem.board_at = t + BOARD_MS


## A crewman goes a square `dir` along the plank; whoever stands there is pushed on first. Off the end: he is in the sea.
static func _push_crew(run, c: Dictionary, dir: int, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	var to: int = c.x + dir
	if to < 0 or to > 6:
		mem.crew.erase(c)
		mem.fell_at = t
		mem.fell = Vector2i(c.x, ROW)
		mem.board_at = t + BOARD_MS
		run.win(events, 4, "good")
		return
	var other := crew_at(run, to)
	if other >= 0:
		_push_crew(run, mem.crew[other], dir, t, events)
	c.x = to
	c.wind_end = -1.0
	c.stun_end = t + STUN_MS


## You are shoved a square `dir` along the plank; a crewman there goes on first. Off the end: you are in the sea.
static func _push_you(run, dir: int, t: float, events = null) -> void:
	var to: int = run.soul.x + dir
	if to < 0 or to > 6:
		_fall(run, t, events)
		return
	var other := crew_at(run, to)
	if other >= 0:
		_push_crew(run, run.mem.crew[other], dir, t, events)
	run.soul = Vector2i(to, ROW)


static func _fall(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.fall_at = t
	mem.falls += 1
	run.soul = Vector2i(-1, ROW) if run.soul.x < 3 else Vector2i(7, ROW)
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a step off the end lands its hit with the next update
	run.soul = Vector2i(MIDDLE, ROW)
	mem.crew = []
	mem.board_at = t + BOARD_MS * 1.6
	if mem.falls >= FALLS:
		run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("crew"):
		return true
	if d.x == 0:
		run.tell({"type": "sound", "name": "bump"})
		return true
	var next: int = run.soul.x + d.x
	var i := crew_at(run, next)
	if i >= 0:
		_push_crew(run, mem.crew[i], d.x, t)
		run.tell({"type": "sound", "name": "hit"})
	elif next < 0 or next > 6:
		_fall(run, t)
	else:
		run.soul = Vector2i(next, ROW)
	return true
