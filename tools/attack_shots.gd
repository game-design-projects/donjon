## Pictures of the monsters' attacks (docs/ATTACKS.md), to look at: for each attack, the monster of its kind wears it in a real
## fight, and the box is caught twice, early (the first time an attack is met, its harmless first wave: drawn faint) and later
## (as it hurts). It needs a real window; on a Mac someone is using, start it in the background and off the screen so it never
## takes the keyboard:
##   open -g -n -W -a /Applications/Godot.app --args --path . --position 4000,4000 --resolution 960x600 \
##     -s res://tools/attack_shots.gd -- nofocus nosound out=/some/dir [only=engulf,lunge] [seed=7]
## Without `only` it takes every kind's four. Nothing reaches the player's saves (`nosave` is always on).
extends SceneTree

const Attacks = preload("res://src/rules/attacks.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Kinds = preload("res://src/rules/kinds.gd")

const EARLY_S := 0.9
const LATER_S := 2.4

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://attack_shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var only: Array = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	var wanted := [] # [attack id, the kind it belongs to]
	for kind in Kinds.all():
		var line: Dictionary = Kinds.info(kind)
		for g in line.get("attacks", [line.genre]):
			if DodgeRun.MINI_GAMES.has(str(g)) and (only.is_empty() or only.has(str(g))):
				wanted.append([str(g), kind])
	var scene = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(scene)
	_game = scene
	await _wait(0.6)
	_game.flow.story_pictures = func(_id: String) -> bool: return false # a story picture holds the clock until it is read
	await _game._begin()
	if _game.flow.state.practice:
		await _game.flow.new_run(false)
	await _wait(0.4)
	await _fight(wanted)
	print("attack_shots: %d attacks written to %s" % [wanted.size(), _out])
	quit()


func _fight(wanted: Array) -> void:
	var flow = _game.flow
	var s = flow.state
	var m = s.floor_map.monsters[0]
	_stand_before(m, 1)
	await flow.go("intro", {"foe": m})
	await _wait(0.4)
	if s.hint == "ANY KEY CONTINUE":
		await flow.press("confirm")
	s.max_hp = 9999 # the camera isn't here to survive, only to look
	s.hp = 9999
	s.rotate_mini_games = false
	for pair in wanted:
		var genre: String = pair[0]
		var kind: String = pair[1]
		m.kind = kind
		m.species = str(Kinds.info(kind).species)
		m.genre = str(Kinds.info(kind).genre)
		m.hp = 9999
		m.max_hp = 9999
		s.attack_pick = genre
		await _until("menu", 40.0)
		if s.stage != "menu":
			push_warning("attack_shots: no menu to start %s from (%s)" % [genre, s.stage])
			continue
		await flow.go("wait", {"pressure": 1.0})
		await _until("dodge", 20.0)
		await _wait(EARLY_S)
		await _shot("%s_%s_1" % [kind, genre])
		await _wait(LATER_S - EARLY_S)
		await _shot("%s_%s_2" % [kind, genre])
		if s.hint == "ANY KEY CONTINUE":
			await flow.press("confirm")


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(stage: String, max_s: float) -> void:
	var waited := 0.0
	if _game.flow.state.stage == "intro" and stage == "menu":
		await _game.flow.press("confirm")
	while _game.flow.state.stage != stage and waited < max_s:
		if _game.flow.state.hint == "ANY KEY CONTINUE":
			await _game.flow.press("confirm")
		await _wait(0.1)
		waited += 0.1


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("attack_shots: %s" % name)


## Stand `steps` cells from the monster, in a straight line with it, looking at it.
func _stand_before(m, steps: int) -> bool:
	var s = _game.flow.state
	for i in 4:
		var c: Vector2i = m.cell
		var n := 0
		while n < steps and s.floor_map.is_open(c - FloorMap.DIRS[i]):
			c -= FloorMap.DIRS[i]
			n += 1
		if n == steps:
			s.cell = c
			s.facing = i
			s.look()
			return true
	return false
