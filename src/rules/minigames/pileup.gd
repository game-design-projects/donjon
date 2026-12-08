## Pile-up (the brood mother's game, docs/MONSTER_GAMES.md): her babies are piled on the first of three beds, the biggest at the
## bottom, and have to be moved to the last, one at a time, never a big one on a small one. Left and right take your hands from
## bed to bed (with a baby in them, it goes too); down picks up the top baby of the bed you are at, or puts the one you hold
## down on it. A big one put on a small one topples the pile (a hit), and it is piled up again. All on the last bed: something
## done right, and she piles them up again. Two babies at level 1 and 2, three from level 3; from level 2 the pile topples if you
## are too slow with it.
extends RefCounted

const Rng = preload("res://src/utils/rng.gd")

const LASTS_MS := 9000.0
const BABIES := [2, 2, 3, 3, 3]
const ROUND_MS := [0.0, 8000.0, 9500.0, 8500.0, 7500.0] # how long one pile may take, by level, divided by tempo() (0: no limit)
const ROUND_LEAST_MS := 4500.0
const DONE_MS := 450.0


static func begin(run, _rng: Rng) -> void:
	run.free = true
	run.taps = true
	run.hearts = false
	run.needs = 1
	run.lasts(LASTS_MS)
	print_verbose("pileup: level %d, speed %.2f, tempo %.2f" % [run.level, run.speed(), run.tempo()])
	run.mem = {"stacks": [], "cur": 0, "hand": 0, "origin": 0, "from": run.t0, "done_at": -1e9, "topple_at": -1e9, "pending": false,
		"owed": false, "charged": false, "put_at": -1e9}
	_pile(run, run.t0)


## The babies piled on the first bed, the biggest at the bottom; your hands empty and over it.
static func _pile(run, t: float) -> void:
	var mem: Dictionary = run.mem
	var pile := []
	for s in range(BABIES[run.level - 1], 0, -1):
		pile.append(s)
	mem.stacks = [pile, [], []]
	mem.cur = 0
	mem.hand = 0
	mem.from = t
	mem.pending = false


static func round_ms(run) -> float:
	var base: float = ROUND_MS[run.level - 1]
	return 0.0 if base <= 0.0 else maxf(ROUND_LEAST_MS, base / run.tempo())


static func spawn(run, t: float, _rng: Rng, events: Array) -> void:
	var mem: Dictionary = run.mem
	if mem.owed:
		mem.owed = false
		run.hurt(t, events)
	if mem.pending:
		if t - float(mem.done_at) >= DONE_MS:
			_pile(run, t)
		return
	var limit := round_ms(run)
	if limit > 0.0 and t - float(mem.from) >= limit:
		_topple(run, t, events)
	if t >= run.end_t - 32.0 and not mem.charged and run.wins < run.needs:
		mem.charged = true
		run.iframes = 0.0
		run.hurt(t, events)


static func _topple(run, t: float, events = null) -> void:
	var mem: Dictionary = run.mem
	mem.topple_at = t
	if events != null:
		run.hurt(t, events)
	else:
		mem.owed = true # a key's topple lands with the next update
	_pile(run, t)


## Whether a baby of size `s` may be put on bed `b`.
static func may_put(run, s: int, b: int) -> bool:
	var st: Array = run.mem.stacks[b]
	return st.is_empty() or int(st.back()) > s


static func key(run, d: Vector2i, t: float) -> bool:
	var mem: Dictionary = run.mem
	if mem.stacks.is_empty() or mem.pending:
		return true
	if d.x != 0:
		var to: int = clampi(int(mem.cur) + d.x, 0, 2)
		if to == mem.cur:
			run.tell({"type": "sound", "name": "bump"})
		else:
			mem.cur = to
			run.tell({"type": "sound", "name": "tick"})
		return true
	if d.y < 0:
		run.tell({"type": "sound", "name": "bump"})
		return true
	var st: Array = mem.stacks[mem.cur]
	if mem.hand == 0:
		if st.is_empty():
			run.tell({"type": "sound", "name": "bump"})
			return true
		mem.hand = st.pop_back()
		mem.origin = mem.cur
		run.tell({"type": "sound", "name": "tick"})
		return true
	if not may_put(run, int(mem.hand), int(mem.cur)):
		_topple(run, t)
		return true
	st.append(mem.hand)
	mem.hand = 0
	mem.put_at = t
	run.tell({"type": "sound", "name": "hit"})
	if mem.stacks[2].size() == BABIES[run.level - 1]:
		mem.pending = true
		mem.done_at = t
		run.win(null, 3, "good")
	return true


## The pile as it stands with the baby in your hand put back where it came from.
static func settled(run) -> Array:
	var out := []
	for st in run.mem.stacks:
		out.append(st.duplicate())
	if run.mem.hand > 0:
		out[run.mem.origin].append(run.mem.hand)
	return out


## The best next move from `stacks` to the last bed holding everything, as [from, to]; [] when it is done.
static func next_move(stacks: Array, n: int) -> Array:
	var goal := str([[], [], range(n, 0, -1)])
	var start := str(stacks)
	if start == goal:
		return []
	var seen := {start: true}
	var queue := [[stacks, []]]
	while not queue.is_empty():
		var s: Array = queue.pop_front()
		for a in 3:
			if s[0][a].is_empty():
				continue
			var top: int = s[0][a].back()
			for b in 3:
				if a == b or (not s[0][b].is_empty() and int(s[0][b].back()) < top):
					continue
				var nx: Array = []
				for st in s[0]:
					nx.append(st.duplicate())
				nx[a].pop_back()
				nx[b].append(top)
				var first: Array = s[1] if not s[1].is_empty() else [a, b]
				var k := str(nx)
				if k == goal:
					return first
				if not seen.has(k):
					seen[k] = true
					queue.append([nx, first])
	return []
