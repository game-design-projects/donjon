## Splat art's bot: spit what the picture lacks (Splatart.next_key). Its slip (the WATCH card's mistake) spits on a square the
## picture leaves empty.
extends RefCounted

const Splatart = preload("res://src/rules/minigames/splatart.gd")


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("n") or mem.pending:
		return ""
	return Splatart.next_key(mem.n, mem.target, mem.splats, mem.cur)


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("n") or mem.pending:
		return ""
	var n: int = mem.n
	var here := Splatart.cell(n, mem.cur.x, mem.cur.y)
	if not mem.target.has(here):
		return "up"
	var best := -1
	for c in n:
		if not mem.target.has(Splatart.cell(n, c, mem.cur.y)) and (best < 0 or absi(c - mem.cur.x) < absi(best - mem.cur.x)):
			best = c
	if best >= 0:
		return "left" if best < mem.cur.x else "right"
	return "down"
