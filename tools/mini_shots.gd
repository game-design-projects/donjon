## Pictures of the mini-games (#320, #341), to look at: each one's card waiting for a key (its demo playing small in its screen,
## the big key under it), the key sending it (the screen growing into the box), and the game itself being played by the one who
## knows its rule (src/rules/mini_bot.gd). It needs a real window:
##   godot --path . -s res://tools/mini_shots.gd -- out=/some/dir [only=beats,guard] [reel=beats,guard] [first] [nofocus]
## The monsters' own games are taken only when `only=` names them.
## Each game gives `<id>_watch_<ms>.png` (the card, ms after it came up), two `<id>_play_<ms>.png` (ms after the game started) and,
## for the games named in `reel=`, `<id>_reel_<nnn>.png` every REEL_MS from the card coming up to well into the game, for a GIF.
## `first` makes each card a first look (no key until its demo has played a whole round). Nothing reaches the player's saves.
extends SceneTree

const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const MiniBot = preload("res://src/rules/mini_bot.gd")
const Stakes = preload("res://src/rules/stakes.gd")

const PRESS_GAP_MS := 90.0
const LEVEL := 2
const WATCH_AT := [2600.0, 6200.0] # pictures of the card, ms after it came up
const SEND_AT := 7000.0 # when the key that sends the card is pressed (a first look: once its demo has played a round, too)
const PLAY_AT := [1600.0, 3400.0] # pictures of the game, ms after it started
const END_SHOT_MS := 200.0 # a picture of the game still owed this close to its end is taken now
const REEL_MS := 120.0
const REEL_AFTER_MS := 2600.0 # how far into the game a reel goes

var _out := ""
var _game
var _pressed_at := -1e9


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://mini_shots"))
	var only: Array = Array(Flags.value("only").split(",", false)) if Flags.value("only") != "" else []
	var reels: Array = Array(Flags.value("reel").split(",", false)) if Flags.value("reel") != "" else []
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
	for id in Stakes.ids() + Stakes.monster_ids(): # a monster's games too (docs/MONSTER_GAMES.md), with `only=`
		if (only.is_empty() and Stakes.is_monster_game(id)) or (not only.is_empty() and not only.has(id)):
			continue
		await _play(flow, id, reels.has(id), Flags.on("first"))
	print("mini_shots: written to %s" % _out)
	quit()


## One mini-game of `id`: its card, a key, and the game played by the bot, with pictures along the way (every REEL_MS with `reel`).
func _play(flow, id: String, reel: bool, first: bool) -> void:
	var s = flow.state
	s.banner = null
	await flow.go("wait", {"pressure": 1.0})
	await _until("dodge")
	var stakes: Dictionary = Stakes.teach(Stakes.chosen(1)) if first else Stakes.chosen(LEVEL)
	s.dodge = DodgeRun.start(id, 1.0, false, 0, flow.clock, {}, 0.85, {}, "", stakes)
	var run = s.dodge
	var up: float = flow.clock
	var watch: Array = WATCH_AT.duplicate()
	var play: Array = PLAY_AT.duplicate()
	var next_reel := up
	var frame := 0
	while s.dodge == run and not run.is_over(flow.clock):
		s.hp = 999
		var now: float = flow.clock
		if reel and now >= next_reel:
			next_reel += REEL_MS
			await _shot("%s_reel_%03d" % [id, frame])
			frame += 1
		if run.watching:
			if not watch.is_empty() and now - up >= float(watch[0]):
				await _shot("%s_watch_%04d" % [id, int(watch.pop_front())])
			if watch.is_empty() and now - up >= SEND_AT and run.can_go(now):
				await flow.press("confirm")
				print("mini_shots: %s sent %.1f s after its card came up" % [id, (now - up) / 1000.0])
		else:
			if now >= run.t0 and not play.is_empty() and (now - run.t0 >= float(play[0]) or run.end_t - now <= END_SHOT_MS):
				play.pop_front()
				await _shot("%s_play_%04d" % [id, int(now - run.t0)]) # a game over sooner (one dug out early) is taken in its last moments
			if play.is_empty() and (not reel or now - run.t0 >= REEL_AFTER_MS):
				break
			if now >= run.t0 and now - _pressed_at >= PRESS_GAP_MS and not flow.busy:
				var key := MiniBot.key(run, now)
				if key != "":
					_pressed_at = now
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
