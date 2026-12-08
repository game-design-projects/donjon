## Pictures of the mini-games (#320), to look at: each one's card, then the game itself being played by the one who knows its
## rule (src/rules/mini_bot.gd), at level 1 and at level 5. It needs a real window:
##   godot --path . -s res://tools/mini_shots.gd -- out=/some/dir [only=beats,guard] [nofocus]
## Nothing reaches the player's saves (`nosave` is always on).
extends SceneTree

const Content = preload("res://src/rules/content.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const MiniBot = preload("res://src/rules/mini_bot.gd")
const Stakes = preload("res://src/rules/stakes.gd")

const PRESS_GAP_MS := 90.0
## What is photographed of each game: the level it is played at, how long its card stands, and how long after the card each
## picture is taken (a negative one is of the card itself).
const TAKES := [
	{"level": 3, "lead": 3600.0, "at": [-3300.0, -2400.0, -1500.0, -600.0], "why": [], "kind": "card"},
	{"level": 1, "lead": 200.0, "at": [1900.0], "why": [], "kind": "play"},
	{"level": 5, "lead": 200.0, "at": [1500.0, 3300.0], "why": [], "kind": "play"},
	{"level": 3, "lead": 3600.0, "at": [-3500.0, -3250.0, -3000.0, -2750.0, -2500.0, -2250.0, -2000.0, -1750.0, -1500.0, -1250.0, -1000.0, -750.0, -500.0, -250.0], "why": [], "kind": "reel"},
	{"level": 1, "lead": 600.0, "at": [-300.0, 0.0, 300.0, 600.0, 900.0, 1200.0, 1500.0, 1800.0, 2100.0, 2400.0, 2700.0, 3000.0, 3300.0, 3600.0, 3900.0, 4200.0], "why": [], "tutorial": true, "pace": 0.6, "kind": "teachreel"},
	{"level": 1, "lead": 600.0, "at": [-300.0, 1000.0, 1400.0, 1800.0, 2400.0, 3000.0], "why": [], "tutorial": true, "pace": 0.6, "kind": "teach"},
]

var _out := ""
var _game
var _pressed_at := -1e9


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://mini_shots"))
	var only: Array = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	var takes: Array = Array(Flags.value("takes").split(",", false)) if Flags.value("takes") != "" else []
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	else:
		DisplayServer.window_move_to_foreground()
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(0.6)
	_game.flow.film_played = true # no story picture at the start: it holds the game still until a key
	_game.flow.story_pictures = func(_id: String) -> bool: return false
	await _game._begin()
	await _wait(0.4)
	var flow = _game.flow
	_game._story.visible = false
	var s = flow.state
	var m = s.floor_map.monsters.filter(func(x): return not x.boss).front()
	m.max_hp = 500
	m.hp = 500
	s.rotate_mini_games = false
	s.max_hp = 999
	s.hp = 999
	await flow.go("intro", {"foe": m})
	await _until("menu")
	for id in Stakes.ids():
		if not only.is_empty() and not only.has(id):
			continue
		for take in TAKES:
			if takes.is_empty() or takes.has(take.kind):
				await _play(flow, id, take)
	print("mini_shots: written to %s" % _out)
	quit()


## One dodge of `id` as `take` says, played by the bot, with a picture at each of the take's moments.
func _play(flow, id: String, take: Dictionary) -> void:
	var s = flow.state
	s.banner = null
	await flow.go("wait", {"pressure": 1.0})
	await _until("dodge")
	var rule: Dictionary = Content.table("encounter").genres[id]
	s.dodge = DodgeRun.start(id, 1.0, false, 0, flow.clock, {}, float(take.get("pace", 0.85)), {}, "", {"level": take.level, "why": take.why, "prize": 0, "lead": take.lead, "tutorial": take.get("tutorial", false)})
	s.hint = "%s · %s" % [rule.get("keys", "ARROWS MOVE"), rule.plain]
	var run = s.dodge
	var shots: Array = take.at.duplicate()
	while s.dodge == run and not run.is_over(flow.clock) and not shots.is_empty():
		s.hp = 999
		if flow.clock >= run.t0 + float(shots[0]):
			var at: float = shots.pop_front()
			await _shot("%s_%s_%s" % [id, take.kind, ("c%d" % int(-at)) if at < 0.0 else "%04d" % int(at)])
		if flow.clock - _pressed_at >= PRESS_GAP_MS and not flow.busy:
			var key := MiniBot.key(run, flow.clock)
			if key != "":
				_pressed_at = flow.clock
				await flow.press(key)
		await process_frame
	if s.dodge == run:
		run.end_t = flow.clock # the pictures are taken: the rest of the game is not needed
	await _until("menu")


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
	print("mini_shots: %s" % name)
