## Rune's bot: on to the next square of the glyph. Its slip (the WATCH card's mistake) steps off it.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")

const NAMES := {Vector2i(0, -1): "up", Vector2i(0, 1): "down", Vector2i(-1, 0): "left", Vector2i(1, 0): "right"}


static func key(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("glyph", []).is_empty() or mem.pending or mem.i + 1 >= mem.glyph.size():
		return ""
	return NAMES.get(mem.glyph[mem.i + 1] - run.soul, "")


static func slip(run, _t: float) -> String:
	var mem: Dictionary = run.mem
	if mem.get("glyph", []).is_empty() or mem.pending:
		return ""
	for d in NAMES:
		var to: Vector2i = run.soul + d
		if Dodge.in_box(to.x, to.y) and not (mem.i + 1 < mem.glyph.size() and mem.glyph[mem.i + 1] == to) and not (mem.i > 0 and mem.glyph[mem.i - 1] == to):
			return NAMES[d]
	return ""
