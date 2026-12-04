## Pictures of the 4 trinkets at work in the last fight (rules/trinkets.gd, view/overlay.gd): the soul on fire with the trinkets
## turning round it, and a square burning away as the soul touches it. It needs a real window:
##   godot --path . -s res://tools/trinket_shots.gd -- out=/some/dir [nofocus] [only=ending]
## `only=ending` takes the true ending's pictures instead (the trinkets bringing him back, the question, the hoard melting).
## Nothing reaches the player's saves (the `nosave` flag is always on).
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7", "floor=5"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://trinket_shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	root.get_node("Store")._persist = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	else:
		DisplayServer.window_move_to_foreground()
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(0.6)
	await _game._begin()
	await _wait(0.4)
	var flow = _game.flow
	await _until("explore")
	if Flags.value("only") == "ending":
		await _ending_shots()
		quit()
		return
	flow.trinkets = Trinkets.clans()
	var s = flow.state
	var m = s.floor_map.monsters.filter(func(x): return x.boss).front()
	s.rotate_mini_games = false
	s.max_hp = 999
	s.hp = 999
	await flow.go("intro", {"foe": m})
	await _until("menu")
	s.banner = null
	await flow.go("wait", {"pressure": 1.0})
	await _until("dodge")
	await _until("dodge") # and whatever the foe says as the swing lands
	await _wait(0.5)
	await _shot("1_the_fire_is_told")
	s.banner = null
	var run = s.dodge
	run.end_t = flow.clock + 60000.0
	run.next_t = flow.clock + 60000.0
	run.hazards = []
	await _wait(0.6)
	await _shot("2_soul_on_fire")
	run.add_hazard(flow.clock, Dodge.row_cells(run.soul.y), 300.0 * run.pace, 3000.0, "fire")
	await _wait(0.2)
	await _shot("3_a_row_coming")
	await _wait(0.2)
	await _shot("4_it_burns_away")
	await _wait(0.25)
	await _shot("5_after")
	print("trinket_shots: hp %d of %d, hazards left %d" % [s.hp, s.max_hp, run.hazards.size()])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(stage: String) -> void:
	var waited := 0.0
	while _game.flow.state.stage != stage and waited < 20.0:
		if _game._story.visible: # a story picture holds the game until a key
			var key := InputEventKey.new()
			key.pressed = true
			key.keycode = KEY_ENTER
			Input.parse_input_event(key)
		elif _game.flow.state.hint == "ANY KEY CONTINUE":
			await _game.flow.press("confirm")
		await _wait(0.1)
		waited += 0.1


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("trinket_shots: %s" % name)


## The true ending, played for pictures (`ending` on the command line): the trinkets going into him, the question with its box,
## an answer on its way into the drawing, Wick's gold, the hoard melting, and the next run's walls.
func _ending_shots() -> void:
	var flow = _game.flow
	var story = _game._story
	while story.visible: # the run's own opening
		await _key()
		await _wait(0.7)
	flow.trinkets = Trinkets.clans()
	var s = flow.state
	var boss = s.floor_map.monsters.filter(func(x): return x.boss).front()
	boss.gone = "slain"
	flow.encounter._after_the_last(boss, "slain")
	await _picture("vexalith_revived") # past his tears and his bones
	await _wait(1.5)
	await _shot("e1_trinkets_going_in")
	await _wait(1.7)
	await _shot("e2_he_lives")
	await _wait(1.0)
	await _key()
	await _wait(0.8)
	s.cell = s.floor_map.stairs
	await flow.go("end", {})
	await _wait(0.5)
	await _shot("e3_the_door_opens")
	await flow.press("1")
	await _picture("last_question")
	await _wait(1.2)
	await _shot("e4_the_question")
	story._box.text = "asdfgh"
	story._box.text_submitted.emit("zzz")
	await _picture("last_question")
	await _wait(0.8)
	await _shot("e5_not_an_answer")
	story._box.text = "I want to stay with you"
	await _wait(0.3)
	await _shot("e6_typed")
	story._box.text_submitted.emit("I want to stay with you")
	await _picture("vexalith_hope")
	await _wait(0.5)
	await _shot("e7_the_words_go_in")
	await _wait(1.8)
	await _shot("e8_his_hope")
	await _key()
	await _picture("wick_gold")
	await _wait(1.2)
	await _shot("e9_wick_gives_it_back")
	await _key()
	await _picture("end_true")
	await _wait(1.2)
	await _shot("e10_the_hoard_melts")
	await _key()
	await _picture("relic")
	await _wait(2.2)
	await _shot("e10b_the_relic")
	await _key()
	await _wait(0.9)
	await _shot("e10c_the_ending_log")
	await flow.press("1") # NEW RUN
	await _picture("premise_melted")
	await _wait(1.2)
	await _shot("e11_next_run_opens")
	await _key()
	await _wait(1.4)
	flow.state.banner = null
	await _wait(0.3)
	await _shot("e12_gold_in_the_walls")
	print("trinket_shots: melted %s, trinkets %s" % [flow.gold_melted, str(flow.trinkets)])


## Wait for story picture `id` to be the one up, sending away whatever is up before it.
func _picture(id: String) -> void:
	var waited := 0.0
	while _game._story.showing() != id and waited < 15.0:
		if _game._story.visible:
			await _key()
		await _wait(0.35)
		waited += 0.35


func _key() -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ENTER
	Input.parse_input_event(key)
	await process_frame
