## The reward loop on film (#320): a mini-game played by its bot (stars caught fly into the star slot), a hit (a star falls out
## of the slot and health goes), then FIGHT (the slot's stars fly into the strike) and, in a second round, SPARE (they fly into
## the mercy). It writes every frame of it as a picture on a fixed clock, and `ffmpeg` can join them. It needs a real window:
##   godot --path . --fixed-fps 20 -s res://tools/reward_reel.gd -- out=/some/dir [nofocus] [nosound]
##   ffmpeg -y -framerate 20 -i /some/dir/frames/%04d.png -c:v libx264 -pix_fmt yuv420p /some/dir/reel.mp4
## Nothing reaches the player's saves (`nosave` is always on).
extends SceneTree

const Content = preload("res://src/rules/content.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const MiniBot = preload("res://src/rules/mini_bot.gd")
const Stakes = preload("res://src/rules/stakes.gd")

const PRESS_GAP_MS := 90.0

var _out := ""
var _game
var _frames := 0
var _filming := false # off while the game is set up
var _pressed_at := -1e9


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "notips", "nojev", "seed=7"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://reward_reel"))
	DirAccess.make_dir_recursive_absolute(_out + "/frames")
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
	s.max_hp = 20
	s.hp = 14
	await flow.go("intro", {"foe": m})
	await _until("menu")
	# round one: stars caught, one hit, then FIGHT
	_filming = true
	await _mini(flow, "stars", 2, 2200.0)
	await _until("menu")
	await _hold(1.0)
	await flow.press("1")
	await _hold(0.4)
	while s.bar != null and flow.clock < s.bar.t0 + s.bar.dur * 0.5:
		await _hold(0.05)
	await flow.press("confirm")
	await _hold(2.4)
	await _until("menu")
	# round two: a clean game (a star for it too), then SPARE
	await _mini(flow, "stars", 1, -1.0)
	await _until("menu")
	await _hold(1.0)
	flow.dice.pin(0.99)
	await flow.press("3")
	await _hold(2.4)
	await _until("menu")
	# round three: a friendly monster's heart, which is health, and flies to the health bar
	await _mini(flow, "stars", 1, -1.0, true)
	await _hold(1.0)
	print("reward_reel: %d frames in %s/frames" % [_frames, _out])
	quit()


## One dodge of `id` at `level`, played by its bot; `hit_at` ms after its card goes, a hit lands on you (-1: none).
func _mini(flow, id: String, level: int, hit_at: float, heart := false) -> void:
	var s = flow.state
	s.banner = null
	await flow.go("wait", {"pressure": 1.0})
	await _until("dodge")
	var rule: Dictionary = Content.table("encounter").genres[id]
	s.dodge = DodgeRun.start(id, 1.0, false, 0, flow.clock, {}, 0.85, {}, "", Stakes.chosen(level))
	s.hint = "%s · %s" % [rule.get("keys", "ARROWS MOVE"), rule.plain]
	var run = s.dodge
	var hit := false
	var gave := false
	while s.dodge == run and not run.is_over(flow.clock):
		if run.watching: # the card waits for a key
			if run.can_go(flow.clock):
				await flow.press("confirm")
			await _hold(0.0)
			continue
		if heart and not gave and flow.clock >= run.t0 + 900.0:
			gave = true
			var here := Dodge.index(run.soul.x, run.soul.y)
			run.add_hazard(flow.clock, [here], 0.0, 600.0, "heart", {"at": here})
		if hit_at >= 0.0 and not hit and flow.clock >= run.t0 + hit_at:
			hit = true
			run.iframes = 0.0
			run.hurt(flow.clock)
		if flow.clock - _pressed_at >= PRESS_GAP_MS and not flow.busy:
			var key := MiniBot.key(run, flow.clock)
			if key != "":
				_pressed_at = flow.clock
				await flow.press(key)
		await _hold(0.0)


## A frame, and then as many as `seconds` of the fixed clock takes.
func _hold(seconds: float) -> void:
	var n := maxi(1, roundi(seconds * Engine.physics_ticks_per_second / 3.0))
	for i in n:
		await process_frame
		if not _filming:
			continue
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png("%s/frames/%04d.png" % [_out, _frames])
		_frames += 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(stage: String) -> void:
	var waited := 0.0
	while _game.flow.state.stage != stage and waited < 20.0:
		if _game.flow.state.hint == "ANY KEY CONTINUE":
			await _game.flow.press("confirm")
		await _hold(0.1)
		waited += 0.1
