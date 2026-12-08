## Someone who knows every mini-game's rule (#320): the key they would press now, asked every frame. What the tests play the
## games with (tools/minigames_test.gd), and what the pilot dodges with (tools/autoplay.gd). A game with keys of its own has a
## bot of its own in src/rules/mini_bots/<id>.gd (`static func key(run, t) -> String`: "up", "down", "left", "right" or ""); a
## game of lit squares is played by `grid`. A bot reads the run and answers; it keeps nothing, so asking twice changes nothing,
## and it only reads what is on the screen at `t`.
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")

const KEYS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const SOON_MS := 700.0 # how far ahead a square about to light is worth leaving
const BOTS := {
	"beats": preload("res://src/rules/mini_bots/beats.gd"),
	"bite": preload("res://src/rules/mini_bots/bite.gd"),
	"dash": preload("res://src/rules/mini_bots/dash.gd"),
	"dig": preload("res://src/rules/mini_bots/dig.gd"),
	"echo": preload("res://src/rules/mini_bots/echo.gd"),
	"freeze": preload("res://src/rules/mini_bots/freeze.gd"),
	"fuses": preload("res://src/rules/mini_bots/fuses.gd"),
	"guard": preload("res://src/rules/mini_bots/guard.gd"),
	"leap": preload("res://src/rules/mini_bots/leap.gd"),
	"sigils": preload("res://src/rules/mini_bots/sigils.gd"),
	"statues": preload("res://src/rules/mini_bots/statues.gd"),
	"sway": preload("res://src/rules/mini_bots/sway.gd"),
	"volley": preload("res://src/rules/mini_bots/volley.gd"),
	"stuck": preload("res://src/rules/mini_bots/stuck.gd"),
	"merge": preload("res://src/rules/mini_bots/merge.gd"),
	"trail": preload("res://src/rules/mini_bots/trail.gd"),
	"juggle": preload("res://src/rules/mini_bots/juggle.gd"),
	"swapthree": preload("res://src/rules/mini_bots/swapthree.gd"),
	"gumballs": preload("res://src/rules/mini_bots/gumballs.gd"),
	"ricochet": preload("res://src/rules/mini_bots/ricochet.gd"),
	"getaway": preload("res://src/rules/mini_bots/getaway.gd"),
	"shellgame": preload("res://src/rules/mini_bots/shellgame.gd"),
	"home": preload("res://src/rules/mini_bots/home.gd"),
	"charm": preload("res://src/rules/mini_bots/charm.gd"),
	"lanternhunt": preload("res://src/rules/mini_bots/lanternhunt.gd"),
	"heave": preload("res://src/rules/mini_bots/heave.gd"),
	"cairn": preload("res://src/rules/mini_bots/cairn.gd"),
	"lever": preload("res://src/rules/mini_bots/lever.gd"),
	"magnet": preload("res://src/rules/mini_bots/magnet.gd"),
	"icerink": preload("res://src/rules/mini_bots/icerink.gd"),
	"oddone": preload("res://src/rules/mini_bots/oddone.gd"),
	"shuffle": preload("res://src/rules/mini_bots/shuffle.gd"),
	"balloon": preload("res://src/rules/mini_bots/balloon.gd"),
	"splitshot": preload("res://src/rules/mini_bots/splitshot.gd"),
	"roundup": preload("res://src/rules/mini_bots/roundup.gd"),
	"moreless": preload("res://src/rules/mini_bots/moreless.gd"),
	"defuse": preload("res://src/rules/mini_bots/defuse.gd"),
	"hotpotato": preload("res://src/rules/mini_bots/hotpotato.gd"),
	"minesweep": preload("res://src/rules/mini_bots/minesweep.gd"),
	"bothheads": preload("res://src/rules/mini_bots/bothheads.gd"),
	"outguess": preload("res://src/rules/mini_bots/outguess.gd"),
	"midpoint": preload("res://src/rules/mini_bots/midpoint.gd"),
	"epicenter": preload("res://src/rules/mini_bots/epicenter.gd"),
	"brace": preload("res://src/rules/mini_bots/brace.gd"),
	"bridge": preload("res://src/rules/mini_bots/bridge.gd"),
	"pack": preload("res://src/rules/mini_bots/pack.gd"),
	"squeeze": preload("res://src/rules/mini_bots/squeeze.gd"),
	"fold": preload("res://src/rules/mini_bots/fold.gd"),
	"splatart": preload("res://src/rules/mini_bots/splatart.gd"),
	"fill": preload("res://src/rules/mini_bots/fill.gd"),
	"barricade": preload("res://src/rules/mini_bots/barricade.gd"),
	"pairs": preload("res://src/rules/mini_bots/pairs.gd"),
	"keyring": preload("res://src/rules/mini_bots/keyring.gd"),
	"disguise": preload("res://src/rules/mini_bots/disguise.gd"),
	"range": preload("res://src/rules/mini_bots/range.gd"),
	"crossing": preload("res://src/rules/mini_bots/crossing.gd"),
	"watch": preload("res://src/rules/mini_bots/watch.gd"),
	"frog": preload("res://src/rules/mini_bots/frog.gd"),
	"burrows": preload("res://src/rules/mini_bots/burrows.gd"),
	"ambush": preload("res://src/rules/mini_bots/ambush.gd"),
	"stepping": preload("res://src/rules/mini_bots/stepping.gd"),
	"scales": preload("res://src/rules/mini_bots/scales.gd"),
	"mosaic": preload("res://src/rules/mini_bots/mosaic.gd"),
	"nursery": preload("res://src/rules/mini_bots/nursery.gd"),
	"pileup": preload("res://src/rules/mini_bots/pileup.gd"),
	"lostone": preload("res://src/rules/mini_bots/lostone.gd"),
	"highwater": preload("res://src/rules/mini_bots/highwater.gd"),
	"beachcomb": preload("res://src/rules/mini_bots/beachcomb.gd"),
	"currents": preload("res://src/rules/mini_bots/currents.gd"),
	"battleship": preload("res://src/rules/mini_bots/battleship.gd"),
	"jumpchain": preload("res://src/rules/mini_bots/jumpchain.gd"),
	"gangplank": preload("res://src/rules/mini_bots/gangplank.gd"),
	"spin": preload("res://src/rules/mini_bots/spin.gd"),
	"sleepwalk": preload("res://src/rules/mini_bots/sleepwalk.gd"),
	"whichisme": preload("res://src/rules/mini_bots/whichisme.gd"),
	"rune": preload("res://src/rules/mini_bots/rune.gd"),
	"align": preload("res://src/rules/mini_bots/align.gd"),
	"assemble": preload("res://src/rules/mini_bots/assemble.gd"),
	"dam": preload("res://src/rules/mini_bots/dam.gd"),
	"sponge": preload("res://src/rules/mini_bots/sponge.gd"),
	"smallest": preload("res://src/rules/mini_bots/smallest.gd"),
	"safesquare": preload("res://src/rules/mini_bots/safesquare.gd"),
	"footwork": preload("res://src/rules/mini_bots/footwork.gd"),
	"grandtour": preload("res://src/rules/mini_bots/grandtour.gd"),
	"mirrors": preload("res://src/rules/mini_bots/mirrors.gd"),
	"shadowplay": preload("res://src/rules/mini_bots/shadowplay.gd"),
	"focus": preload("res://src/rules/mini_bots/focus.gd"),
	"antidote": preload("res://src/rules/mini_bots/antidote.gd"),
	"tug": preload("res://src/rules/mini_bots/tug.gd"),
	"mongoose": preload("res://src/rules/mini_bots/mongoose.gd"),
	"chain": preload("res://src/rules/mini_bots/chain.gd"),
	"brake": preload("res://src/rules/mini_bots/brake.gd"),
	"switchyard": preload("res://src/rules/mini_bots/switchyard.gd"),
}


