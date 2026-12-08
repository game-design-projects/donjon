## Merge's bot: the tilt that joins the most, then leaves the most room, then keeps big blobs in a corner (down, then left).
extends RefCounted

const Merge = preload("res://src/rules/minigames/merge.gd")

const WAYS := {"down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0), "up": Vector2i(0, -1)}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("board") or _t - float(mem.tilted_at) < Merge.TILT_MS:
		return ""
	var best := ""
	var best_v := -INF
	var i := 0
	for name in WAYS:
		if not Merge.drained(mem.board, mem.drain, WAYS[name]).is_empty():
			continue
		var res := Merge.tilt(mem.board, WAYS[name])
		if not res.moved:
			continue
		var room := 0
		for v in res.board:
			room += 1 if v == 0 else 0
		var biggest := 0
		for k in res.joined:
			biggest = maxi(biggest, res.board[k])
		var v: float = res.joined.size() * 10.0 + biggest * 5.0 + room - i * 0.1
		if v > best_v:
			best_v = v
			best = name
		i += 1
	return best


## The WATCH card's mistake: tilt toward the drain while a blob lies in its line.
static func slip(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("drain") or Merge.drained(mem.board, mem.drain, mem.drain.side).is_empty():
		return key(run, t)
	for name in WAYS:
		if WAYS[name] == mem.drain.side:
			return name
	return ""
