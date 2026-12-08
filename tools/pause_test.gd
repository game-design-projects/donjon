## Esc (and a pad's Start) is the pause menu in every state of a run: the scene is built for real, every stage the flow has and every
## layer over the game is brought up, and Esc is sent down the same road a key press takes (`Viewport.push_input`: the layers' own
## `_input`, the text boxes, then the scene). Each one has to open the menu at once, hold the game's clock and the stage still while
## it is up, let nothing through to the game underneath, and resume from where it was on the next Esc. The 16 mini-games are played
## both on their card and in play. Prints a line a state.
##   godot --headless --path . -s res://tools/pause_test.gd -- nosave nosound
extends "res://tools/test_base.gd"

const Flags = preload("res://src/utils/flags.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Keepsakes = preload("res://src/rules/keepsakes.gd")
const Stakes = preload("res://src/rules/stakes.gd")
const Transitions = preload("res://src/game/transitions.gd")

const FRAMES := 4 # frames the game is given to move on while held

var _game


func _name() -> String:
	return "pause_test"


func _run() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound", "seed=11", "skill-combat"]))
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await process_frame
	await _game._begin()
	await process_frame
	await _stages()
	await _layers()
	await _minis()
	await _start_button()
	await _held_and_spare()
	_game.queue_free()
	await process_frame
	_finish()


# ---------------------------------------------------------------- keys

func _esc(pressed := true, echo := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = pressed
	e.echo = echo
	return e


func _start() -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_START
	e.pressed = true
	return e


func _letter(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code as Key
	e.physical_keycode = code as Key
	e.pressed = true
	return e


func _send(event: InputEvent) -> void:
	root.push_input(event) # the whole road: `_input` of the layers and the gate, the focused box, then `_unhandled_input`


func _frames(n := FRAMES) -> void:
	for _i in n:
		await process_frame


# ---------------------------------------------------------------- the round trip

## With `what` in the state it is in: Esc opens the menu, the game holds still, keys for the game go nowhere, Esc comes back and the
## game goes on from there. `key` is the press that pauses and the press that resumes ("esc" or "start").
func _round_trip(what: String, key := "esc", runs_after := true) -> void:
	var game = _game
	var flow = game.flow
	var s = flow.state
	var stage: String = s.stage
	var hp: int = s.hp
	var cell: Vector2i = s.cell
	var dodge = s.dodge
	await _frames(2)
	_check(not game._pause.visible, "%s: not paused to begin with" % what)
	_send(_esc() if key == "esc" else _start())
	var clock: float = game._clock_ms
	var flow_clock: float = flow.clock
	await _frames()
	var shown: bool = game._pause.visible
	_check(shown, "%s: %s opens the pause menu" % [what, key])
	_check(game._clock_ms == clock and flow.clock == flow_clock, "%s: the clock holds (%.0f, %.0f ms)" % [what, game._clock_ms - clock, flow.clock - flow_clock])
	_check(s.stage == stage and s.hp == hp and s.cell == cell and s.dodge == dodge, "%s: the stage, health, square and attack are as they were (%s, %d HP)" % [what, s.stage, s.hp])
	# keys for the game that the menu does not use: none gets through
	var map_before: bool = game.map_open()
	var journal_before: bool = game._journal.visible
	var trophy_before: bool = game._trophy.visible
	for code in [KEY_M, KEY_J, KEY_K, KEY_I]:
		_send(_letter(code))
	await _frames(2)
	_check(game.map_open() == map_before and game._journal.visible == journal_before and game._trophy.visible == trophy_before, "%s: M, J, K and I do nothing under the menu" % what)
	_check(s.stage == stage and s.hp == hp and s.cell == cell, "%s: still the same after those keys" % what)
	if not shown:
		game._resume()
		return
	_send(_esc() if key == "esc" else _start())
	await _frames()
	_check(not game._pause.visible, "%s: %s again resumes" % [what, key])
	if runs_after: # under the journal, the achievements or a story's picture the game holds still anyway
		var after: float = game._clock_ms
		await _frames()
		_check(game._clock_ms > after, "%s: the clock runs again" % what)


# ---------------------------------------------------------------- every stage

func _fresh() -> void:
	var game = _game
	if game._pause.visible:
		game._resume()
	if game.map_open():
		game.show_map(false)
	game._teleporting = false
	game.flow.busy = false
	await game.flow.new_run()
	game.flow._keys_back_at = -1.0
	await _frames(2)


## Bring a new floor until `has` is true of it (a trader, someone asking, a lord's envoy are not on every floor).
func _floor_with(has: Callable) -> bool:
	for _i in 60:
		await _fresh()
		if has.call(_game.flow.state.floor_map):
			return true
	return false


func _foe():
	return _game.flow.state.floor_map.monsters[0]


func _stages() -> void:
	var game = _game
	var flow = game.flow
	# the stage names the flow has, each reached the way the game reaches it
	var covered := {}
	await _fresh()
	covered["explore"] = true
	await _round_trip("explore, standing")
	flow.press("left") # a turn begun and not finished
	await _round_trip("explore, turning")
	await _fresh()
	flow.press("up")
	await _round_trip("explore, walking")
	await _fresh()
	await flow.go("camp")
	covered["camp"] = flow.state.stage == "camp"
	await _round_trip("camp")
	await _fresh()
	flow.state.floor_map.merchant = {"cell": Vector2i(1, 1), "stock": ["salve"]}
	await flow.go("trade")
	covered["trade"] = flow.state.stage == "trade"
	await _round_trip("trade")
	await _fresh()
	flow.state.floor_map.quester = {"cell": Vector2i(1, 1), "species": "slime", "name": "old chert", "kind": "fetch", "target": -1, "want": "", "taken": false}
	await flow.go("request")
	covered["request"] = flow.state.stage == "request"
	await _round_trip("request")
	await _fresh()
	var asp := Envoys.asker("coil_hiss", flow.state.cell)
	await flow.go("envoy", {"who": asp})
	covered["envoy"] = flow.state.stage == "envoy"
	await _round_trip("envoy")
	await flow.press("1")
	covered["envoy_say"] = flow.state.stage == "envoy_say"
	await _round_trip("envoy_say, typing")
	await _fresh()
	var s = flow.state
	await flow.go("keepsake", {"offered": Keepsakes.offer(s.run_seed, s.depth, []), "from": "A CHAMPION", "lines": []})
	covered["keepsake"] = s.stage == "keepsake"
	await _round_trip("keepsake")
	await _fresh()
	s = flow.state
	await flow.go("end")
	covered["end"] = s.stage == "end"
	await _round_trip("the stairs (end)")
	await flow.go("last_say")
	covered["last_say"] = s.stage == "last_say"
	await _round_trip("last_say, typing")
	# the fight
	await _fresh()
	s = flow.state
	await flow.go("intro", {"foe": _foe()})
	covered["intro"] = s.stage == "intro"
	await _round_trip("fight intro")
	await flow.go("menu")
	covered["menu"] = s.stage == "menu"
	await _round_trip("fight menu")
	await flow.go("act")
	covered["act"] = s.stage == "act"
	await _round_trip("ACT menu")
	await flow.go("talk")
	covered["talk"] = s.stage == "talk"
	await _round_trip("talk, typing")
	await flow.go("menu")
	await flow.go("items")
	covered["items"] = s.stage == "items"
	await _round_trip("items")
	await flow.go("menu")
	await flow.go("skills")
	covered["skills"] = s.stage == "skills"
	await _round_trip("skills")
	await flow.go("menu")
	await flow.go("fightbar", {})
	covered["fightbar"] = s.stage == "fightbar"
	await _round_trip("the strike bar")
	await flow.go("menu")
	await flow.go("social")
	covered["social"] = s.stage == "social"
	await _round_trip("a monster's offer (social)")
	s.social_typing = true
	await _round_trip("a monster's offer, typing a reply")
	s.social_typing = false
	await flow.go("menu")
	await flow.go("wait", {"pressure": 1.0})
	covered["wait"] = s.stage == "wait"
	await _round_trip("the monster winding up")
	await flow.go("dodge", {"pressure": 1.0})
	covered["dodge"] = s.stage == "dodge"
	await _round_trip("dodging the monster's attack")
	game._clock_ms += 800.0
	await _frames()
	await _round_trip("dodging, a moment in")
	s = flow.state
	s.stage = "dodge"
	s.hp = 0
	await flow.go("dead")
	covered["dead"] = s.stage == "dead"
	await _round_trip("dead")
	await _fresh()
	s = flow.state
	var friend = s.floor_map.monsters.filter(func(x): return not x.boss and not x.is_gone()).front()
	await flow.go("intro", {"foe": friend})
	await flow.go("menu")
	await flow.encounter.defeat(friend, "spared")
	await _frames()
	covered["ask"] = s.stage == "ask"
	if s.stage == "ask":
		await _round_trip("the spared one asks to come along")
	var missing := Transitions.stages().filter(func(name): return not covered.get(name, false))
	_check(missing.is_empty(), "every stage of the flow was brought up (missing: %s)" % [missing])


# ---------------------------------------------------------------- the layers over the game

func _layers() -> void:
	var game = _game
	var flow = game.flow
	await _fresh()
	game.show_map(true)
	_check(game.map_open(), "the full map is up")
	await _round_trip("the full map")
	_check(game.map_open(), "the map is still there after the pause")
	game.show_map(false)
	game._unhandled_input(_letter(KEY_J))
	await _frames()
	_check(game._journal.visible, "the journal is up")
	await _round_trip("the journal", "esc", false)
	_check(game._journal.visible and game._journal.process_mode == Node.PROCESS_MODE_INHERIT, "the journal is still there, and live again, after the pause")
	game._journal.close()
	await _frames()
	game.show_trophies()
	_check(game._trophy.visible, "the achievements are up")
	await _round_trip("the achievements (K)", "esc", false)
	game._trophy.close()
	await _frames()
	game._story.visible = true # headless has no picture to show; the layer that takes every key is what is tested
	_check(game._story.visible, "a story's picture is up")
	await _round_trip("a story's picture", "esc", false)
	_check(game._story.visible and game._story.process_mode == Node.PROCESS_MODE_INHERIT, "the picture stays, and goes on, after the pause")
	game._story.visible = false
	game._story.closed.emit()
	await _frames()
	# the warp's veil and Jev's question out
	await _fresh()
	game._teleporting = true
	await _round_trip("mid-warp (input held off)")
	game._teleporting = false
	flow.busy = true
	await _round_trip("busy (a question to Jev is out)")
	flow.busy = false
	# the achievements opened from the pause menu are the menu's: Esc there puts them away, and the menu is under them
	_send(_esc())
	await _frames()
	game.show_trophies()
	_check(game._trophy.visible and game._pause.visible and game._trophy.process_mode == Node.PROCESS_MODE_INHERIT, "from the menu the achievements are live over it")
	_send(_esc())
	await _frames()
	_check(not game._trophy.visible and game._pause.visible, "Esc puts them away and the menu is still there")
	_send(_esc())
	await _frames()
	_check(not game._pause.visible, "and one more Esc resumes")


# ---------------------------------------------------------------- the 16 mini-games

func _minis() -> void:
	var game = _game
	var flow = game.flow
	var ids: Array = Stakes.ids()
	_check(ids.size() >= 16, "there are many games, shared and every kind's own (%d)" % ids.size())
	for id in ids:
		await _fresh()
		var s = flow.state
		s.foe = _foe()
		await flow.go("dodge", {"drill": id})
		if s.stage != "dodge":
			_check(false, "%s: could not start it (%s)" % [id, s.stage])
			continue
		await _round_trip("%s, on its card" % id)
		var run = s.dodge
		_check(run != null and run.watching, "%s: its card still waits for a key after the pause" % id)
		run.go(flow.clock) # the card's key (#341); what a key does there is minigames_test's and features_test's
		game._clock_ms += float(Stakes.table().card.zoom_ms) + 300.0
		await _frames(2)
		if s.stage == "dodge" and run == s.dodge:
			var elapsed: float = flow.clock - float(run.t0 if "t0" in run else 0.0)
			await _round_trip("%s, in play" % id)
			_check(s.dodge == run and s.stage == "dodge", "%s: the same game, not ended or restarted by the pause (%.0f ms in)" % [id, elapsed])
		else:
			_check(false, "%s: not in play after its card (%s)" % [id, s.stage])


# ---------------------------------------------------------------- Start, a held Esc

func _start_button() -> void:
	var game = _game
	await _fresh()
	await _round_trip("explore, by Start", "start")
	await game.flow.go("intro", {"foe": _foe()})
	await _round_trip("fight intro, by Start", "start")
	await game.flow.go("menu")
	await game.flow.go("wait", {"pressure": 1.0})
	await game.flow.go("dodge", {"pressure": 1.0})
	await _round_trip("dodging, by Start", "start")
	# Start resumes from a page of the menu too
	_send(_esc())
	await _frames()
	game._pause.push(func(): return {"title": "X", "items": [], "body": "a page"})
	_send(_start())
	await _frames()
	_check(not game._pause.visible, "Start resumes from a page inside the menu, not just back one page")


func _held_and_spare() -> void:
	var game = _game
	await _fresh()
	_send(_esc(true, true)) # a repeat of a key held down: nothing
	await _frames()
	_check(not game._pause.visible, "a held Esc's repeats do not open the menu")
	_send(_esc())
	_send(_esc(true, true))
	await _frames()
	_check(game._pause.visible, "and do not shut it either")
	_send(_esc(false))
	await _frames()
	_check(game._pause.visible, "the release of Esc changes nothing")
	game._resume()
	# the title card is not a run: Esc there still leaves for the main menu (its own hint)
	_check(game._on_title == false, "no title card in a run")
