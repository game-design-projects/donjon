## Pictures of the layering in the test room: the champions' row against the far wall, monsters overlapping, the aisle. `force`
## draws two figures in the wrong order on purpose; the nearer one must still hide the farther.
##   godot --path . -s res://tools/layer_shots.gd -- out=/some/dir [nofocus] [force]
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(Array(OS.get_cmdline_user_args()).filter(func(a): return a != "force") as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7", "test-room"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://layer_shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(1.5)
	var flow = _game.flow
	var s = flow.state
	var f = s.floor_map
	s.banner = null
	print("monsters: ", f.monsters.map(func(m): return [m.kind, m.cell, m.boss]))
	await _wait(0.3)
	var stage = _game._stage
	for tg in stage._tags.values().slice(0, 2):
		print("tag priority ", tg.render_priority, " no_depth ", tg.no_depth_test, " alpha_cut ", tg.alpha_cut)
	for v in [["a_row_from_start", Vector2i(f.start.x, 14), 0], ["b_champions", Vector2i(12, 3), 0], ["c_champions_near", Vector2i(13, 3), 0], ["d_hypno_over_golem", Vector2i(14, 7), 0], ["e_quake_in_the_row", Vector2i(15, 7), 2], ["f_crusher_and_golem", Vector2i(15, 5), 2]]:
		s.cell = v[1]
		s.facing = v[2]
		s.look()
		await _wait(0.9)
		await _shot(v[0])
		if OS.get_cmdline_user_args().has("force") and v[0] == "c_champions_near":
			# the wall drawings drawn last, over the figures: the wrong way round on purpose, for the depth to put right
			for shapes in stage.find_children("Props", "MeshInstance3D", true, false):
				shapes.material_override.render_priority = 50
			await _wait(0.5)
			await _shot("c2_forced_wall_art_last")
		if OS.get_cmdline_user_args().has("force") and v[0] == "d_hypno_over_golem":
			# the near one drawn first and the far one last: the wrong way round on purpose, for the depth to put right
			var near_m = f.monsters.filter(func(m): return m.cell == Vector2i(14, 6))[0]
			var far_m = f.monsters.filter(func(m): return m.cell == Vector2i(14, 4))[0]
			stage._models[near_m].get_meta("material").render_priority = -10
			stage._models[far_m].get_meta("material").render_priority = 10
			await _wait(0.5)
			await _shot("d2_forced_wrong_order")
	print("layer_shots: written to %s" % _out)
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("layer_shots: %s" % name)
