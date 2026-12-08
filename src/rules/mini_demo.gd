## The demo on a mini-game's card (#320, #341): the game itself, at level 1 and with nothing at stake, played on a script that
## reads as a lesson. The one who knows the rule (rules/mini_bot.gd) does it right (`RIGHT` things done right, or one when the
## game has no time for two), then slips once on purpose until the game's own hit lands (its flash, its shake, a life gone), rests
## on that a moment, and the whole starts over: "this way is good, that way hurts". It runs at `SPEED` of the real clock so the
## eye can follow it.
##
## The script is found, not written by hand: for each game the first seed of the dice and the first way of slipping (`SLIPS`)
## that make a clean start and then a hit are found by playing it through (`plan`, kept per game), so a game's demo always
## shows its real rule and a new game gets one with nothing to write. A game whose mistakes none of those make (a puzzle, where
## doing nothing or pressing at random is not soon hit) gives its bot `static func slip(run, t: float) -> String`: the key a
## player getting it wrong presses now ("" for none), tried as the slip "own" before the rest. A demo is a DodgeRun of its own, stepped from the card's
## clock by the dodge stage while the card waits (stages/dodge.gd), and drawn small in the card's screen (view/mini_view.gd).
extends RefCounted

const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const MiniBot = preload("res://src/rules/mini_bot.gd")
const Rng = preload("res://src/utils/rng.gd")

const SPEED := 0.5 # the demo's clock against the real one
const TICK_MS := 16.0
const PRESS_GAP_MS := 110.0 # the least time between two presses: a player's hands, not a machine's
const RIGHT := 2 # things done right before the slip
const SLIP_MOST_MS := 4500.0 # a way of slipping must be hit within this long, or it is not one
const AFTER_HIT_MS := 1300.0 # the hit's flash, shake and lost life are left on the screen this long before it starts again
const MOST_MS := 14000.0 # a demo that has not finished by then starts again all the same
const LIVES := 3 # the lives the demo's player has, one of which the slip costs (the picture's pips)
const SEEDS := 10
## Ways of getting it wrong, tried in this order: doing nothing, pressing the other way from the right key, stepping onto what
## is about to land (a game of squares), and pressing all the keys round and round.
const SLIPS := ["idle", "opposite", "toward", "mash"]
const OPPOSITE := {"up": "down", "down": "up", "left": "right", "right": "left"}
const MASH := ["up", "right", "down", "left"]

static var _plans := {} # genre -> {seed, slip, right, split}
static var stand_ins := {} # genre -> a script with `slip(run, t)`, used in its bot's place (tools/minigames_test.gd tries the hook with one)

var genre := ""
var run = null
var t := 0.0 # the demo's own clock, which its run and its picture read
var key := "" # the arrow the demo last pressed, and when (the demo's clock)
var key_at := -1e9
var phase := "right" # "right", then "slip", then "after" (the hit landed), then round again
var rights := 0 # things done right so far this round
var right_at := -1e9 # when the last one was done (the picture's sparkle)
var hit_at := -1e9 # when the slip was hit
var slip_at := -1e9 # when the slip began
var loops := 0 # rounds played through to the end: the first-time card waits for one (stages/dodge.gd)
var seed_value := 1
var slip := "idle"
var right_goal := RIGHT
var split := false # the right play and the slip are two goes at the game, one after the other (a game that ends on its one thing done right)
var last_round_ms := 0.0 # how long the last whole round took, on the demo's clock
var _rng: Rng
var _last_press := -1e9
var _owed := 0.0
var _landed := {} # hazard groups that came down without hurting: a dodge done right, in a game of squares
var _mash := 0
var _round_t := 0.0


static func make(genre_id: String) -> Object:
	var p: Dictionary = plan(genre_id)
	var d = _scripted(genre_id, p)
	return d


static func _scripted(genre_id: String, p: Dictionary) -> Object:
	var d = new()
	d.genre = genre_id
	d.seed_value = int(p.seed)
	d.slip = str(p.slip)
	d.right_goal = int(p.right)
	d.split = bool(p.get("split", false))
	d._start()
	return d


## The script of `genre_id`'s demo: the first seed and way of slipping (and how many things done right, two if it has time for
## them) that play a clean start and then a hit. Found once per game by playing it through.
static func plan(genre_id: String) -> Dictionary:
	if _plans.has(genre_id):
		return _plans[genre_id]
	var found := {}
	var ways: Array = (["own"] if own_slip(genre_id) != null else []) + SLIPS
	for split_go in [false, true]:
		for right in [RIGHT, 1]:
			for way in ways:
				for s in range(1, SEEDS + 1):
					var p := {"seed": s, "slip": way, "right": right, "split": split_go}
					if _scripted(genre_id, p).rehearse():
						found = p
						break
				if not found.is_empty():
					break
			if not found.is_empty():
				break
		if not found.is_empty():
			break
	if found.is_empty():
		push_warning("mini_demo: no clean start and slip found for %s; its demo only plays it right" % genre_id)
		found = {"seed": 1, "slip": "", "right": 99, "split": false}
	print_verbose("mini_demo: %s plays %d right from seed %d, then slips by %s" % [genre_id, found.right, found.seed, found.slip])
	_plans[genre_id] = found
	return found


