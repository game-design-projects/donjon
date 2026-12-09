## Fixed-clock, real Stage + bloom/CRT corridor capture. No player saves.
## godot --path . -s res://tools/panel_reveal_demo.gd -- nosave nosound out=/tmp/panel-reveal
extends SceneTree
const Flags = preload("res://src/utils/flags.gd")
const Flow = preload("res://src/game/flow.gd")
const Rng = preload("res://src/utils/rng.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Stage = preload("res://src/view/stage.gd")
const PostFx = preload("res://src/view/postfx.gd")
var view: SubViewport
var stage
var state
var out: String
var failed := false

func _initialize() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound"] + Array(OS.get_cmdline_user_args())))
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", label])
	failed = failed or not ok

func capture(time: float) -> Image:
	stage.update(state, time, 0.0)
	for i in 3:
		await process_frame
		RenderingServer.force_draw()
	return root.get_texture().get_image()

func _run() -> void:
	out = Flags.value("out", "/tmp/panel-reveal")
	DirAccess.make_dir_recursive_absolute(out + "/frames")
	root.size = Vector2i(1216, 576)
	view = SubViewport.new()
	view.size = Vector2i(608, 288)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var picture := TextureRect.new()
	picture.texture = view.get_texture()
	root.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fx := PostFx.new()
	fx.attach(picture)
	var flow = Flow.new(Rng.new(7), LocalMind.new())
	await flow.new_run()
	state = flow.state
	var f := FloorMap.new()
	f.size = 15
	for y in f.size:
		var row := []
		row.resize(f.size)
		row.fill(0)
		if y >= 1 and y <= 13:
			row[7] = 1
		f.grid.append(row)
	f.start = Vector2i(7, 13)
	f.stairs = Vector2i(7, 1)
	state.floor_map = f
	state.cell = f.start
	state.facing = 0
	state.palette_id = 0
	state.seen = {f.start: true}
	state.reveal_fresh = false # the corridor behind the fixture is already presented
	stage = Stage.new()
	view.add_child(stage)
	stage.update(state, 9.0, 0.0)
	# The fixture submits one visibility batch; production uses state.look().
	for y in range(1, 13):
		state.seen[Vector2i(7, y)] = true
	stage.update(state, 10.0, 0.0)
	var mesh = stage._dungeon.mesh
	for i in 12:
		var stamp: float = stage._reveal_image.get_pixel(7, 12 - i).r
		check(stamp >= 10.0 and stamp <= 10.61, "visible corridor cell %d receives a bounded start" % (i + 1))
	check(stage._stairs.material_override.get_shader_parameter("reveal_start") > 0.0, "stairwell shares its cell timestamp")
	var shots := {}
	for entry in [[-100, "before"], [35, "floor"], [115, "walls"], [205, "ceiling"], [320, "cell2"], [520, "cell3"], [700, "stairs"], [1700, "settled"]]:
		var img := await capture(10.0 + entry[0] / 1000.0)
		img.save_png(out + "/" + entry[1] + ".png")
		shots[entry[1]] = img
	# Sample panel interiors, not edges: a line-only implementation fails these.
	for sample in [["floor", Vector2i(608, 490), 0.3], ["walls", Vector2i(410, 288), 0.6], ["ceiling", Vector2i(608, 120), 0.5]]:
		var p: Vector2i = sample[1]
		check(shots[sample[0]].get_pixelv(p).r > sample[2], sample[0] + " has a bright filled interior")
		check(shots.before.get_pixelv(p).r < 0.1, sample[0] + " is dark before activation")
	check(shots.floor.get_pixel(410, 288).r < 0.2, "walls wait for the floor ignition")
	check(shots.floor.get_pixel(608, 120).r < 0.1, "ceiling waits for the floor ignition")
	state.views.erase("dungeon-reveal")
	var classic := await capture(11.7)
	check(classic.get_data() == shots.settled.get_data(), "settled picture exactly matches disabled effect")
	state.views["dungeon-reveal"] = true
	# 60 fps, with half-second lead-in and a settled tail.
	for frame in (150 if Flags.value("frames", "on") != "off" else 0):
		var img := await capture(9.5 + frame / 60.0)
		img.save_png(out + "/frames/%04d.png" % frame)
	check(stage._dungeon.mesh == mesh, "animation never rebuilds mesh")
	# Capture an actual monster and a floor hazard against the lit panels.
	var old_flow = Flow.new(Rng.new(7), LocalMind.new())
	await old_flow.new_run()
	var monster = old_flow.state.floor_map.monsters[0]
	monster.cell = Vector2i(7, 11)
	monster.lurking = false
	f.monsters = [monster]
	f.teleports = [{"a": Vector2i(7, 12), "b": Vector2i(7, 4)}]
	f.changes += 1
	var readable := await capture(10.17)
	readable.save_png(out + "/monster-hazard.png")
	# Walking through already presented cells does not replay them.
	for i in 3:
		state.cell = Vector2i(7, 12 - i)
		state.look()
		var start := 20.0 + i * 0.25
		stage.update(state, start, 0.0)
		check(stage._reveal_image.get_pixel(7, 12 - i).r < start - 1.0, "explored step %d keeps settled panels" % (i + 1))
		var step_image := await capture(start + 0.17)
		step_image.save_png(out + "/walk-%d.png" % (i + 1))
		check(stage._reveal_image.get_pixel(7, 12 - i).r < start - 1.0, "stationary frame does not restart panels")
	state.cell = Vector2i(7, 11)
	state.look()
	stage.update(state, 21.0, 0.0)
	check(stage._reveal_image.get_pixel(7, 11).r < 20.0, "backtracking keeps panels settled")
	stage.bump(21.1)
	stage.update(state, 21.1, 0.0)
	check(stage._reveal_image.get_pixel(7, 11).r < 20.0, "wall bump does not restart panels")
	state.views.erase("dungeon-reveal")
	state.cell = Vector2i(7, 10)
	state.look()
	stage.update(state, 22.0, 0.0)
	check(stage._reveal_image.get_pixel(7, 10).r < 20.0, "disabled walking stays settled")
	# A close view of the separate stair mesh, with the opening still cut out of the floor.
	stage.free()
	state.views["dungeon-reveal"] = true
	state.cell = Vector2i(7, 3)
	state.facing = 0
	state.seen = {state.cell: true}
	stage = Stage.new()
	view.add_child(stage)
	stage.update(state, 30.0, 0.0)
	state.seen[f.stairs] = true
	var stair_image := await capture(31.08)
	stair_image.save_png(out + "/stairs-near.png")
	check(stage._stairs.material_override.get_shader_parameter("reveal_start") > 30.0, "near stairwell enters reveal")
	var stair_deep := await capture(31.22)
	stair_deep.save_png(out + "/stairs-deep.png")
	var stair_settled := await capture(32.0)
	state.views.erase("dungeon-reveal")
	var stair_classic := await capture(32.0)
	check(stair_settled.get_data() == stair_classic.get_data(), "settled stairwell matches disabled effect")
	fx.detach()
	print("panel_reveal_demo: " + out)
	quit(1 if failed else 0)
