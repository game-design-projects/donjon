## Keyring (the pickpocket's game, docs/MONSTER_GAMES.md): a lock with a keyhole of a certain shape, its teeth long and short, and
## a ring of keys hanging below it. Point at a key (left and right) and try it (up): the key whose teeth are the keyhole's turns
## the lock (something done right) and another lock is put up; any other jams (a hit). Too long over it and the lock sounds the
## alarm: a hit too. The third lock lost ends it. A higher level has more keys, more teeth, and keys that differ from the right
## one in a single tooth.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const KEYS := [3, 3, 4, 4, 5]
const TEETH := [3, 3, 4, 4, 5]
const DIFF := [2, 2, 1, 1, 1] # how many teeth the wrong keys differ from the right one in, at the least, by level
const CHOOSE_MS := [4300.0, 3900.0, 3600.0, 3300.0, 3100.0] # to choose, by level, divided by tempo()
const CHOOSE_LEAST_MS := 2200.0
const REVEAL_MS := 650.0
const LOST_MOST := 3


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 2
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "lock": [], "keys": [], "right": 0, "point": 0, "phase": "next", "next": run.t0 + 200.0, "lost": 0,
		"chosen": -1, "chosen_at": -1e9, "good": false, "shown": run.t0, "by": run.t0}


static func choose_ms(run) -> float:
	return maxf(CHOOSE_LEAST_MS, CHOOSE_MS[run.level - 1] / run.tempo())


## A new lock and the keys for it: the keyhole's teeth, and `n` keys of which one has just those, the others each differing in at
## least DIFF of them and from each other.
static func _lay(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var teeth: int = TEETH[run.level - 1]
	var lock := []
	for i in teeth:
		lock.append(mem.rng.int_range(1, 3))
	var keys := [lock.duplicate()]
	for tries in 200:
		if keys.size() >= KEYS[run.level - 1]:
			break
		var key: Array = lock.duplicate()
		var spots := []
		for i in teeth:
			spots.append(i)
		mem.rng.shuffle(spots)
		var count: int = DIFF[run.level - 1] + (1 if mem.rng.chance(0.4) and DIFF[run.level - 1] < teeth else 0)
		for s in count:
			var h: int = key[spots[s]]
			key[spots[s]] = (h + mem.rng.int_range(1, 2) - 1) % 3 + 1
		if not keys.has(key):
			keys.append(key)
	mem.rng.shuffle(keys)
	mem.lock = lock
	mem.keys = keys
	mem.right = keys.find(lock)
	mem.point = keys.size() / 2
	mem.chosen = -1
	mem.phase = "choose"
	mem.shown = t
	mem.by = t + choose_ms(run)


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	match mem.phase:
		"next":
			if t < mem.next:
				return
			if t + choose_ms(run) * 0.6 > run.end_t:
				mem.phase = "done"
				return
			_lay(run, t)
		"choose":
			if t >= mem.by:
				_pick(run, t, -1, events)
		"reveal":
			if t >= float(mem.chosen_at) + REVEAL_MS:
				mem.phase = "next"
				mem.next = t


static func _pick(run, t: float, i: int, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.chosen = i
	mem.chosen_at = t
	mem.good = i == mem.right
	mem.phase = "reveal"
	if mem.good:
		run.win(events, 3, "good")
		return
	mem.lost += 1
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a key's jam lands with the next update, like any hit
	if mem.lost >= LOST_MOST:
		run.finish(t, REVEAL_MS)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return true
	if d.x != 0:
		mem.point = clampi(int(mem.point) + d.x, 0, mem.keys.size() - 1)
		run.tell({"type": "sound", "name": "tick"})
	elif d.y < 0:
		_pick(run, t, int(mem.point))
	return true
