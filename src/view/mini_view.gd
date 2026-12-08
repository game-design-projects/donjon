## What a mini-game (#320, rules/stakes.gd) adds to the dodge box's picture (view/overlay.gd): the card that shows it before
## anything comes (its demo small in a screen, its name and level, one big key to start), and the look of the games that are not lit squares, each
## in view/minis/<id>.gd as `static func draw(o, run, accent: Color) -> void`. `o` is the overlay, drawing; the helpers here
## give a game the box's own geometry, so none of them knows the overlay's insides.
##
## A game's picture is drawn after the grid and the hazards and before your soul. A hazard that carries "own": true is left
## to its game to draw; a run with `free` set has no soul on a square, and its game draws you.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Palette = preload("res://src/view/palette.gd")

const COLD := Color("#6fb8ff") # a thing to stand still for
const HOT := Color("#ff8a3a") # a thing to keep moving through
const ROCK := Color("#4a443c")
const ROCK_LINE := Color("#b0a690")
const CARD_PIP := 9.0 # from one pip of the level to the next
const SCREEN_SHARE := 0.5 # the card's screen against the box's width
const SCREEN_TOP := 37.0 # from the box's top to the screen's (the name and the level stand over it)
const NAME_Y := 12.0 # the name's baseline under the box's top
const BEZEL := 9.0 # the screen's frame
const KEY_SIZE := Vector2(78.0, 28.0) # the big key under the screen
const KEY_GAP := 10.0 # from the bezel's foot to the key
const KEY_PULSE := 0.12 # how much bigger the key beats
const KEY_BEAT_MS := 900.0
const HIT_FLASH_MS := 260.0 # the demo's hit, on its own clock
const HIT_SHAKE_MS := 320.0
const HIT_SHAKE_PX := 2.5
const LIFE_GOES_MS := 400.0
const RIGHT_BURST_MS := 600.0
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
	"stuck": preload("res://src/view/minis/stuck.gd"),
	"merge": preload("res://src/view/minis/merge.gd"),
	"trail": preload("res://src/view/minis/trail.gd"),
	"juggle": preload("res://src/view/minis/juggle.gd"),
	"swapthree": preload("res://src/view/minis/swapthree.gd"),
	"gumballs": preload("res://src/view/minis/gumballs.gd"),
	"ricochet": preload("res://src/view/minis/ricochet.gd"),
	"getaway": preload("res://src/view/minis/getaway.gd"),
	"shellgame": preload("res://src/view/minis/shellgame.gd"),
	"home": preload("res://src/view/minis/home.gd"),
	"charm": preload("res://src/view/minis/charm.gd"),
	"lanternhunt": preload("res://src/view/minis/lanternhunt.gd"),
	"heave": preload("res://src/view/minis/heave.gd"),
	"cairn": preload("res://src/view/minis/cairn.gd"),
	"lever": preload("res://src/view/minis/lever.gd"),
	"magnet": preload("res://src/view/minis/magnet.gd"),
	"icerink": preload("res://src/view/minis/icerink.gd"),
	"oddone": preload("res://src/view/minis/oddone.gd"),
	"shuffle": preload("res://src/view/minis/shuffle.gd"),
	"balloon": preload("res://src/view/minis/balloon.gd"),
	"splitshot": preload("res://src/view/minis/splitshot.gd"),
	"roundup": preload("res://src/view/minis/roundup.gd"),
	"moreless": preload("res://src/view/minis/moreless.gd"),
	"defuse": preload("res://src/view/minis/defuse.gd"),
	"hotpotato": preload("res://src/view/minis/hotpotato.gd"),
	"minesweep": preload("res://src/view/minis/minesweep.gd"),
	"bothheads": preload("res://src/view/minis/bothheads.gd"),
	"outguess": preload("res://src/view/minis/outguess.gd"),
	"midpoint": preload("res://src/view/minis/midpoint.gd"),
	"epicenter": preload("res://src/view/minis/epicenter.gd"),
	"brace": preload("res://src/view/minis/brace.gd"),
	"bridge": preload("res://src/view/minis/bridge.gd"),
	"pack": preload("res://src/view/minis/pack.gd"),
	"squeeze": preload("res://src/view/minis/squeeze.gd"),
	"fold": preload("res://src/view/minis/fold.gd"),
	"splatart": preload("res://src/view/minis/splatart.gd"),
	"fill": preload("res://src/view/minis/fill.gd"),
	"barricade": preload("res://src/view/minis/barricade.gd"),
	"pairs": preload("res://src/view/minis/pairs.gd"),
	"keyring": preload("res://src/view/minis/keyring.gd"),
	"disguise": preload("res://src/view/minis/disguise.gd"),
	"range": preload("res://src/view/minis/range.gd"),
	"crossing": preload("res://src/view/minis/crossing.gd"),
	"watch": preload("res://src/view/minis/watch.gd"),
	"frog": preload("res://src/view/minis/frog.gd"),
	"burrows": preload("res://src/view/minis/burrows.gd"),
	"ambush": preload("res://src/view/minis/ambush.gd"),
	"stepping": preload("res://src/view/minis/stepping.gd"),
	"scales": preload("res://src/view/minis/scales.gd"),
	"mosaic": preload("res://src/view/minis/mosaic.gd"),
	"nursery": preload("res://src/view/minis/nursery.gd"),
	"pileup": preload("res://src/view/minis/pileup.gd"),
	"lostone": preload("res://src/view/minis/lostone.gd"),
	"highwater": preload("res://src/view/minis/highwater.gd"),
	"beachcomb": preload("res://src/view/minis/beachcomb.gd"),
	"currents": preload("res://src/view/minis/currents.gd"),
	"battleship": preload("res://src/view/minis/battleship.gd"),
	"jumpchain": preload("res://src/view/minis/jumpchain.gd"),
	"gangplank": preload("res://src/view/minis/gangplank.gd"),
	"spin": preload("res://src/view/minis/spin.gd"),
	"sleepwalk": preload("res://src/view/minis/sleepwalk.gd"),
	"whichisme": preload("res://src/view/minis/whichisme.gd"),
	"rune": preload("res://src/view/minis/rune.gd"),
	"align": preload("res://src/view/minis/align.gd"),
	"assemble": preload("res://src/view/minis/assemble.gd"),
	"dam": preload("res://src/view/minis/dam.gd"),
	"sponge": preload("res://src/view/minis/sponge.gd"),
	"smallest": preload("res://src/view/minis/smallest.gd"),
	"safesquare": preload("res://src/view/minis/safesquare.gd"),
	"footwork": preload("res://src/view/minis/footwork.gd"),
	"grandtour": preload("res://src/view/minis/grandtour.gd"),
	"mirrors": preload("res://src/view/minis/mirrors.gd"),
	"shadowplay": preload("res://src/view/minis/shadowplay.gd"),
	"focus": preload("res://src/view/minis/focus.gd"),
	"antidote": preload("res://src/view/minis/antidote.gd"),
	"tug": preload("res://src/view/minis/tug.gd"),
	"mongoose": preload("res://src/view/minis/mongoose.gd"),
	"chain": preload("res://src/view/minis/chain.gd"),
	"brake": preload("res://src/view/minis/brake.gd"),
	"switchyard": preload("res://src/view/minis/switchyard.gd"),
}


