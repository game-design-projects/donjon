## Pictures of the test room, to look at: its row on the main menu, walking in, the view down an aisle, the mini-game stands (facing
## one, the level post, a game started from its stand and the room after it), facing a monster, a fight with a deep one, the room put back after it, the whole map, the champions' row and the way out. It needs a real window:
##   godot --path . -s res://tools/room_shots.gd -- out=/some/dir [nofocus]
## Nothing reaches the player's saves (`nosave` is always on).
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const TestRoom = preload("res://src/rules/test_room.gd")

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://room_shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	else:
		DisplayServer.window_move_to_foreground()
	# its row on the main menu
	var menu = load("res://src/menu/main_menu.tscn").instantiate()
	root.add_child(menu)
	await _wait(0.5)
	for _i in 8:
		if menu.panel._page.items[menu.panel._selected].label == "TEST ROOM":
			break
		menu.panel._gui_input(_key(KEY_DOWN))
	await _wait(0.2)
	await _shot("0_main_menu")
	menu.queue_free()
	await _wait(0.2)
	# walking in
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7", "test-room"]))
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(1.5)
	var flow = _game.flow
	var s = flow.state
	var f = s.floor_map
	await _shot("1_walking_in")
	s.banner = null
	await _wait(0.3)
	await _shot("2_down_the_aisle")
	# the lord, in its stall beside the nearest stands, from the start and from the aisle beside it
	await _shot("2a_the_aisle_from_the_start")
	var lord_at: Vector2i = f.quester.cell
	s.cell = lord_at + FloorMap.DIRS[3]
	s.facing = 1
	s.look()
	await _wait(0.8)
	await _shot("2b_facing_the_lord")
	s.cell = Vector2i(lord_at.x - 1, f.start.y)
	s.facing = TestRoom.FORWARD
	s.look()
	await _wait(0.8)
	await _shot("2c_lord_and_aisle_from_below")
	s.cell = f.start
	s.facing = TestRoom.FORWARD
	s.look()
	# the mini-game stands: facing one, the level post, a game started from its stand, and the room after it
	await flow.press("up")
	await _wait(0.6)
	await flow.press("left")
	await _wait(0.8)
	await _shot("3_facing_a_stand")
	await flow.press("right")
	await _wait(0.8)
	await _shot("4_between_two_stands")
	var post: Dictionary = f.stands.filter(func(st): return st.kind == "level")[0]
	s.cell = post.cell + FloorMap.DIRS[TestRoom.BACK]
	s.facing = TestRoom.FORWARD
	s.look()
	await _wait(0.8)
	await _shot("4a_the_level_post")
	await flow.press("up")
	await flow.press("up")
	await _wait(0.6)
	await _shot("4b_level_3")
	# between two near stands, as a player standing in an aisle sees them: each one's tag must show, above its own token
	for at in [["shuffle", "balloon", "5a_between_shuffle_and_balloon"], ["magnet", "stars", "5b_between_magnet_and_stars"], ["oddone", "dash", "5c_between_oddone_and_dash"]]:
		var left_one: Dictionary = f.stands.filter(func(st): return st.game == at[0])[0]
		s.cell = left_one.cell + FloorMap.DIRS[2] + FloorMap.DIRS[TestRoom.BACK] # the aisle before the pair, looking along the hall at both
		s.facing = TestRoom.FORWARD
		s.look()
		await _wait(0.8)
		await _shot(str(at[2]))
	s.cell = f.start
	s.facing = TestRoom.FORWARD
	s.look()
	await _wait(0.8)
	await _shot("5d_at_the_start")
	var stand: Dictionary = f.stands.filter(func(st): return st.game == "beats")[0]
	s.cell = stand.cell + FloorMap.DIRS[TestRoom.BACK]
	s.facing = TestRoom.FORWARD
	s.look()
	await _wait(0.8)
	await _shot("4c_before_a_stand")
	await flow.press("up")
	await _until("dodge")
	await _wait(0.5)
	await _shot("4d_a_stand_card")
	s.dodge.hazards = []
	s.dodge.end_t = flow.clock
	await _until("explore")
	await _wait(1.2)
	await _shot("4e_back_in_the_room")
	await flow.tick(flow.clock + 60000.0)
	# facing monsters, along B1F's row
	s.cell = Vector2i(f.monsters[0].cell.x, f.start.y)
	s.facing = TestRoom.FORWARD
	s.look()
	await flow.press("left")
	await _wait(0.8)
	await _shot("4f_facing_one")
	# a fight with a deep one, and the room after it
	var deep = f.monsters.filter(func(m): return m.kind == "cobra")[0]
	s.cell = deep.cell + FloorMap.DIRS[2]
	s.facing = 0
	s.look()
	await _wait(0.8)
	await _shot("5_before_a_deep_one")
	await flow.press("up")
	await _until("menu")
	await _wait(0.6)
	await _shot("6_its_fight")
	await flow.encounter.defeat(deep, "slain")
	await _wait(1.2)
	await _shot("7_put_back")
	# the whole floor on the map
	_game.show_map(true)
	await _wait(0.4)
	await _shot("8_full_map")
	_game.show_map(false)
	# the far end: the elites and the champions
	s.cell = Vector2i(f.monsters.map(func(m): return m.cell.x).max(), f.start.y)
	s.facing = TestRoom.FORWARD
	s.look()
	await _wait(0.8)
	await _shot("9_elites_and_champions")
	var champion = f.monsters.filter(func(m): return m.boss)[2]
	s.cell = champion.cell + FloorMap.DIRS[TestRoom.BACK]
	s.facing = TestRoom.FORWARD
	s.look()
	await flow.press("left")
	await flow.press("right")
	await _wait(0.8)
	await _shot("10_a_champion")
	# the way out
	await flow.tick(flow.clock + 60000.0)
	s.cell = f.stairs + FloorMap.DIRS[2] * 2
	s.facing = 0
	s.look()
	await _wait(0.8)
	await _shot("11_the_way_out_ahead")
	await flow.press("up")
	await flow.press("up")
	await _wait(1.2)
	await _shot("12_the_way_out")
	await flow.press("1")
	await _wait(0.3)
	_game._open_pause()
	await _wait(0.3)
	await _shot("13_pause")
	print("room_shots: written to %s" % _out)
	quit()


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(stage: String) -> void:
	var waited := 0.0
	while _game.flow.state.stage != stage and waited < 20.0:
		if _game.flow.state.hint == "ANY KEY CONTINUE":
			await _game.flow.press("confirm")
		await _wait(0.1)
		waited += 0.1


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("room_shots: %s" % name)
