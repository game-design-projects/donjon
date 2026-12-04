## Pictures of the 4 trinkets at work in the last fight (rules/trinkets.gd, view/overlay.gd): the soul on fire with the trinkets
## turning round it, and a square burning away as the soul touches it. It needs a real window:
##   godot --path . -s res://tools/trinket_shots.gd -- out=/some/dir [nofocus]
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
