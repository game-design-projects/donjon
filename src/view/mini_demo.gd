## The demo on a mini-game's card (#320): the game itself, played by the one who knows its rule (rules/mini_bot.gd), at level 1 and
## with nothing at stake, in the box where the real game will be. It is a DodgeRun of its own, stepped here from the card's clock, so
## what it shows is always the real rule and the real picture (view/overlay.gd draws it with the game's own views); a game's rule
## changed means its demo changed. It plays on from a moment in (`PREROLL_MS`) so even a short card shows the game going, and starts
## again a little after it is over. `key` and `key_at` say which arrow the player in the demo last pressed, for the glyphs that light
## up with it (MiniView.keys).
extends RefCounted

const DodgeRun = preload("res://src/rules/dodge_run.gd")
const MiniBot = preload("res://src/rules/mini_bot.gd")
const Rng = preload("res://src/utils/rng.gd")

const PREROLL_MS := 900.0 # how far into the game the demo already is when the card comes up
const TICK_MS := 16.0
const PRESS_GAP_MS := 110.0 # the least time between two presses: a player's hands, not a machine's
const REST_MS := 600.0 # how long a finished demo is left on the screen before it starts again
const MOST_MS := 9000.0

var genre := ""
var run = null
var t := 0.0 # the demo's own clock, which its run and its picture read
var key := "" # the arrow the demo last pressed
var key_at := -1e9 # when, on the demo's clock
var _rng: Rng
var _round := 0
var _last_press := -1e9
var _over_at := -1.0
var _owed := 0.0


static func make(genre_id: String) -> Object:
	var d = new()
	d.genre = genre_id
	d._start()
	d.play(PREROLL_MS)
	return d


## Let `dt` ms go by: the demo plays on a tick at a time, and starts over once it has finished and rested.
func play(dt: float) -> void:
	_owed = minf(_owed + dt, 1000.0)
	while _owed >= TICK_MS:
		_owed -= TICK_MS
		t += TICK_MS
		if _over_at >= 0.0:
			if t - _over_at >= REST_MS:
				_start()
			continue
		run.update(t, _rng) # nothing is at stake here: a hit, a star or a heart means nothing to the demo
		if run.is_over(t) or t >= MOST_MS:
			_over_at = t
			continue
		if t - _last_press >= PRESS_GAP_MS:
			var k := MiniBot.key(run, t)
			if k != "":
				var d: Vector2i = MiniBot.KEYS[k]
				run.press(d.x, d.y, t)
				_last_press = t
				key = k
				key_at = t


func _start() -> void:
	_round += 1
	_rng = Rng.new(7001 + _round * 31 + genre.length())
	run = DodgeRun.start(genre, 1.0, false, 0, 0.0, {}, 1.0, {}, "", {"level": 1, "lead": 0.0})
	t = 0.0
	key = ""
	key_at = -1e9
	_last_press = -1e9
	_over_at = -1.0
	_owed = 0.0
