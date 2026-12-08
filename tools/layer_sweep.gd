## Pictures of a normal floor for the draw order: a monster two cells off, the longest corridor, something on the floor (a chest, a sack)
## and the first moment of a fight. `floor=N` picks the floor.
##   godot --path . -s res://tools/layer_sweep.gd -- out=/some/dir floor=3 [nofocus]
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://layer_sweep"))
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(0.6)
	_game.flow.film_played = true # no story picture at the start: it holds the game still until a key
	_game.flow.story_pictures = func(_id: String) -> bool: return false
	await _game._begin()
	await _wait(0.4)
	_game._story.visible = false
	var flow = _game.flow
	var s = flow.state
	var f = s.floor_map
	s.banner = null
	await _shot("0_start")
	# two monsters in view at once: the first two, looked at from the open cell before the first
	var m = f.monsters[0]
	await _before(m, 2, "1_monster_two_cells")
	await _before(m, 1, "2_monster_next_cell")
	var near: Array = f.monsters.filter(func(o): return o != m and o.cell.distance_to(m.cell) < 6.0)
	if near.size() > 0:
		await _before(near[0], 3, "3_another_monster")
	for t in f.treasure.slice(0, 1):
		await _before_cell(t.cell, 2, "4_chest")
	for p in f.pickups.slice(0, 1):
		await _before_cell(p.cell, 2, "5_sack")
	await _before(m, 1, "6_before_the_fight")
	await flow.press("up")
	await _wait(0.25)
	await _shot("7_fight_first_frames")
	await _wait(0.9)
	await _shot("8_fight")
	print("layer_sweep: written to %s" % _out)
	quit()


func _before(m, steps: int, name: String) -> void:
	await _before_cell(m.cell, steps, name)


func _before_cell(at: Vector2i, steps: int, name: String) -> void:
	var s = _game.flow.state
	var f = s.floor_map
	for i in 4:
		var c: Vector2i = at
		var n := 0
		while n < steps and f.is_open(c - FloorMap.DIRS[i]):
			c -= FloorMap.DIRS[i]
			n += 1
		if n == steps:
			s.cell = c
			s.facing = i
			s.look()
			break
	await _wait(0.8)
	await _shot(name)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("layer_sweep: %s" % name)