## The script whose `slip(run, t)` gets `genre_id` wrong on purpose, or null: its bot's, when the bot has one.
static func own_slip(genre_id: String):
	if stand_ins.has(genre_id):
		return stand_ins[genre_id]
	var bot: Script = MiniBot.BOTS.get(genre_id)
	if bot != null and bot.get_script_method_list().any(func(m): return m.name == "slip"):
		return bot
	return null


## Forget the script found for `genre_id` (after a stand-in comes or goes), so the next `plan` looks again.
static func forget(genre_id: String) -> void:
	_plans.erase(genre_id)


## Plays one round through, fast, and says whether it went as the script asks: the things done right with no hit, then the slip hit.
func rehearse() -> bool:
	while loops == 0:
		var hits_before: int = run.hits
		var was := phase
		_tick()
		if was == "right" and run.hits > hits_before:
			return false # hit while playing right: not a lesson
		if was == "slip" and phase == "after":
			return hit_at - slip_at <= SLIP_MOST_MS
		if was == "slip" and t - slip_at > SLIP_MOST_MS:
			return false
	return false


## Let `dt` ms of the real clock go by: the demo plays on at `SPEED`, a tick at a time, and starts over once it has rested.
func play(dt: float) -> void:
	_owed = minf(_owed + dt * SPEED, 1000.0)
	while _owed >= TICK_MS:
		_owed -= TICK_MS
		_tick()


## How long one round of the demo takes on the real clock: what a first-time card waits for at least.
func round_ms() -> float:
	var d = _scripted(genre, {"seed": seed_value, "slip": slip, "right": right_goal, "split": split})
	while d.loops == 0:
		d._tick()
	return d.last_round_ms / SPEED


## The lives the demo's player has left this round, for the picture.
func lives() -> int:
	return LIVES - (1 if phase == "after" else 0)


func _tick() -> void:
	t += TICK_MS
	_round_t += TICK_MS
	var hits_before: int = run.hits
	run.update(t, _rng) # nothing is at stake: a hit, a star or a heart means nothing to the demo but its picture
	_count_rights()
	match phase:
		"right":
			if split and (run.is_over(t) or t >= MOST_MS):
				if run.hits == 0 and rights >= right_goal and slip != "":
					_go_again() # done right to the end: now the same game again, got wrong
				else:
					_round_over()
				return
			if rights >= right_goal and slip != "" and not split:
				phase = "slip"
				slip_at = t
		"slip":
			if run.hits > hits_before:
				phase = "after"
				hit_at = t
		"after":
			if t - hit_at >= AFTER_HIT_MS:
				_round_over()
				return
	if phase != "after" and (run.is_over(t) or t >= MOST_MS):
		_round_over()
		return
	if phase == "after" or t - _last_press < PRESS_GAP_MS:
		return
	var k := _key()
	if k != "":
		var d: Vector2i = MiniBot.KEYS[k]
		run.press(d.x, d.y, t)
		_last_press = t
		key = k
		key_at = t


## The key pressed now: the bot's while playing right, the slip's after.
func _key() -> String:
	var right := MiniBot.key(run, t)
	if phase == "right":
		return right
	match slip:
		"own":
			var by = own_slip(genre)
			return str(by.slip(run, t)) if by != null else ""
		"opposite":
			return OPPOSITE.get(right, "")
		"toward":
			return _toward()
		"mash":
			_mash += 1
			return MASH[(_mash / 2) % MASH.size()] if _mash % 2 == 0 else ""
	return ""


## A step onto the square most about to be hit, or "" when none is near: getting a game of squares wrong on purpose.
func _toward() -> String:
	var best := ""
	var most := 0.0
	for k in MiniBot.KEYS:
		var c: Vector2i = run.soul + MiniBot.KEYS[k]
		if not Dodge.in_box(c.x, c.y) or run.blocked.has(Dodge.index(c.x, c.y)):
			continue
		var score := 0.0
		for h in run.hazards:
			if DodgeRun.CATCHES.has(h.kind) or h.end <= t or not h.cells.has(Dodge.index(c.x, c.y)):
				continue
			score += 10.0 if t >= h.hit else 1.0
		if score > most:
			most = score
			best = k
	return best


## Things done right: what the game counts as done right (`wins`), and in a game of squares (or one that asks nothing but not
## to be hit) each thing that came down beside you.
func _count_rights() -> void:
	var count: int = run.wins
	if not MiniBot.has(genre) or run.needs == 0:
		for h in run.hazards:
			if DodgeRun.CATCHES.has(h.kind) or t < h.hit or _landed.has(h.group):
				continue
			if not h.cells.has(Dodge.index(run.soul.x, run.soul.y)):
				_landed[h.group] = true
		count += _landed.size()
	if count > rights:
		right_at = t
	rights = count


func _round_over() -> void:
	loops += 1
	last_round_ms = _round_t
	_start()


## The second go of a split round: the same game from its start, and this time the slip from the first moment.
func _go_again() -> void:
	var t_before := _round_t
	_start()
	_round_t = t_before
	phase = "slip"
	slip_at = t


func _start() -> void:
	_round_t = 0.0
	_rng = Rng.new(7001 + seed_value * 31 + genre.length())
	run = DodgeRun.start(genre, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1, "lead": 0.0})
	t = 0.0
	key = ""
	key_at = -1e9
	phase = "right"
	rights = 0
	right_at = -1e9
	hit_at = -1e9
	slip_at = -1e9
	_last_press = -1e9
	_owed = 0.0
	_landed = {}
	_mash = 0
