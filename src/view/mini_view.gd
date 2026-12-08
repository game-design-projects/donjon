## What a mini-game (#320, rules/stakes.gd) adds to the dodge box's picture (view/overlay.gd): the card that names it before
## anything comes, with its level and why the level is what it is, and the look of the games that are not lit squares, each
## in view/minis/<id>.gd as `static func draw(o, run, accent: Color) -> void`. `o` is the overlay, drawing; the helpers here
## give a game the box's own geometry, so none of them knows the overlay's insides.
##
## A game's picture is drawn after the grid and the hazards and before your soul. A hazard that carries "own": true is left
## to its game to draw; a run with `free` set has no soul on a square, and its game draws you.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const MiniBot = preload("res://src/rules/mini_bot.gd")
const Palette = preload("res://src/view/palette.gd")

const COLD := Color("#6fb8ff") # a thing to stand still for
const HOT := Color("#ff8a3a") # a thing to keep moving through
const ROCK := Color("#4a443c")
const ROCK_LINE := Color("#b0a690")
const CARD_PIP := 9.0 # from one pip of the level to the next
const PLATE_H := 28.0 # the strip over the demo that holds the name and the level
const KEY_PX := 15.0 # an arrow key's side
const KEY_LIT_MS := 220.0 # how long a key stays lit after the demo presses it
const TEACH_KEYS := 3 # how many presses a first-time player is shown before the game is left to them
const TEACH_AHEAD_MS := 450.0 # the arrow shows this long before the bot would press it
const CUE_HOLD_MS := 500.0 # and stays this long after the bot would have, unless it is pressed
const VIEWS := {
	"beats": preload("res://src/view/minis/beats.gd"),
	"bite": preload("res://src/view/minis/bite.gd"),
	"dash": preload("res://src/view/minis/dash.gd"),
	"dig": preload("res://src/view/minis/dig.gd"),
	"echo": preload("res://src/view/minis/echo.gd"),
	"freeze": preload("res://src/view/minis/freeze.gd"),
	"fuses": preload("res://src/view/minis/fuses.gd"),
	"guard": preload("res://src/view/minis/guard.gd"),
	"leap": preload("res://src/view/minis/leap.gd"),
	"sigils": preload("res://src/view/minis/sigils.gd"),
	"statues": preload("res://src/view/minis/statues.gd"),
	"sway": preload("res://src/view/minis/sway.gd"),
	"volley": preload("res://src/view/minis/volley.gd"),
}


## The game's own picture, if it has one.
static func draw(o, run, accent: Color) -> void:
	if VIEWS.has(run.genre):
		VIEWS[run.genre].draw(o, run, accent)


## Whether the card is up: the mini-game is named and nothing has come yet.
static func card_up(o, run) -> bool:
	return run.lead > 0.0 and o.clock_ms < run.t0


