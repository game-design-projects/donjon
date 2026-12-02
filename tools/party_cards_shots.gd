## Pictures of the fight screen's party cards, beside the dodge box: a full party (a monster, the slime whose shield this fight
## has spent, and Wick, who lends no strength), and the quickest fight with nobody at all, to see the box has room where they
## stand. It needs a real window (it opens one briefly):
##   godot --path . -s res://tools/party_cards_shots.gd -- out=/some/dir seed=7
## Without `out` the pictures go to user://party-cards. Nothing reaches the player's saves (`nosave` is always on).
extends SceneTree

const Ally = preload("res://src/game/ally.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Flags = preload("res://src/utils/flags.gd")

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://party-cards"))
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var scene = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(scene)
	_game = scene
	await _wait(0.6)
	_game.flow.film_played = true # no story card at the start: the picture is the fight's screen
	_game.flow.story_pictures = func(_id: String) -> bool: return false
	await _game._begin()
	if _game.flow.state.practice:
		await _game.flow.new_run(false)
	await _wait(0.4)
	var flow = _game.flow
	while flow.state.hint == "ANY KEY CONTINUE" or flow.state.stage != "explore":
		await _wait(0.1)
		if flow.state.hint == "ANY KEY CONTINUE":
			await flow.press("confirm")
	_game._story.visible = false
	var s = flow.state
	s.stage = "menu" # the fight's own screen is the picture; the walk has started, so no story waits on a key
	var m = s.floor_map.monsters[0]
	for steps in [4, 3, 2, 1]:
		if _stand_before(m, steps):
			break
	s.max_hp = 9999
	s.hp = 9999
	m.genre = "bullet"
	s.hint = ""
	# the fight's screen, entered without the greeting (no mind asked, so nothing waits on it), shown for the picture and left
	s.foe = m
	s.banner = null # no news over the screen for the picture
	s.stage = "menu"
	await _wait(0.2)
	await _shot("party_none")
	var dodge = DodgeRun.start(str(m.genre), 1.0, bool(m.boss), int(m.turn), flow.clock, s.charms())
	s.dodge = dodge
	s.stage = "dodge"
	s.allies = [Ally.make("bandit", "SLY TAM", 60.0), Ally.make("slime", "GLOP", 60.0), Ally.make("witch", "WICK", 90.0)]
	await _wait(1.6)
	await _shot("party_full")
	s.dodge = null
	print("party_cards_shots: written to %s" % _out)
	quit()


## Stand `steps` cells from the monster, in a straight line with it, looking at it (as `screenshots.gd` does).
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


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("party_cards_shots: %s" % name)
