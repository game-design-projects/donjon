## Deterministic real-render captures and lifecycle checks. Always uses in-memory saves.
## godot --path . -s res://tools/reveal_shots.gd -- nosave nosound out=/tmp/reveal
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const Flow = preload("res://src/game/flow.gd")
const Rng = preload("res://src/utils/rng.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const Vision = preload("res://src/rules/vision.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const FloorGen = preload("res://src/rules/floor_gen.gd")
const Floors = preload("res://src/rules/floors.gd")
const Stage = preload("res://src/view/stage.gd")
const PostFx = preload("res://src/view/postfx.gd")
var _out: String
var _view: SubViewport
var _fx
var _failed := false

func _initialize() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound", "seed=7"] + Array(OS.get_cmdline_user_args())))
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", label])
	_failed = _failed or not ok

func _run() -> void:
	_out = Flags.value("out", "/tmp/dungeon-reveal")
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(912, 432)
	_view = SubViewport.new()
	_view.size = Vector2i(608, 288)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	var picture := TextureRect.new()
	picture.texture = _view.get_texture()
	root.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx = PostFx.new()
	_fx.attach(picture)
	var flow = Flow.new(Rng.new(7), LocalMind.new())
	await flow.new_run()
	var s = flow.state
	if Flags.on("fold-only"):
		await _fold_shots(s)
		quit(1 if _failed else 0)
		return
	for mode in ["step", "turn"]:
		var best := {}
		var most := 0
		for y in s.floor_map.size:
			for x in s.floor_map.size:
				var c := Vector2i(x, y)
				if not s.floor_map.is_open(c):
					continue
				for facing in 4:
					var dest: Vector2i = c + FloorMap.DIRS[facing] if mode == "step" else c
					if not s.floor_map.is_open(dest):
						continue
					var heading: int = facing if mode == "step" else (facing + 1) % 4
					var before := Vision.sight(s.floor_map, c, facing) + Vision.ahead(s.floor_map, c, facing)
					var fresh := Vision.sight(s.floor_map, dest, heading).filter(func(v): return not before.has(v))
					if fresh.size() > most:
						most = fresh.size()
						best = {"cell": c, "facing": facing, "dest": dest, "heading": heading}
		_check(most > 0, mode + " has newly visible cells")
		s.cell = best.cell
		s.facing = best.facing
		s.seen = {}
		s.look()
		s.reveal_fresh = false # this fixture starts from an already presented part of the floor
		print("reveal_shots: %s %s heading %d -> %s heading %d" % [mode, best.cell, best.facing, best.dest, best.heading])
		var stage := Stage.new()
		_view.add_child(stage)
		stage.update(s, 9.0, 0.0)
		var mesh = stage._dungeon.mesh
		var old_seen: Dictionary = s.seen.duplicate()
		s.cell = best.dest
		s.turn(best.heading - s.facing)
		stage.update(s, 10.0, 0.0)
		var fresh: Array = s.seen.keys().filter(func(c): return not old_seen.has(c))
		_check(not fresh.is_empty(), mode + " schedules reveal")
		var distances: Dictionary = stage._reveal_distances(s.floor_map, s.cell)
		var ordered := true
		for a in fresh:
			for b in fresh:
				if distances.has(a) and distances.has(b) and int(distances[a]) < int(distances[b]):
					var ta: float = stage._reveal_image.get_pixel(a.x, a.y).r
					var tb: float = stage._reveal_image.get_pixel(b.x, b.y).r
					if ta >= 0.0 and tb >= 0.0:
						ordered = ordered and ta <= tb
		_check(ordered, "walkable route orders the visible cells")
		for c in old_seen:
			_check(stage._reveal_image.get_pixel(c.x, c.y).r < 0.0, "a step leaves explored cells settled, even in sight %s" % c)
		for c in fresh:
			var stamp: float = stage._reveal_image.get_pixel(c.x, c.y).r
			_check(stamp >= 10.0 or stage._reveal_pending.has(c), "new cell %s is active or pending" % c)
		var scheduled := stage._reveal_image.duplicate()
		for ms in [0, 100, 200, 350, 500, 700, 1000]:
			stage.update(s, 10.0 + ms / 1000.0, 0.016)
			await process_frame
			RenderingServer.force_draw()
			await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_png("%s/%s_%03dms.png" % [_out, mode, ms])
		_check(stage._dungeon.mesh == mesh, "animation retains merged mesh")
		s.turn(1)
		stage.update(s, 11.0, 0.016)
		s.turn(-1)
		stage.update(s, 12.0, 0.016)
		for c in fresh:
			if not stage._reveal_pending.has(c):
				_check(stage._reveal_image.get_pixel(c.x, c.y).r == scheduled.get_pixel(c.x, c.y).r, "presented cells do not restart %s" % c)
		stage.free()
		stage = Stage.new()
		_view.add_child(stage)
		stage.update(s, 13.0, 0.0)
		_check(stage._reveal_image.get_pixel(fresh[0].x, fresh[0].y).r < 0.0, "loaded exploration starts settled")
		stage.free()
		# Feature-disabled materials retain the classic shader path.
		s.views.erase("dungeon-reveal")
		stage = Stage.new()
		_view.add_child(stage)
		stage.update(s, 14.0, 0.0)
		_check(not stage._wall_mat.get_shader_parameter("reveal_enabled"), "feature off disables shader")
		s.turn(2)
		stage.update(s, 15.0, 0.0)
		for c in s.seen:
			_check(stage._reveal_image.get_pixel(c.x, c.y).r < 0.0, "disabled exploration stays settled %s" % c)
		s.views["dungeon-reveal"] = true
		stage.update(s, 15.01, 0.0)
		_check(stage._reveal_image.get_pixel(s.cell.x, s.cell.y).r < 0.0, "enabling does not replay explored cells")
		stage.free()
	_fx.detach()
	print("reveal_shots: " + _out)
	quit(1 if _failed else 0)

func _fold_shots(s) -> void:
	var plan := Floors.plan(2)
	plan.biome = Floors.biome(91, 2)
	plan.boss_at_exit = true
	plan.secrets = Floors.secrets(plan.biome)
	plan.lore = true
	var floor_map = FloorGen.generate(Rng.new(Floors.floor_seed(91, 2)), plan)
	_check(not floor_map.seam.is_empty(), "seed 91 B2 has a fold to photograph")
	if floor_map.seam.is_empty():
		return
	s.depth = 2
	s.floor_map = floor_map
	var wall: Vector2i = floor_map.seam.cell
	for side in 4:
		if floor_map.is_open(wall - FloorMap.DIRS[side]):
			s.cell = wall - FloorMap.DIRS[side]
			s.facing = side
			break
	s.seen = {}
	s.look()
	s.reveal_fresh = false
	var stage := Stage.new()
	_view.add_child(stage)
	stage.update(s, 9.0, 0.0)
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/fold_closed.png" % _out)
	floor_map.break_wall(wall)
	s.look()
	stage.update(s, 10.0, 0.016)
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/fold_opening.png" % _out)
	stage.update(s, 10.7, 0.016)
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/fold_open.png" % _out)
	s.views.erase("dungeon-reveal")
	stage.update(s, 11.0, 0.016)
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("%s/fold_reveal_off.png" % _out)
	_check(not stage._wall_mat.get_shader_parameter("reveal_enabled"), "fold remains rendered with progressive reveal disabled")
	stage.free()
	_fx.detach()
	print("reveal_shots: fold frames in " + _out)