## The card over the box: the game's name and its level as five pips, over a demo of the game being played right (the box shows
## it, `demo` is view/mini_demo.gd), and under the box the four arrows, lighting up as the demo presses them. No words about
## the rule: it is shown.
static func card(o, run, accent: Color, demo) -> void:
	var b: Rect2 = box(o)
	var rule: Dictionary = Content.table("encounter").genres[run.genre]
	var left: float = clampf((run.t0 - o.clock_ms) / maxf(1.0, run.lead), 0.0, 1.0)
	var fade: float = clampf(left * 5.0, 0.0, 1.0) # it goes in its last fifth
	var plate := Rect2(b.position, Vector2(b.size.x, PLATE_H))
	o.draw_rect(plate, Color(0, 0, 0, 0.8 * fade))
	o._text(o._title, str(rule.name), Vector2(b.position.x, b.position.y + 14.0), 12, Color(Palette.MERCY, fade), HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
	pips(o, run.level, Vector2(b.get_center().x, b.position.y + 23.0), accent, fade)
	var lit: float = clampf(1.0 - (demo.t - demo.key_at) / KEY_LIT_MS, 0.0, 1.0)
	keys(o, keys_at(o), 1.0, demo.key, lit, accent, fade)
	# the card's own time: a line under the box running out
	o.draw_rect(Rect2(b.position.x, b.end.y + 4.0, b.size.x * left, 2.0), Color(accent, fade))


## The level as five pips, filled to `level`.
static func pips(o, level: int, mid_at: Vector2, accent: Color, fade: float) -> void:
	for i in 5:
		var at := Vector2(mid_at.x + (i - 2) * CARD_PIP, mid_at.y)
		if i < level:
			diamond(o, at, 3.2, Color(accent, fade))
		else:
			o.draw_arc(at, 2.6, 0.0, TAU, 12, Color(Palette.DIM, fade * 0.8), 1.0)


## Where the arrows stand: beside the box, at its foot.
static func keys_at(o) -> Vector2:
	var b: Rect2 = box(o)
	return Vector2(b.end.x + 36.0, b.end.y - 22.0)


## The four arrows, as keys of a keyboard or buttons of the pad: up over down, left and right beside it. `at` is the down key's
## middle. `lit_key` ("up", "down", "left", "right" or "") is lit by `lit` (0 to 1), and `scale` makes the whole set bigger.
static func keys(o, at: Vector2, scale: float, lit_key: String, lit: float, accent: Color, fade := 1.0) -> void:
	var s: float = KEY_PX * scale
	var gap: float = 2.0 * scale
	var spots := {"up": Vector2(0, -(s + gap)), "down": Vector2.ZERO, "left": Vector2(-(s + gap), 0), "right": Vector2(s + gap, 0)}
	var heads := {"up": Vector2(0, -1), "down": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}
	for k in spots:
		var cap := Rect2(at + spots[k] - Vector2(s, s) / 2.0, Vector2(s, s))
		var on: float = lit if k == lit_key else 0.0
		o.draw_rect(cap, Color(0, 0, 0, 0.85 * fade))
		o.draw_rect(cap, Color(accent, on * fade * 0.9))
		o.draw_rect(cap, Color(Palette.INK if on > 0.2 else Palette.DIM, fade), false, 1.0)
		arrow(o, cap.get_center(), heads[k], s * 0.6, Color(Color.BLACK if on > 0.5 else Palette.INK, fade), on > 0.5)


## The arrow a first-time player is asked to press now (the demo's glyphs, lit), or "": the game's bot says what it would press a
## moment from now, until `taught` presses have done as it said (stages/dodge.gd counts them).
static func prompt(run, now: float) -> String:
	if not run.tutorial or run.taught >= TEACH_KEYS or now < run.t0:
		return ""
	var asked := MiniBot.key(run, now + TEACH_AHEAD_MS)
	if asked != "":
		run.cue_key = asked
		run.cue_at = now
	elif now - run.cue_at > CUE_HOLD_MS:
		run.cue_key = ""
	return run.cue_key


## The tutorial's ask: the arrows, bigger and pulsing, with the one to press lit.
static func coach(o, run, accent: Color) -> void:
	var key := prompt(run, o.clock_ms)
	if key == "":
		return
	var pulse: float = 0.55 + 0.45 * absf(sin(o.clock_ms / 180.0))
	keys(o, keys_at(o) + Vector2(4.0, -6.0), 1.5, key, pulse, accent)


# ---------------------------------------------------------------- what a game draws with

## The box the games play in, in picture pixels.
static func box(o) -> Rect2:
	return o.dodge_box_rect()


## One square's size in picture pixels.
static func cell_size(o) -> float:
	return box(o).size.x / Dodge.COLS


## The square `k` (row * COLS + col).
static func cell(o, k: int) -> Rect2:
	return o._cell_rect(k)


## The middle of the square at column `c`, row `r`, which may be between squares (2.5 is half way from column 2 to 3).
static func at(o, c: float, r: float) -> Vector2:
	var b: Rect2 = box(o)
	var size := cell_size(o)
	return b.position + Vector2((c + 0.5) * size, (r + 0.5) * size)


## Your soul's shape, wherever a game puts you.
static func diamond(o, at_px: Vector2, r: float, col: Color) -> void:
	o.draw_colored_polygon(PackedVector2Array([at_px + Vector2(0, -r), at_px + Vector2(r, 0), at_px + Vector2(0, r), at_px + Vector2(-r, 0)]), col)


## Your soul as the box draws it, at `at_px`: blinking while a hit has just landed.
static func soul(o, run, at_px: Vector2, r := 8.0) -> void:
	var alpha := 1.0 if o.clock_ms > run.iframes or int(o.clock_ms / 70.0) % 2 == 0 else 0.25
	diamond(o, at_px, r, Color(Palette.YOU, alpha))
	if run.shield:
		o.draw_arc(at_px, r + 4.0, 0.0, TAU, 20, Color(Palette.MERCY, 0.9), 1.5)


## An arrow pointing along `dir`, `size` from tail to tip: black inside a line of `col`, or `col` all through when `solid`.
static func arrow(o, at_px: Vector2, dir: Vector2, size: float, col: Color, solid := false) -> void:
	var d := dir.normalized()
	var side := Vector2(-d.y, d.x)
	var h := size / 2.0
	var pts := PackedVector2Array([at_px + d * h, at_px + side * h * 0.7 - d * h * 0.1, at_px + side * h * 0.28 - d * h * 0.1, at_px + side * h * 0.28 - d * h,
		at_px - side * h * 0.28 - d * h, at_px - side * h * 0.28 - d * h * 0.1, at_px - side * h * 0.7 - d * h * 0.1])
	o.draw_colored_polygon(pts, col if solid else Color.BLACK)
	pts.append(pts[0])
	o.draw_polyline(pts, col, 1.5)


## A few words in the title font, centred on `mid` (its baseline's middle).
static func words(o, text: String, mid: Vector2, px: int, col: Color) -> void:
	o._text(o._title, text, Vector2(mid.x - 100.0, mid.y), px, col, HORIZONTAL_ALIGNMENT_CENTER, 200.0)


## How far a thing that takes `ms` has come at the overlay's clock since `from`: 0 to 1.
static func since(o, from: float, ms: float) -> float:
	return clampf((o.clock_ms - from) / maxf(1.0, ms), 0.0, 1.0)
