## Walks a floor for a film of it (godot's `--write-movie`), for a trailer. It needs a real window:
##   godot --path . --write-movie /some/dir/walk.avi --fixed-fps 30 -s res://tools/explore_film.gd -- nosave floor=3 [only=crack] [seed=7] [nofocus]
## Without `only` it walks from where the floor starts towards the stairs, turns and all, so the floor is seen opening up
## ahead and on the map; `only=crack` walks into a cracked wall and through it. Monsters other than the champion are taken
## off the floor, so nothing stops the walk. It prints the frame the walk begins on. Nothing reaches the player's saves.
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")

const STEPS := 30

var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev"]))
	root.get_node("Store")._persist = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(0.6)
	await _game._begin()
	var waited := 0.0
	while (_game.flow.state.stage != "explore" or _game._story.visible) and waited < 20.0:
		if _game._story.visible: # a story picture holds the game until a key
			_game._story._age = 99.0
			_game._story._dismiss()
		await _wait(0.2)
		waited += 0.2
	var s = _game.flow.state
	var f = s.floor_map
	f.monsters = f.monsters.filter(func(m): return m.boss) # nobody to walk into
	if f.get("envoys") is Array:
		f.envoys = []
	s.banner = null
	await _wait(1.2)
	if Flags.value("only") == "crack":
		await _crack(s)
	else:
		await _walk(s)
	await _wait(1.0)
	quit()


## Towards the stairs, by the shortest way, stopping short of the champion.
func _walk(s) -> void:
	var f = s.floor_map
	var from := {s.cell: s.cell}
	var queue: Array = [s.cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in FloorMap.DIRS:
			var n: Vector2i = c + d
			if f.is_open(n) and not from.has(n):
				from[n] = c
				queue.append(n)
	var path: Array = []
	var at: Vector2i = f.stairs
	while from.has(at) and at != s.cell:
		path.push_front(at)
		at = from[at]
	print("mark walk %d (%d cells to the stairs, B%dF)" % [Engine.get_process_frames(), path.size(), s.depth])
	for i in mini(STEPS, path.size() - 3):
		await _face(s, FloorMap.DIRS.find(path[i] - s.cell))
		await _game.flow.press("up")
		s.banner = null
		await _wait(0.3)


## Into a cracked wall from three cells back, and on through it.
func _crack(s) -> void:
	var f = s.floor_map
	for y in f.size:
		for x in f.size:
			var c := Vector2i(x, y)
			if not f.is_cracked(c):
				continue
			for i in 4:
				var d: Vector2i = FloorMap.DIRS[i]
				if f.is_open(c - d) and f.is_open(c - d * 2) and f.is_open(c - d * 3):
					s.cell = c - d * 3
					s.facing = i
					s.look()
					await _wait(0.8)
					print("mark crack %d (B%dF)" % [Engine.get_process_frames(), s.depth])
					for step in 5:
						await _game.flow.press("up")
						await _wait(0.5)
					await _wait(1.5)
					return
	print("explore_film: no cracked wall with a run-up on this floor")


func _face(s, facing: int) -> void:
	while facing >= 0 and s.facing != facing:
		await _game.flow.press("right" if (facing - s.facing + 4) % 4 == 1 else "left")
		await _wait(0.22)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