## The game's own picture, if it has one.
static func draw(o, run, accent: Color) -> void:
	if VIEWS.has(run.genre):
		VIEWS[run.genre].draw(o, run, accent)


# ---------------------------------------------------------------- the card: watching, then playing (#341)
#
# The card and the game are told apart by their shapes alone, never by a colour: while the card waits (WATCH) the game plays
# small, in a screen with a thick bezel in the middle of the empty box, its name over it and one big key under it, and nothing
# of the fight around the box (the monster, the bars, the party) is drawn; once a key sends it (PLAY) the screen grows into the
# box, the bezel and the key are gone, and the fight is drawn round it as ever. Blurred past reading, the one is a frame in a
# frame over a block, the other a full box among the fight's pieces.

## Whether the card is up: waiting, or growing into the box. The fight round the box is not drawn while it is.
static func card_up(o, run) -> bool:
	return zoom(o, run) < 1.0


## How far the card has grown into the box: 0 while it waits for a key, 1 once the game is on (and for a run with no card).
static func zoom(o, run) -> float:
	if run.watching:
		return 0.0
	if run.lead <= 0.0 or o.clock_ms >= run.t0:
		return 1.0
	var x: float = clampf(1.0 - (run.t0 - o.clock_ms) / run.lead, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Whether the card's key is shown: it is the card's only way on, so it shows as soon as a key would be taken but for the
## first moments (a first look waits for its demo's first whole round).
static func key_shown(run) -> bool:
	return run.watching and (not run.first_look or (run.demo != null and run.demo.loops >= 1))


## Where the card's parts stand now, in picture pixels: {screen, bezel, key, name_y, fade}; {} once the game is on. `screen` is
## the game, small; `bezel` the width of its frame; `key` the big key's rect (no size when it is not shown); `fade` how much of
## the name, level and key is left as the screen grows.
static func layout(o, run) -> Dictionary:
	var z := zoom(o, run)
	if z >= 1.0:
		return {}
	var b: Rect2 = box(o)
	var side: float = b.size.x * SCREEN_SHARE
	var small := Rect2(Vector2(b.get_center().x - side / 2.0, b.position.y + SCREEN_TOP), Vector2(side, side))
	var screen := Rect2(small.position.lerp(b.position, z), small.size.lerp(b.size, z))
	var key := Rect2()
	if key_shown(run) or z > 0.0:
		var beat: float = 0.5 + 0.5 * sin(o.clock_ms / KEY_BEAT_MS * TAU)
		var grow: float = (1.0 + KEY_PULSE * beat) * (1.0 - z)
		var size := KEY_SIZE * grow
		var mid := Vector2(b.get_center().x, small.end.y + BEZEL + KEY_GAP + KEY_SIZE.y / 2.0)
		key = Rect2(mid - size / 2.0, size)
	return {"screen": screen, "bezel": BEZEL * (1.0 - z), "key": key, "name_y": b.position.y + NAME_Y, "fade": 1.0 - z}


## The card: the empty box with the game small in its screen (`demo`, rules/mini_demo.gd, drawn by `draw_game`, which draws a run
## the box's size and is moved into the screen here), its name and level over it, its key under it.
static func card(o, run, accent: Color, demo, draw_game: Callable) -> void:
	var at: Dictionary = layout(o, run)
	var b: Rect2 = box(o)
	o.draw_rect(b, Color.BLACK)
	o.draw_rect(b.grow(3), Palette.INK, false, 2.0) # the box itself, as in the game
	var screen: Rect2 = at.screen
	var jolt := Vector2.ZERO
	if demo.t - demo.hit_at < HIT_SHAKE_MS and run.watching: # the slip's hit shakes the whole screen, as a hit shakes the fight
		jolt = Vector2(sin(demo.t * 0.37), cos(demo.t * 0.51)) * HIT_SHAKE_PX
	screen.position += jolt
	var scale: float = screen.size.x / b.size.x
	o.scaled_transform(screen.position - b.position * scale, scale)
	draw_game.call()
	o.plain_transform()
	if run.watching:
		_feedback(o, demo, screen)
	_bezel(o, screen, float(at.bezel))
	var fade: float = at.fade
	var rule: Dictionary = Content.table("encounter").genres[run.genre]
	o._text(o._title, str(rule.name), Vector2(b.position.x, at.name_y), 9, Color(Palette.MERCY, fade * fade), HORIZONTAL_ALIGNMENT_CENTER, b.size.x)
	pips(o, run.level, Vector2(b.get_center().x, at.name_y + 9.0), accent, fade * fade)
	var key: Rect2 = at.key
	if key.size.x > 1.0:
		keycap(o, key)


## What the demo's go shows besides the game's own picture: its lives (one goes with the hit), the screen flashing as it is hit,
## and a burst over it for each thing done right.
static func _feedback(o, demo, screen: Rect2) -> void:
	var since_hit: float = demo.t - demo.hit_at
	if since_hit < HIT_FLASH_MS:
		o.draw_rect(screen, Color(Palette.WARN, 0.45 * (1.0 - since_hit / HIT_FLASH_MS)))
	var lives: int = demo.lives()
	for i in demo.LIVES:
		var at := screen.position + Vector2(8.0 + i * 10.0, 8.0)
		if i < lives:
			diamond(o, at, 3.5, Palette.YOU)
		elif since_hit < LIFE_GOES_MS: # the one lost shrinks away
			diamond(o, at, 3.5 * (1.0 - since_hit / LIFE_GOES_MS) + 0.5, Palette.YOU)
		else:
			o.draw_arc(at, 2.6, 0.0, TAU, 12, Palette.DIM, 1.0)
	var since_right: float = demo.t - demo.right_at
	if since_right < RIGHT_BURST_MS:
		var x: float = since_right / RIGHT_BURST_MS
		var mid := Vector2(screen.end.x - 10.0, screen.position.y + 10.0 - 6.0 * x)
		diamond(o, mid, 3.0 + 3.0 * (1.0 - x), Palette.MERCY)
		o.draw_arc(mid, 4.0 + 10.0 * x, 0.0, TAU, 20, Color(Palette.MERCY, 1.0 - x), 1.5)


## The screen's frame: a thick band round it with a line at each edge. Nothing at width 0.
static func _bezel(o, screen: Rect2, width: float) -> void:
	if width <= 0.2:
		return
	var outer := screen.grow(width)
	for side in [Rect2(outer.position, Vector2(outer.size.x, width)), Rect2(Vector2(outer.position.x, screen.end.y), Vector2(outer.size.x, width)),
			Rect2(Vector2(outer.position.x, screen.position.y), Vector2(width, screen.size.y)), Rect2(Vector2(screen.end.x, screen.position.y), Vector2(width, screen.size.y))]:
		o.draw_rect(side, Palette.DIM)
	o.draw_rect(outer, Palette.INK, false, 2.0)
	o.draw_rect(screen.grow(1.0), Palette.INK, false, 2.0)


## The big key under the card's screen: a key cap on its skirt, rounded, which `rect` sizes (it beats bigger and smaller).
static func keycap(o, rect: Rect2) -> void:
	var skirt := Rect2(rect.position + Vector2(0.0, rect.size.y * 0.18), rect.size)
	var face := Rect2(rect.position + Vector2(rect.size.x * 0.06, 0.0), Vector2(rect.size.x * 0.88, rect.size.y * 0.86))
	var r: float = rect.size.y * 0.28
	rounded(o, skirt, r, Palette.DIM)
	rounded(o, face, r, Palette.INK)
	o.draw_polyline(_rounded_points(face, r, true), Palette.DIM, 1.0)


## A filled rectangle with rounded corners of radius `r`.
static func rounded(o, rect: Rect2, r: float, col: Color) -> void:
	o.draw_colored_polygon(_rounded_points(rect, r, false), col)


static func _rounded_points(rect: Rect2, r: float, closed: bool) -> PackedVector2Array:
	r = minf(r, minf(rect.size.x, rect.size.y) / 2.0)
	var pts := PackedVector2Array()
	var corners := [[rect.position + Vector2(r, r), PI], [Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5],
		[rect.end - Vector2(r, r), 0.0], [Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5]]
	for c in corners:
		for i in 5:
			var a: float = float(c[1]) + PI * 0.5 * i / 4.0
			pts.append(c[0] + Vector2(cos(a), sin(a)) * r)
	if closed:
		pts.append(pts[0])
	return pts


## The level as five pips, filled to `level`.
static func pips(o, level: int, mid_at: Vector2, accent: Color, fade: float) -> void:
	for i in 5:
		var at := Vector2(mid_at.x + (i - 2) * CARD_PIP, mid_at.y)
		if i < level:
			diamond(o, at, 3.2, Color(accent, fade))
		else:
			o.draw_arc(at, 2.6, 0.0, TAU, 12, Color(Palette.DIM, fade * 0.8), 1.0)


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
