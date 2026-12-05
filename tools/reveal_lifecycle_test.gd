## Deterministic reveal state checks without captures. Run with nosave and nosound.
extends SceneTree

const Flags = preload("res://src/utils/flags.gd")
const Flow = preload("res://src/game/flow.gd")
const Rng = preload("res://src/utils/rng.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Stage = preload("res://src/view/stage.gd")

var failed := false

func _initialize() -> void:
	Flags.set_args(PackedStringArray(["nosave", "nosound"] + Array(OS.get_cmdline_user_args())))
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if ok else "FAIL", label])
	failed = failed or not ok

func stamp(stage, c: Vector2i) -> float:
	return stage._reveal_image.get_pixel(c.x, c.y).r

func _run() -> void:
	var flow = Flow.new(Rng.new(7), LocalMind.new())
	await flow.new_run()
	var s = flow.state
	var f := FloorMap.new()
	f.size = 9
	for y in f.size:
		var row := []
		row.resize(f.size)
		row.fill(0)
		for x in range(3, 6):
			if y >= 2 and y <= 7:
				row[x] = 1
		if y >= 2 and y <= 4:
			for x in range(6, 8):
				row[x] = 1
		f.grid.append(row)
	f.grid[3][6] = FloorMap.CRACKED
	f.grid[8][4] = 1
	f.start = Vector2i(4, 7)
	f.stairs = Vector2i(7, 3)
	s.floor_map = f
	s.cell = f.start
	s.facing = 0
	s.seen = {}
	s.visited = {s.cell: true}
	s.reveal_fresh = true
	s.look()
	var stage := Stage.new()
	root.add_child(stage)
	stage.update(s, 1.0, 0.0)
	check(stamp(stage, f.start) >= 1.0, "new floor starts in the visible starting cell")
	stage.update(s, 1.3, 0.0)
	check(stage._reveal_seen.has(f.start), "presented starting cell settles")
	var behind := Vector2i(4, 8)
	s.seen[behind] = true
	stage.update(s, 1.4, 0.0)
	check(stage._reveal_pending.has(behind) and stamp(stage, behind) < 0.0, "discovered cell outside camera stays pending")
	stage.visible = false
	s.seen[Vector2i(7, 3)] = true
	stage.update(s, 1.5, 0.0)
	check(stage._reveal_pending.has(Vector2i(7, 3)), "combat-hidden discovery stays pending")
	stage.visible = true
	s.turn(2)
	stage.update(s, 2.0, 0.0)
	check(stamp(stage, behind) >= 2.0, "camera rotation starts deferred cell")
	stage.visible = false
	stage.update(s, 2.05, 0.0)
	check(stage._reveal_pending.has(behind) and stamp(stage, behind) < 0.0, "combat interrupts unpresented animation")
	stage.visible = true
	stage.update(s, 2.1, 0.0)
	check(stamp(stage, behind) > 2.09, "return from combat restarts pending animation")
	stage.update(s, 2.3, 0.0)
	check(stage._reveal_seen.has(behind), "returned view settles after exposure")
	s.cell = Vector2i(5, 3)
	s.facing = 1
	s.visited[s.cell] = true
	s.look()
	stage.update(s, 3.0, 0.0)
	stage.update(s, 3.7, 0.0)
	check(stage._reveal_pending.has(f.stairs) and stamp(stage, f.stairs) < 0.0, "room behind the closed corner stays pending")
	var old := stamp(stage, s.cell)
	f.break_wall(Vector2i(6, 3))
	s.look()
	stage.update(s, 4.0, 0.0)
	check(stage._dungeon.mesh != null and f.changes == 1, "opened passage rebuilds the dungeon")
	check(stamp(stage, s.cell) > old and stage._reveal_pending.has(s.cell), "newly exposed face reenters reveal once")
	check(stage._reveal_pending.has(Vector2i(6, 3)), "opened passage cell enters reveal")
	check(stage._reveal_distances(f, s.cell)[Vector2i(7, 3)] == 2, "graph wave follows the opened passage")
	check(stage._stairs.material_override.get_shader_parameter("reveal_stair"), "stairwell has reveal material")
	check(stamp(stage, f.stairs) > 4.0, "room and stairwell beyond the door join the wave")
	stage.update(s, 4.8, 0.0)
	var settled := stamp(stage, s.cell)
	s.views.erase("dungeon-reveal")
	stage.update(s, 5.0, 0.0)
	check(not stage._wall_mat.get_shader_parameter("reveal_enabled"), "disabled setting bypasses effect")
	s.views["dungeon-reveal"] = true
	stage.update(s, 5.1, 0.0)
	check(stamp(stage, s.cell) == settled, "enabling effect does not replay settled architecture")
	stage.free()
	for seed in [7, 101, 7042]:
		var run = Flow.new(Rng.new(seed), LocalMind.new())
		await run.new_run()
		var sample := Stage.new()
		root.add_child(sample)
		sample.update(run.state, 6.0, 0.0)
		check(sample._reveal_distances(run.state.floor_map, run.state.cell).has(run.state.cell), "seed %d has a reveal route" % seed)
		if seed == 7:
			var start_cell: Vector2i = run.state.cell
			sample.update(run.state, 7.0, 0.0) # no frame was rendered at the scheduled time
			check(sample._reveal_pending.has(start_cell) and stamp(sample, start_cell) < 0.0, "skipped animation stays pending")
			sample.update(run.state, 7.016, 0.0)
			check(stamp(sample, start_cell) > 7.0, "next visible frame reschedules skipped animation")
		sample.free()
	if not failed:
		print("reveal_lifecycle_test: all checks passed")
	quit(1 if failed else 0)
