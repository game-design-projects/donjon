## The shapes the monster games tell things apart by (never by colour): a disc, a square, a triangle, a diamond, a plus and a
## star, each drawn in `col` inside radius `r` of `at`, filled or only in outline.
extends RefCounted

const COUNT := 6


static func draw(o, kind: int, at: Vector2, r: float, col: Color, solid := true) -> void:
	var pts := points(kind, at, r)
	if kind % COUNT == 0:
		if solid:
			o.draw_circle(at, r, col)
		else:
			o.draw_arc(at, r, 0.0, TAU, 24, col, 2.0)
		return
	if solid:
		o.draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		o.draw_polyline(pts, col, 2.0)


## The outline of shape `kind` (a disc is a ring of points, for anything that wants its edge).
static func points(kind: int, at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match kind % COUNT:
		0:
			for i in 16:
				pts.append(at + Vector2(cos(TAU * i / 16.0), sin(TAU * i / 16.0)) * r)
		1:
			var h := r * 0.86
			pts = PackedVector2Array([at + Vector2(-h, -h), at + Vector2(h, -h), at + Vector2(h, h), at + Vector2(-h, h)])
		2:
			pts = PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 1.05, r * 0.8), at + Vector2(-r * 1.05, r * 0.8)])
		3:
			pts = PackedVector2Array([at + Vector2(0, -r * 1.1), at + Vector2(r * 0.8, 0), at + Vector2(0, r * 1.1), at + Vector2(-r * 0.8, 0)])
		4:
			var a := r * 0.34
			pts = PackedVector2Array([at + Vector2(-a, -r), at + Vector2(a, -r), at + Vector2(a, -a), at + Vector2(r, -a), at + Vector2(r, a), at + Vector2(a, a),
				at + Vector2(a, r), at + Vector2(-a, r), at + Vector2(-a, a), at + Vector2(-r, a), at + Vector2(-r, -a), at + Vector2(-a, -a)])
		_:
			for i in 10:
				var rr := r * (1.1 if i % 2 == 0 else 0.46)
				var ang := -PI / 2.0 + TAU * i / 10.0
				pts.append(at + Vector2(cos(ang), sin(ang)) * rr)
	return pts
