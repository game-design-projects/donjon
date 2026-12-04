## Pictures of the story CGs as the game shows them (view/story_cg.gd): a new run comes up with its premise, a key sends it away
## and the run goes on, then every other moment the game tells is put up over the running game in turn, with `only=` naming some.
## It needs a real window (software rendering is fine), so it goes to n8 or server:
##   godot --path . -s res://tools/story_shots.gd -- out=/some/dir [only=gate,end_quiet] [large] [nofocus]
## Nothing reaches the player's saves (the `nosave` flag is always on).
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")

var _out := ""


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "notips"]))
	_out = Flags.value("out", ProjectSettings.globalize_path("user://shots"))
	DirAccess.make_dir_recursive_absolute(_out)
	root.get_node("Store")._persist = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	_run()


func _run() -> void:
	await create_timer(0.3).timeout
	load("res://src/menu/settings.gd").set_value("text_size", "large" if "large" in OS.get_cmdline_user_args() else "normal")
	var Session = load("res://src/menu/session.gd")
	Session.start_new()
	var game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var story = game._story
	var waited := 0.0
	while not story.visible and waited < 10.0:
		await create_timer(0.1).timeout
		waited += 0.1
	await create_timer(1.6).timeout
	await _shot("premise")
	var held: float = game._clock_ms
	await create_timer(0.5).timeout
	print("story_shots: the clock held still under the picture: %s (%.0f -> %.0f)" % [is_equal_approx(held, game._clock_ms), held, game._clock_ms])
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ENTER
	Input.parse_input_event(key)
	await create_timer(1.2).timeout
	print("story_shots: after a key the picture is %s and the clock runs: %s" % ["up" if story.visible else "gone", game._clock_ms > held])
	await _shot("after_premise")
	var only := Flags.value("only")
	var ids: Array = load("res://src/view/story_cg.gd").table().pictures.keys()
	if only != "":
		ids = Array(only.split(","))
	for id in ids:
		if id == "premise":
			continue
		var said := _words(str(id))
		story.show_story(str(id), str(said[0]), str(said[1]))
		await create_timer(1.4).timeout
		await _shot(str(id))
		story._age = 99.0
		story._dismiss()
		await create_timer(0.5).timeout
	quit()


## The title and the words the game puts under the picture `id`: the ones flow.story is sent with (stages/end.gd, intro.gd,
## explore.gd, flow.gd), so a shot reads as the moment does in a run. An id nothing sends gets its name and a stand-in line.
func _words(id: String) -> Array:
	var Floors = load("res://src/rules/floors.gd")
	var Texts = load("res://src/game/texts.gd")
	var Envoys = load("res://src/rules/envoys.gd")
	var Lore = load("res://src/rules/lore.gd")
	var tallies := {
		"end_ghost": {"spared": 0, "slain": 0, "fled": 0, "recruited": 0, "left": 0},
		"end_quiet": {"spared": 6, "slain": 0, "fled": 0, "recruited": 2, "left": 0},
		"end_blood": {"spared": 0, "slain": 6, "fled": 0, "recruited": 0, "left": 0},
		"end_tangled": {"spared": 3, "slain": 3, "fled": 0, "recruited": 1, "left": 0},
	}
	if tallies.has(id):
		var ending: Dictionary = Texts.ending(tallies[id], [])
		return [ending.route, ending.text]
	if id.begins_with("end_") and load("res://src/rules/trinkets.gd").known(id.trim_prefix("end_")):
		var clan_end: Dictionary = load("res://src/rules/trinkets.gd").ending(id.trim_prefix("end_"))
		return [clan_end.route, clan_end.text]
	if id == "end_lonely":
		var lonely: Dictionary = Texts.lonely_ending()
		return [lonely.route, lonely.text]
	if id == "gate":
		return [Floors.toll().title, Floors.toll().ask]
	if id == "door":
		return [Floors.premise().title, Texts.DOOR_SHUT]
	if id == "behind_door":
		return [Floors.premise().behind.title, Floors.premise().behind.text]
	if id == "vexalith":
		var last: Dictionary = load("res://src/rules/content.gd").table("floors").champions[-1]
		return [last.name, last.lore]
	if id in ["vexalith_cries", "vexalith_bones"]:
		var boss: Dictionary = load("res://src/rules/content.gd").table("floors").champions[-1]
		return [boss.name, boss.after[id.trim_prefix("vexalith_")]]
	var vex: Dictionary = load("res://src/rules/content.gd").table("floors").champions[-1]
	match id:
		"vexalith_revived":
			return [vex.name, vex.after.revived]
		"last_question":
			return [vex.name, vex.after.ask]
		"vexalith_hope":
			return [vex.name, vex.after.hope]
		"wick_gold":
			return [vex.after.wick_title, vex.after.wick]
		"end_true":
			return [vex.after["true"].route, vex.after["true"].text]
		"premise_melted":
			return [Floors.premise().title, Floors.premise().melted.line]
	if id.begins_with("lord_"):
		var clan: Dictionary = Envoys.table().clans.get(id.trim_prefix("lord_"), {})
		if clan.has("hall"):
			return [clan.hall.name, clan.hall.line]
	if id.begins_with("lore_"):
		var parts := id.split("_")
		if parts.size() == 3 and Lore.known("%s-%s" % [parts[1], parts[2]]):
			var piece: Dictionary = Lore.piece(int(parts[1]), parts[2])
			return [piece.title, piece.text]
	return [id.to_upper().replace("_", " "), "The words of this moment of the story go here, under the drawing, as the game would set them."]


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("story_shots: %s" % name)
