## Same fixed corridor, room, camera and clock for the original, integrated and directional reveals.
## godot --path . -s res://tools/reveal_variants.gd -- nosave nosound out=/tmp/reveal-variants
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const Flow = preload("res://src/game/flow.gd")
const Rng = preload("res://src/utils/rng.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Palette = preload("res://src/view/palette.gd")
const PostFx = preload("res://src/view/postfx.gd")
const Stage = preload("res://src/view/stage.gd")
const Warmth = preload("res://src/rules/warmth.gd")

var view: SubViewport
var fx
var state
var stage
var out: String
var failed := false

func _initialize() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound"] + Array(OS.get_cmdline_user_args())))
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", label])
	failed = failed or not ok

func capture(at: float) -> Image:
	stage.update(state, at, 0.0)
	for i in 2:
		await process_frame
		RenderingServer.force_draw()
	return root.get_texture().get_image()

func fixture() -> FloorMap:
	var f := FloorMap.new()
	f.size = 15
	for y in f.size:
		var row := []
		row.resize(f.size)
		row.fill(0)
		if y >= 1 and y <= 13:
			row[7] = 1
		if y >= 5 and y <= 8:
			for x in range(5, 10):
				row[x] = 1
		f.grid.append(row)
	f.start = Vector2i(7, 13)
	f.stairs = Vector2i(7, 1)
	return f

func _run() -> void:
	out = Flags.value("out", "/tmp/reveal-variants")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1216, 576)
	view = SubViewport.new()
	view.size = Vector2i(608, 288)
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var picture := TextureRect.new()
	picture.texture = view.get_texture()
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(picture)
	fx = PostFx.new()
	fx.attach(picture)
	var flow = Flow.new(Rng.new(7), LocalMind.new())
	await flow.new_run()
	state = flow.state
	var f := fixture()
	state.floor_map = f
	state.cell = f.start
	state.facing = 0
	state.reveal_fresh = false
	for setting in [
		{"name": "warm", "palette": 0, "spared": 12, "slain": 0, "calm": false},
		{"name": "cold", "palette": 7, "spared": 0, "slain": 100, "calm": false},
		{"name": "calm", "palette": 0, "spared": 12, "slain": 0, "calm": true},
	]:
		state.palette_id = setting.palette
		state.tally.spared = setting.spared
		state.tally.slain = setting.slain
		fx.set_accent(Palette.for_run(state.palette_id).accent)
		fx.set_warmth(Warmth.of(state))
		fx.calm = setting.calm
		for style in ([2] if setting.calm else [0, 1, 2]):
			state.seen = {f.start: true}
			stage = Stage.new()
			stage.reveal_style = style
			stage.calm = setting.calm
			view.add_child(stage)
			stage.update(state, 9.0, 0.0)
			for y in range(1, 13):
				state.seen[Vector2i(7, y)] = true
			for y in range(5, 9):
				for x in range(5, 10):
					state.seen[Vector2i(x, y)] = true
			stage.update(state, 10.0, 0.0)
			var prefix: String = "%s_%s" % [setting.name, ["A", "B", "C"][style]]
			for ms in [35, 115, 205, 320, 520]:
				var img := await capture(10.0 + ms / 1000.0)
				img.save_png("%s/%s_%03d.png" % [out, prefix, ms])
			# Fixed active frame, with shader compilation and viewport setup already out of the sample.
			stage.update(state, 10.205, 0.0)
			for i in 12:
				RenderingServer.force_draw()
			var t0 := Time.get_ticks_usec()
			for i in 60:
				RenderingServer.force_draw()
			print("variant %s: warmth %.2f, active draw %.2f ms/frame" % [prefix, Warmth.of(state), (Time.get_ticks_usec() - t0) / 60000.0])
			var settled := await capture(11.4)
			state.views.erase("dungeon-reveal")
			var classic := await capture(11.4)
			check(settled.get_data() == classic.get_data(), prefix + " settles exactly to normal rendering")
			state.views["dungeon-reveal"] = true
			stage.free()
	# Actual generated starting views across the game's floor layouts and palettes.
	for seed in [7, 101, 7042]:
		var run = Flow.new(Rng.new(seed), LocalMind.new())
		await run.new_run()
		state = run.state
		fx.calm = false
		fx.set_accent(Palette.for_run(state.palette_id).accent)
		fx.set_warmth(Warmth.of(state))
		stage = Stage.new()
		view.add_child(stage)
		stage.update(state, 20.0, 0.0)
		var img := await capture(20.18)
		img.save_png("%s/seed_%d.png" % [out, seed])
		check(stage._reveal_image.get_pixel(state.cell.x, state.cell.y).r >= 20.0, "seed %d enters the reveal" % seed)
		stage.free()
	fx.detach()
	print("reveal_variants: " + out)
	quit(1 if failed else 0)
