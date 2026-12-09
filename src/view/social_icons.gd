## The small pictures of the conversation popup (view/social_popup.gd), drawn with shapes so they take the colour they are given and
## stay sharp at any size: a heart, a sword (crossed out when it does not strike), an arrow, a coin, a burst (a weak spot opening),
## a mercy heart, a flag (the fight ends), stairs (a way down), a speech bubble and a keycap. Each draws on a CanvasItem, centred
## on `at`, `r` being roughly half its width.
extends RefCounted

const Fonts = preload("res://src/view/fonts.gd")
const Palette = preload("res://src/view/palette.gd")


static func heart(ci: CanvasItem, at: Vector2, r: float, color: Color, outline_only := false) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var t := TAU * float(i) / 28.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(at + Vector2(x, y + 1.5) * (r / 17.0))
	if outline_only:
		pts.append(pts[0])
		ci.draw_polyline(pts, color, 2.0, true)
	else:
		ci.draw_colored_polygon(pts, color)


## A sword pointing up and to the right. `slashed` crosses it out in red: it does not strike.
static func sword(ci: CanvasItem, at: Vector2, r: float, color: Color, slashed := false) -> void:
	var tip := at + Vector2(r, -r) * 0.95
	var hilt := at + Vector2(-r, r) * 0.55
	ci.draw_line(hilt, tip, color, 3.0, true)
	var guard := at + Vector2(-r, r) * 0.25
	var side := Vector2(1, 1).normalized() * r * 0.55
	ci.draw_line(guard - side, guard + side, color, 3.0, true)
	ci.draw_line(hilt, hilt + Vector2(-r, r) * 0.3, color, 4.0, true)
	if slashed:
		ci.draw_line(at + Vector2(-r, -r) * 1.05, at + Vector2(r, r) * 1.05, Palette.WARN, 4.0, true)


static func arrow(ci: CanvasItem, at: Vector2, r: float, up: bool, color: Color) -> void:
	var d := -1.0 if up else 1.0
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, d * r), at + Vector2(-r, -d * r * 0.7), at + Vector2(r, -d * r * 0.7)]), color)


static func coin(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	ci.draw_circle(at, r, color)
	ci.draw_circle(at, r * 0.62, Color(0, 0, 0, 0.45))
	ci.draw_circle(at, r * 0.4, color)


## A spiky star: a gap in its guard, so the next hit lands for more.
static func burst(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var t := TAU * float(i) / 16.0 - PI / 2.0
		pts.append(at + Vector2(cos(t), sin(t)) * (r if i % 2 == 0 else r * 0.48))
	ci.draw_colored_polygon(pts, color)


static func flag(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	ci.draw_line(at + Vector2(-r * 0.6, r), at + Vector2(-r * 0.6, -r), color, 3.0)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.6, -r), at + Vector2(r, -r * 0.35), at + Vector2(-r * 0.6, r * 0.3)]), color)


static func stairs(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var s := r * 0.55
	var pts := PackedVector2Array([at + Vector2(-r, r), at + Vector2(-r, r - s), at + Vector2(-r + s, r - s), at + Vector2(-r + s, r - 2 * s), at + Vector2(-r + 2 * s, r - 2 * s), at + Vector2(-r + 2 * s, r - 3 * s), at + Vector2(r, r - 3 * s)])
	ci.draw_polyline(pts, color, 2.5)


## A speech bubble with three dots: say it in your own words.
static func talk(ci: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var box := Rect2(at + Vector2(-r, -r * 0.75), Vector2(r * 2.0, r * 1.2))
	ci.draw_rect(box, color, false, 2.0)
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 0.5, r * 0.45), at + Vector2(-r * 0.7, r * 0.95), at + Vector2(-r * 0.05, r * 0.45)]), color)
	for i in 3:
		ci.draw_circle(at + Vector2((i - 1) * r * 0.55, -r * 0.15), 1.7, color)


## A key of the keyboard, with its name on it.
static func keycap(ci: CanvasItem, rect: Rect2, text: String, color: Color, filled: bool) -> void:
	if filled:
		ci.draw_rect(rect, color)
	ci.draw_rect(rect, color, false, 2.0)
	var font := Fonts.body()
	var size := 20
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, rect.position + Vector2((rect.size.x - w) / 2.0, rect.size.y * 0.5 + 6.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.BLACK if filled else color)
