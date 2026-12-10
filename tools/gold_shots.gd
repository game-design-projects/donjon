## A picture of each floor's walls after the true ending, to see the melted gold thin out on the way up
## (Floors.gold_share, `gold` in view/shaders/wire.gdshader). It needs a real window:
##   godot --path . -s res://tools/gold_shots.gd -- out=/some/dir floor=3 [nofocus]
## One run takes one floor's picture (`floor=N`, 1 without it). Nothing reaches the player's saves.
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")

var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7"]))
	var out: String = Flags.value("out", ProjectSettings.globalize_path("user://gold_shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var store = root.get_node("Store")
	store._persist = false
	store.set_value("gold_melted", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await create_timer(0.6).timeout
	await _game._begin()
	var waited := 0.0
	while (_game.flow.state.stage != "explore" or _game._story.visible) and waited < 20.0:
		if _game._story.visible: # a story picture holds the game until a key
			var key := InputEventKey.new()
			key.pressed = true
			key.keycode = KEY_ENTER
			Input.parse_input_event(key)
		await create_timer(0.1).timeout
		waited += 0.1
	await create_timer(1.6).timeout
	_game.flow.state.banner = null
	await create_timer(0.4).timeout
	await process_frame
	RenderingServer.force_draw()
	var depth: int = _game.flow.state.depth
	root.get_texture().get_image().save_png("%s/gold_b%df.png" % [out, depth])
	print("gold_shots: B%dF, gold-walls %s" % [depth, str(_game.flow.state.viewing("gold-walls"))])
	quit()
