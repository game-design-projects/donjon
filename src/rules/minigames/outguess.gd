## Outguess (the twinhead's game, docs/MONSTER_GAMES.md): its two heads bite at you by habit, one or the other in a pattern that
## goes round: left, left, right, left, left, right... First they bite the air, harmless, for a round and a half, so you can see
## the habit; then the same pattern goes on for real. You hold a guard to the left or the right (the arrows put it there, and it
## stays). A real bite on the side you guard: something done right. On the other: a hit. The third miss ends it. A higher level
## has a longer habit and quicker bites.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 8600.0
const HABIT := [2, 3, 3, 4, 5] # how many bites it goes round in, by level
const BITE_MS := [650.0, 600.0, 560.0, 520.0, 480.0] # from one bite to the next, by level, divided by tempo()
const BITE_LEAST_MS := 400.0
const SWING_MS := 260.0 # a bite's lunge before it lands
const FIRST_MS := 500.0
const MISSES := 3


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 3
	run.lasts(LASTS_MS)
	var n: int = HABIT[run.level - 1]
	var r := Rng.new(rng.int_range(1, 1 << 30))
	var habit := []
	for tries in 40:
		habit = []
		for i in n:
			habit.append(r.int_range(0, 1))
		if habit.has(0) and habit.has(1) and _shortest(habit) == n:
			break
	if not (habit.has(0) and habit.has(1)):
		habit = [0, 1]
	var show: int = habit.size() + (habit.size() + 1) / 2
	run.mem = {"habit": habit, "show": show, "guard": -1, "landed": 0, "start": run.t0 + FIRST_MS, "result": "", "result_at": -1e9, "misses": 0, "side_at": -1e9}


## The length of the shortest repeating pattern that `habit` is a whole number of (so a habit that is two of a shorter one is not a long one).
static func _shortest(habit: Array) -> int:
	for n in range(1, habit.size() + 1):
		if habit.size() % n != 0:
			continue
		var ok := true
		for i in habit.size():
			if habit[i] != habit[i % n]:
				ok = false
				break
		if ok:
			return n
	return habit.size()


static func bite_ms(run) -> float:
	return maxf(BITE_LEAST_MS, BITE_MS[run.level - 1] / run.tempo())


static func side_of(run, k: int) -> int:
	return int(run.mem.habit[k % run.mem.habit.size()])


static func land_at(run, k: int) -> float:
	return float(run.mem.start) + bite_ms(run) * float(k) + SWING_MS


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	var k: int = mem.landed
	if t < land_at(run, k):
		return
	if land_at(run, k) + bite_ms(run) > run.end_t + 200.0:
		return
	mem.landed = k + 1
	mem.last_side = side_of(run, k)
	mem.last_at = t
	mem.last_real = k >= int(mem.show)
	if not mem.last_real:
		events.append({"type": "sound", "name": "tick"})
		return
	if int(mem.guard) == side_of(run, k):
		mem.result = "block"
		mem.result_at = t
		run.win(events, 3, "good")
	else:
		mem.result = "bitten"
		mem.result_at = t
		mem.misses = int(mem.misses) + 1
		run.hurt(t, events)
		if mem.misses >= MISSES:
			run.finish(t)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if not mem.has("guard") or d.x == 0:
		return true
	var side: int = 0 if d.x < 0 else 1
	if side != int(mem.guard):
		mem.guard = side
		mem.side_at = t
		run.tell({"type": "sound", "name": "tick"})
	return true
