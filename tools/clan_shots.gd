## Pictures of the clans' askers, to look at: one standing on a floor, what it asks, a line typed to it, a request paid, the
## teleporter offered at the stairs, the teleport as it happens, the clan's hall with its own either side and its lord at the
## end, and the lord saying its piece. It needs a real window:
##   godot --path . -s res://tools/clan_shots.gd -- out=/some/dir [nofocus]
## Nothing reaches the player's saves (`nosave` is always on).
extends SceneTree

const Ally = preload("res://src/game/ally.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")

var _out := ""
var _game


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "seed=7"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://clan_shots"))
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
	await _game._begin()
	if OS.has_feature("movie"): # a film of the run goes without the party's tab in the corner; the pictures keep it
		_game._tips.modulate.a = 0.0
	await _wait(0.4)
	await _past_story()
	var flow = _game.flow
	var s = flow.state
	var f = s.floor_map
	await _pad_transition_shots(flow, s, f)
	if Flags.on("pad-only"):
		print("clan_shots: pad frames written to %s" % _out)
		quit()
		return
	# an asker on the floor, from two cells off, and what it asks
	var asker: Dictionary = f.envoys[0]
	s.banner = null
	_look_at(s, f, asker.cell)
	await _wait(0.6)
	await _shot("1_asker_ahead")
	var asp := Envoys.asker("coil_hiss", asker.cell)
	await flow.go("envoy", {"who": asp})
	await _wait(0.4)
	await _shot("2_what_it_asks")
	# something typed to it: too short, then long enough
	await flow.press("1")
	await _wait(0.4)
	await _shot("3_typing_to_it")
	await flow.submit_text("hiss")
	await _wait(0.4)
	await _shot("4_too_short")
	await flow.go("envoy", {"who": asp})
	await flow.press("1")
	await flow.submit_text("hissssssssssss")
	await _wait(0.5)
	await _shot("5_request_done")
	# requests taken from three clans, one of them counted: the quest bar on the walk
	s.banner = null
	for id in ["coil_bring", "coil_nice", "crew_sport", "burrow_escort", "old_stone_fall"]:
		Envoys.take(s, id)
	s.errands.crew_sport.n = 2
	await flow.go("explore", {"lines": []})
	await _wait(0.5)
	await _shot("6_the_quest_bar")
	# a friend handed over: the last request done for the Coil opens its teleporter
	for id in ["coil_nice", "coil_company", "coil_lie"]:
		Envoys.finish(s, id)
	var sissel := Envoys.asker("coil_bring", asker.cell)
	s.allies = [Ally.make("bandit", "JINKS", 60.0)]
	await flow.go("envoy", {"who": sissel})
	await _wait(0.4)
	await _shot("6b_a_friend_to_hand_over")
	await flow.press("1")
	await _wait(0.5)
	await _shot("7_teleporter_open")
	# the stairs offer it; through it, the picture tears; then the hall and its lord (`hall=<clan>` after the `--` visits another clan's)
	s.banner = null
	var visit := "coil"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hall=") and Envoys.is_clan(arg.trim_prefix("hall=")):
			visit = arg.trim_prefix("hall=")
	if not s.gates.has(visit):
		s.gates.append(visit)
	await flow.go("end")
	await _wait(0.6)
	await _shot("8_stairs_offer_it")
	var wanted := str(Envoys.way(visit).label)
	var row: int = s.menu.find_custom(func(r): return str(r.label) == wanted)
	await flow.press(str(row + 1))
	await _wait(0.12)
	await _shot("9_teleporting")
	await _wait(1.2)
	s.banner = null
	await _wait(0.3)
	await _shot("10_the_hall")
	var hall = s.floor_map
	var lord: Dictionary = hall.envoys[0]
	s.cell = lord.cell + Vector2i(0, 2)
	s.facing = FloorMap.DIRS.find(Vector2i(0, -1))
	s.visited[s.cell] = true
	s.look()
	await _wait(0.6)
	await _shot("11_the_lord_ahead")
	await flow.go("envoy", {"who": lord})
	await _wait(0.4)
	await _shot("12_the_lord_speaks")
	for i in Envoys.entry(str(lord.clan)).lord_says.size() - 1:
		await flow.press("1")
		await _wait(0.3)
	await flow.press("1") # its piece is said: its test (Envoys.lord_test), a wrong answer and then the right ones
	await _wait(0.4)
	await _shot("13_first_question")
	await flow.press("1")
	await _wait(0.3)
	await flow.submit_text("ugly. yes. hello")
	await _wait(0.4)
	await _shot("14_wrong_answer")
	var right := {"is_dragon": "dragons", "lullaby": "hush little slime, la la la", "boring": "watching paint dry", "falls": "i fall on him", "gold_or_money": "gold", "excuse": "sorry, a dragon ate my purse", "looks_good": "you look beautiful", "says_no": "no, never"}
	var quiz: Array = Envoys.lord_test(str(lord.clan))
	for i in quiz.size():
		await flow.press("1")
		await _wait(0.3)
		await flow.submit_text(str(right[str(quiz[i].sounds)]))
		await _wait(0.4)
		await _shot("15_second_question" if i == 0 else "16_passed")
	print("clan_shots: written to %s" % _out)
	quit()


