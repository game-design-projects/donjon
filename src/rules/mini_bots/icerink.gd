## Ice rink's bot: it knows the fewest slides to the star from every square (IceRink._best, laid with the rink) and takes the
## first of them once the last slide has stopped. Its slip (the WATCH card's mistake) is none: the star melting is it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")


static func key(run, t: float) -> String:
	var mem: Dictionary = run.mem
	if not mem.has("star") or mem.got or mem.misses >= 3 or t < float(mem.slide.end) or mem.best.is_empty():
		return ""
	return mem.best[Dodge.index(run.soul.x, run.soul.y)]
