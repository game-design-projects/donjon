## Walks the longest corridor of a floor, for a film of it (godot's `--write-movie`): a few seconds of walking with nothing
## in the way. It needs a real window:
##   godot --path . --write-movie /some/dir/walk.avi --fixed-fps 30 -s res://tools/walk_film.gd -- floor=3 [seed=7] [nofocus]
## Nothing reaches the player's saves.
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")

var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev"]))
	root.get_node("Store")._persist = false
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
	var s = _game.flow.state
	var f = s.floor_map
	f.monsters = f.monsters.filter(func(m): return m.boss) # nobody to walk into
	var best := 0
	for y in f.size:
		for x in f.size:
			var c := Vector2i(x, y)
			if not f.is_open(c):
				continue
			for i in 4:
				var run := 0
				var at: Vector2i = c + FloorMap.DIRS[i]
				while f.is_open(at) and not f.monsters.any(func(m): return m.cell == at):
					run += 1
					at += FloorMap.DIRS[i]
				if run > best:
					best = run
					s.cell = c
					s.facing = i
	s.look()
	s.banner = null
	await create_timer(1.0).timeout
	print("mark walk %d (%d cells, B%dF)" % [Engine.get_process_frames(), best, s.depth])
	for step in mini(best - 1, 9):
		await _game.flow.press("up")
		await create_timer(0.38).timeout
		s.banner = null
	await create_timer(0.6).timeout
	quit()
