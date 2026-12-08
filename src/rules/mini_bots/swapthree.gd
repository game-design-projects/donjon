## Swap three's bot: walk to the nearest sweet with a push that lines three up, then push it.
extends RefCounted

const SwapThree = preload("res://src/rules/minigames/swapthree.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("tray") or t - float(mem.popped_at) < SwapThree.SETTLE_MS:
		return ""
	var here: Vector2i = run.soul - Vector2i(SwapThree.LO, SwapThree.LO)
	var best := []
	var best_d := 1 << 20
	for k in SwapThree.N * SwapThree.N:
		var a := Vector2i(k % SwapThree.N, k / SwapThree.N)
		for d in NAMES:
			var b: Vector2i = a + d
			if b.x < 0 or b.y < 0 or b.x >= SwapThree.N or b.y >= SwapThree.N:
				continue
			var t2: Array = mem.tray.duplicate()
			SwapThree._swap(t2, a, b)
			if SwapThree.matches(t2).is_empty():
				continue
			var dist: int = absi(a.x - here.x) + absi(a.y - here.y)
			if dist < best_d:
				best_d = dist
				best = [a, d]
	if best.is_empty():
		return ""
	var to: Vector2i = best[0]
	if to == here:
		return NAMES[best[1]]
	if to.x != here.x:
		return "right" if to.x > here.x else "left"
	return "down" if to.y > here.y else "up"
