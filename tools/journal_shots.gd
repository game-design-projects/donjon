## One real scene with the journal open, for visual inspection. Always uses nosave.
## godot --path . -s res://tools/journal_shots.gd -- nosave out=/tmp/donjon-journal
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const Investigation = preload("res://src/rules/investigation.gd")

func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "notips", "nojev"]))
	_run.call_deferred()

func _run() -> void:
	var out: String = Flags.value("out", "/tmp/donjon-journal")
	DirAccess.make_dir_recursive_absolute(out)
	var Session = load("res://src/menu/session.gd")
	Session.start_new()
	var game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(0.4).timeout
	if game._story.visible:
		game._story._dismiss()
	for id in ["mended_wick", "crew_ledger", "fold_diagram"]:
		Investigation.collect(game.flow.state, id)
	Investigation.note(game.flow.state, "crew_ledger", "Who wrote the repeated name?")
	Investigation.theory(game.flow.state, "The hall may have moved between entries.", ["crew_ledger", "fold_diagram"])
	game._journal.open(game.flow.state)
	await process_frame
	RenderingServer.force_draw()
	var path := out.path_join("journal.png")
	root.get_texture().get_image().save_png(path)
	print("journal_shots: %s" % path)
	quit()
