## Pictures of the monster-initiated conversation panel, every species, the highlighted reply moving down the list, and the
## typing card, all from ONE window (a window is opened once; nothing here relaunches it). Nothing reaches the player's saves.
##   godot --path . -s res://tools/social_panel_shots.gd -- out=/some/dir [only=rock] [nofocus]
## `only=<species>` takes one species' offer (rock is the default set's first); without it each of the five is shown.
extends SceneTree

const Content = preload("res://src/rules/content.gd")
const Flags = preload("res://src/utils/flags.gd")
const Monster = preload("res://src/rules/monster.gd")

const NAMES := {"rock": "GRANITE", "bandit": "PIP", "slime": "MALLOW", "snake": "SLITHER", "dragon": "CINDER"}
const TRAITS := {"rock": [], "bandit": ["jumpy"], "slime": ["shy"], "snake": ["secretive"], "dragon": ["proud"]}

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "no-wick", "seed=7042"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_run()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("social_panel_shots: %s" % name)


func _run() -> void:
	var story_setting = root.get_node("Store").get_value("story_cg")
	root.get_node("Store").set_value("story_cg", false)
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(0.5)
	await _game._begin()
	await _wait(0.3)
	var flow = _game.flow
	var s = flow.state
	var kinds: Array = [Flags.value("only")] if Flags.value("only") != "" else ["rock", "bandit", "slime", "snake", "dragon"]
	for species in kinds:
		var m = Monster.given({"species": species, "genre": "bullet", "hp": 40, "boss": species == "dragon"}, s.floor_map.monsters[0].cell, NAMES[species], TRAITS[species], {"friendliness": 25.0, "anger": 55.0, "fear": 30.0})
		m.mood = {"id": species, "goal": Content.table("moods")[species].goal}
		m.hp = m.max_hp - 11 # a wounded foe, so a heal has room to show
		s.floor_map.monsters[0] = m
		s.hp = maxi(1, s.max_hp - 7)
		s.gold = 9
		await flow.exclusive(func(): await flow.go("intro", {"foe": m}))
		await flow.exclusive(func(): await flow.go("menu"))
		m.social.pending = true
		await flow.exclusive(func(): await flow.go("menu"))
		for i in 5:
			s.selected = i
			await _wait(0.25)
			await _shot("%s_%d" % [species, i + 1])
		s.selected = 0
		await flow.press("4")
		await _wait(0.3)
		await _shot("%s_typing" % species)
		await flow.press("cancel")
		await flow.exclusive(func(): await flow.go("explore"))
	if Flags.value("only") == "":
		# the same card in a compact window: every control must still fit
		DisplayServer.window_set_size(Vector2i(840, 640))
		var m = Monster.given({"species": "rock", "genre": "bullet", "hp": 40}, s.floor_map.monsters[0].cell, "GRANITE", [], {"friendliness": 25.0, "anger": 55.0, "fear": 30.0})
		m.mood = {"id": "rock", "goal": Content.table("moods")["rock"].goal}
		s.floor_map.monsters[0] = m
		await flow.exclusive(func(): await flow.go("intro", {"foe": m}))
		await flow.exclusive(func(): await flow.go("menu"))
		m.social.pending = true
		await flow.exclusive(func(): await flow.go("menu"))
		await _wait(0.5)
		await _shot("compact")
	if story_setting == null:
		root.get_node("Store").remove("story_cg")
	else:
		root.get_node("Store").set_value("story_cg", story_setting)
	print("social_panel_shots: written to %s" % _out)
	quit()
