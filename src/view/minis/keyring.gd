## Keyring's picture (rules/minigames/keyring.gd): a padlock at the top with its keyhole cut in the shape of the right key (the
## blade and its teeth, long and short), and the ring of keys below it, each a bow, a blade and teeth; an arrow points at the key
## you would try. Tried: the right key turns the lock gold and the shackle lifts; a wrong one shakes and flashes red.
extends RefCounted

const KeyRing = preload("res://src/rules/minigames/keyring.gd")
const MiniView = preload("res://src/view/mini_view.gd")
const Palette = preload("res://src/view/palette.gd")


static func draw(o, run, accent: Color) -> void:
	var mem: Dictionary = run.mem
	if mem.get("lock", []).is_empty() or mem.phase == "next":
		return
	var now: float = o.clock_ms
	var cell: float = MiniView.cell_size(o)
	var b: Rect2 = MiniView.box(o)
	var turned: float = MiniView.since(o, mem.chosen_at, 300.0) if mem.phase == "reveal" and mem.good else 0.0
	var wrong: float = 1.0 - MiniView.since(o, mem.chosen_at, KeyRing.REVEAL_MS) if mem.phase == "reveal" and not mem.good else 0.0
	# the lock
	var body := Rect2(MiniView.at(o, 3.0, 0.0) + Vector2(-cell * 1.1, cell * 0.65), Vector2(cell * 2.2, cell * 1.75))
	var shackle_lift: float = cell * 0.35 * turned
	o.draw_arc(Vector2(body.get_center().x, body.position.y - shackle_lift), cell * 0.7, PI, TAU, 16, Palette.DIM, 5.0)
	MiniView.rounded(o, body, 7.0, Color(Palette.MERCY, 0.9) if turned > 0.0 else Color(0.55, 0.55, 0.58))
	var hole := Vector2(body.get_center().x, body.position.y + cell * 0.2)
	_blade(o, hole, mem.lock, cell * 0.8, Color(0.04, 0.04, 0.05), 1.0)
	# the keys
	var n: int = mem.keys.size()
	for i in n:
		var x: float = lerpf(1.0, 5.0, float(i) / maxf(1.0, n - 1.0)) if n > 1 else 3.0
		var at: Vector2 = MiniView.at(o, x, 3.6)
		var shake: float = sin(now / 28.0) * 3.0 * wrong if int(mem.chosen) == i else 0.0
		var lift: float = -cell * 0.8 * turned if int(mem.chosen) == i and mem.good else 0.0
		var base := Vector2(at.x + shake, at.y + lift)
		o.draw_arc(base, cell * 0.24, 0.0, TAU, 14, accent, 3.0)
		_blade(o, base + Vector2(0, cell * 0.24), mem.keys[i], cell * 0.8, accent, 1.0)
	if mem.phase == "choose":
		var px: float = lerpf(1.0, 5.0, float(mem.point) / maxf(1.0, n - 1.0)) if n > 1 else 3.0
		MiniView.arrow(o, MiniView.at(o, px, 2.75), Vector2(0, 1), cell * 0.5, Palette.YOU, true)
		var left: float = clampf((float(mem.by) - now) / maxf(1.0, float(mem.by) - float(mem.shown)), 0.0, 1.0)
		o.draw_rect(Rect2(b.position.x + 8.0, b.end.y - 8.0, (b.size.x - 16.0) * left, 3.0), Color(Palette.WARN, 0.8))
	if wrong > 0.0:
		o.draw_rect(b, Color(Palette.WARN, 0.2 * wrong))


## A key's blade from `top` down, with a tooth out to the right for each height in `teeth` (1 to 3).
static func _blade(o, top: Vector2, teeth: Array, unit: float, col: Color, _scale: float) -> void:
	var step: float = unit * 0.5 / maxf(1.0, teeth.size() / 3.0)
	var w: float = unit * 0.15
	var length: float = step * teeth.size() + step * 0.3
	o.draw_rect(Rect2(top + Vector2(-w, 0), Vector2(w * 2.0, length)), col)
	for i in teeth.size():
		o.draw_rect(Rect2(top + Vector2(w, step * 0.3 + step * i), Vector2(w * 1.15 * int(teeth[i]) + w * 0.4, step * 0.62)), col)