## Whether this dodge is one a bot of its own plays.
static func has(genre: String) -> bool:
	return BOTS.has(genre)


static func key(run, t: float) -> String:
	if t < run.t0:
		return ""
	if BOTS.has(run.genre):
		return BOTS[run.genre].key(run, t)
	return grid(run, t)


## A game of lit squares: step to the neighbouring square the fewest hazards light now or soon, and among squares as safe,
## toward the nearest thing to catch. "" to stay.
static func grid(run, t: float) -> String:
	var best_key := ""
	var best := INF
	for option in [["", Vector2i.ZERO], ["up", KEYS.up], ["down", KEYS.down], ["left", KEYS.left], ["right", KEYS.right]]:
		var c: Vector2i = run.soul + option[1]
		if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)):
			continue
		var k := Dodge.index(c.x, c.y)
		var score := 0.0 if option[0] == "" else 0.2
		for h in run.hazards:
			if DodgeRun.CATCHES.has(h.kind) or h.has("rule") or h.end <= t or not shown(h, t):
				continue
			if h.cells.has(k):
				score += 100.0 if t >= h.hit else (10.0 if h.hit < t + SOON_MS else 1.0)
		score += 0.5 * _to_catch(run, c, t)
		if score < best:
			best = score
			best_key = option[0]
	if run.mirror:
		return {"up": "down", "down": "up", "left": "right", "right": "left"}.get(best_key, best_key)
	return best_key


## Whether a hazard is on the screen at `t` (a thing flying in shows only late; a trap shows only for a moment).
static func shown(h: Dictionary, t: float) -> bool:
	if t >= h.hit:
		return true
	if h.has("shows") and h.hit - t > float(h.shows):
		return false
	return t >= h.warn


## How many steps from `c` to the nearest thing still to be caught, 0 when there is none.
static func _to_catch(run, c: Vector2i, t: float) -> float:
	var best := 0.0
	var found := false
	for h in run.hazards:
		if not DodgeRun.CATCHES.has(h.kind) or h.get("taken", false) or h.end <= t:
			continue
		for k in h.cells:
			var d: float = absi(int(k) % Dodge.COLS - c.x) + absi(int(k) / Dodge.COLS - c.y)
			if not found or d < best:
				best = d
				found = true
	return best
