## Pile-up's bot: the shortest way to the last bed (Pileup.next_move): to the bed to lift from, lift, to the bed to put down on, put
## down. Its slip (the WATCH card's mistake) puts a big baby on a smaller one.
extends RefCounted

const Pileup = preload("res://src/rules/minigames/pileup.gd")

static var _memo := {}


static func _toward(cur: int, bed: int) -> String:
	if bed < cur:
		return "left"
	return "right" if bed > cur else "down"


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("stacks", []).is_empty() or mem.pending:
		return ""
	var stacks: Array = Pileup.settled(run)
	var id := str(stacks)
	if not _memo.has(id):
		_memo[id] = Pileup.next_move(stacks, Pileup.BABIES[run.level - 1])
	var move: Array = _memo[id]
	if move.is_empty():
		return ""
	return _toward(mem.cur, move[0] if mem.hand == 0 else move[1])


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("stacks", []).is_empty() or mem.pending:
		return ""
	var tops := []
	for b in 3:
		tops.append(0 if mem.stacks[b].is_empty() else int(mem.stacks[b].back()))
	if mem.hand > 0:
		for b in 3:
			if tops[b] > 0 and tops[b] < mem.hand:
				return _toward(mem.cur, b)
		for b in 3:
			if b != mem.origin and tops[b] == 0:
				return _toward(mem.cur, b)
		return _toward(mem.cur, mem.origin)
	for a in 3:
		for b in 3:
			if tops[a] > 0 and tops[b] > 0 and tops[a] > tops[b]:
				return _toward(mem.cur, a)
	for a in 3:
		if tops[a] > 0:
			return _toward(mem.cur, a)
	return ""
