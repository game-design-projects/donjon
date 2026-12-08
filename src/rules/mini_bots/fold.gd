## Fold's bot: it has folded it in its head: it picks the line that puts every mark on a hole and lets the press come down. Its slip
## (the WATCH card's mistake) lets it fold along another line.
extends RefCounted


static func _go(run, want: int) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "pick" or mem.lines.is_empty():
		return ""
	var at: int = mem.lines.find(want)
	if at < 0:
		return ""
	if at < int(mem.sel):
		return "left"
	if at > int(mem.sel):
		return "right"
	return "up"


static func key(run, _t: float) -> String:
	return _go(run, int(run.mem.get("right", 0)))


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("phase", "") != "pick" or mem.lines.size() < 2:
		return ""
	for l in mem.lines:
		if l != mem.right:
			return _go(run, l)
	return ""
