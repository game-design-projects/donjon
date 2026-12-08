## Shell game (the bandit's trump, docs/MONSTER_GAMES.md): cups stand in a row across the middle of the box. One is lifted to show
## the coin under it, and set down; then the bandit swaps them round, two at a time, a swap after another. When they stop, a hand
## points at the middle cup: left and right move it, up or down lifts the cup it points at. The coin: something done right.
## An empty cup: a hit. Waiting too long to choose: a hit too. Then another round. A higher level has more cups (three, four,
## five) and more and quicker swaps.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const ROW := 3
const LASTS_MS := 9000.0
const CUPS := [3, 3, 4, 4, 5]
const SWAPS := [3, 4, 5, 6, 7]
const SWAP_MS := [520.0, 470.0, 420.0, 380.0, 340.0] # by level, divided by tempo()
const SWAP_LEAST_MS := 230.0
const SHOW_MS := 800.0 # the coin is shown this long
const CHOOSE_MS := 2600.0 # to choose, divided by tempo()
const CHOOSE_LEAST_MS := 1500.0
const REVEAL_MS := 650.0 # the cup stays up this long after a choice


static func begin(run, rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	run.mem = {"rng": Rng.new(rng.int_range(1, 1 << 30)), "phase": "next", "next": run.t0 + 150.0, "slots": [], "coin": 0, "swaps": [],
		"point": 0, "chosen": -1, "chosen_at": -1e9, "good": false}


## The cups' places across the box, for `n` cups: columns, evenly spread.
static func places(n: int) -> Array:
	match n:
		3: return [1.5, 3.0, 4.5]
		4: return [0.75, 2.25, 3.75, 5.25]
		_: return [0.5, 1.75, 3.0, 4.25, 5.5]


static func swap_ms(run) -> float:
	return maxf(SWAP_LEAST_MS, SWAP_MS[run.level - 1] / run.tempo())


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.get("owed", false):
		mem.owed = false
		run.hurt(t, events)
	match mem.phase:
		"next":
			if t < mem.next:
				return
			var n: int = CUPS[run.level - 1]
			var total: float = SHOW_MS + SWAPS[run.level - 1] * swap_ms(run) + 600.0
			if t + total > run.end_t:
				mem.phase = "done"
				return
			# slots[i]: which place cup i stands at; the coin is under cup `coin`
			var slots := []
			for i in n:
				slots.append(i)
			mem.slots = slots
			mem.coin = mem.rng.int_range(0, n - 1)
			var swaps := []
			var at: float = t + SHOW_MS
			for i in SWAPS[run.level - 1]:
				var a: int = mem.rng.int_range(0, n - 1)
				var b: int = (a + mem.rng.int_range(1, n - 1)) % n
				swaps.append({"a": a, "b": b, "from": at, "to": at + swap_ms(run)})
				at += swap_ms(run)
			mem.swaps = swaps
			mem.shown = t
			mem.choose_from = at
			mem.choose_by = at + maxf(CHOOSE_LEAST_MS, CHOOSE_MS / run.tempo())
			mem.point = (n - 1) / 2
			mem.chosen = -1
			mem.phase = "shuffle"
		"shuffle":
			# the swaps take place, in order (cups a and b trade places)
			while not mem.swaps.is_empty() and t >= mem.swaps[0].to:
				var s: Dictionary = mem.swaps.pop_front()
				var ia: int = mem.slots.find(s.a)
				var ib: int = mem.slots.find(s.b)
				mem.slots[ia] = s.b
				mem.slots[ib] = s.a
				mem.done_swaps = int(mem.get("done_swaps", 0)) + 1
			if mem.swaps.is_empty() and t >= mem.choose_from:
				mem.phase = "choose"
				events.append({"type": "sound", "name": "tick"})
		"choose":
			if t >= mem.choose_by:
				_choose(run, t, -1, events) # too slow: the bandit lifts nothing for you
		"reveal":
			if t >= float(mem.chosen_at) + REVEAL_MS:
				mem.phase = "next"
				mem.next = t


## Which place the cup with the coin stands at now (after the swaps done so far).
static func coin_place(run) -> int:
	return run.mem.slots.find(run.mem.coin)


static func _choose(run, t: float, place: int, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.chosen = place
	mem.chosen_at = t
	mem.good = place == coin_place(run)
	mem.phase = "reveal"
	if mem.good:
		run.win(events, 1, "good")
	elif events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a key's miss lands with the next update, like any hit (rules/mini_demo.gd watches for it there)


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "choose":
		return true
	if d.x != 0:
		mem.point = clampi(int(mem.point) + d.x, 0, mem.slots.size() - 1)
		run.tell({"type": "sound", "name": "tick"})
	else:
		_choose(run, t, int(mem.point))
	return true