## Captures the player's pad transition in three real frames: before leaving, while the accent veil covers the changed cell, and once
## the far end is visible. The tool uses the same `nosave` window as the other clan shots.
func _pad_transition_shots(flow, s, f) -> void:
	flow._keys_back_at = -1.0
	s.banner = null
	var near: Vector2i = s.cell
	for dir in f.DIRS:
		var candidate: Vector2i = s.cell + dir
		if f.is_open(candidate) and not f.in_the_way(candidate) and f.monster_at(candidate) == null:
			near = candidate
			break
	if near == s.cell:
		push_error("clan_shots: no open cell beside the party for a pad")
		return
	var far := Vector2i.ZERO
	for y in f.size:
		for x in f.size:
			var candidate := Vector2i(x, y)
			if candidate != near and candidate != s.cell and candidate != f.stairs and f.is_open(candidate) and not f.in_the_way(candidate) and f.monster_at(candidate) == null:
				far = candidate
	if far == Vector2i.ZERO:
		push_error("clan_shots: no clear cell for a pad's far end")
		return
	f.teleports = [{"a": near, "b": far}]
	for _turn in 3:
		if s.cell + FloorMap.DIRS[s.facing] == near:
			break
		await flow.press("right")
	if s.cell + FloorMap.DIRS[s.facing] != near:
		push_error("clan_shots: could not face the pad from the starting cell")
		quit(1)
		return
	await _wait(0.4)
	s.banner = null
	await _shot("0_pad_start")
	if not await _wait_for_flow(flow):
		push_error("clan_shots: gameplay stayed busy before the pad step")
		quit(1)
		return
	flow.press("up")
	if not flow.busy:
		push_error("clan_shots: could not start the pad step")
		quit(1)
		return
	var veiled_landing := false
	for _frame in 100:
		await process_frame
		if _game._teleport_veil.visible and _game._teleport_veil.color.a > 0.5 and s.cell == far:
			veiled_landing = true
			break
	if not veiled_landing:
		push_error("clan_shots: pad did not reach its veiled landing")
		quit(1)
		return
	await _shot("0_pad_mid")
	if not await _wait_for_flow(flow):
		push_error("clan_shots: gameplay stayed busy after the veiled landing")
		quit(1)
		return
	await _wait(0.8) # let the existing landing bloom settle so the final frame shows the destination clearly
	# This seeded run also schedules Wick's first-arrival animation on the first step; it is unrelated to the pad and would cover
	# the landing shot, so let that separate moment finish before preserving the final frame.
	if _game._stage._opening != null:
		_game._stage._opening.queue_free()
		_game._stage._opening = null
	_game._stage._opening_at = -1.0
	s.banner = null
	await _shot("0_pad_end")
	f.teleports = []


func _wait_for_flow(flow, max_frames := 300) -> bool:
	var frames := 0
	while flow.busy and frames < max_frames:
		await process_frame
		frames += 1
	return not flow.busy


## Stands the party two cells from `cell` (or one), facing it.
func _look_at(s, f, cell: Vector2i) -> void:
	for steps in [2, 1]:
		for i in 4:
			var ok := true
			for n in range(1, steps + 1):
				ok = ok and f.is_open(cell - FloorMap.DIRS[i] * n)
			if ok:
				s.cell = cell - FloorMap.DIRS[i] * steps
				s.facing = i
				s.visited[s.cell] = true
				s.look()
				return


## A moment of the story is a drawing over everything, and the game holds still under it (view/story_cg.gd): send it away, as a
## key would, so the walk goes on and the picture taken is of the asker, the hall or its lord.
func _past_story() -> void:
	var story = _game._story
	var tries := 0
	while story.visible and tries < 8:
		story._age = 99.0 # past the guard that keeps the key that brought it on from sending it away
		story._dismiss()
		await _wait(0.45)
		tries += 1


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(name: String) -> void:
	await _past_story()
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("clan_shots: %s" % name)
	await _linger(name)


## For a film of the tool's run (godot's `--write-movie`): it prints the frame each moment began on, so the film can be cut
## by moment, and `linger=S` stays S seconds on each one.
func _linger(name: String) -> void:
	if OS.has_feature("movie"):
		print("mark %s %d" % [name, Engine.get_process_frames()])
	var seconds := float(str(Flags.value("linger", "0")))
	if seconds > 0.0:
		await create_timer(seconds).timeout
