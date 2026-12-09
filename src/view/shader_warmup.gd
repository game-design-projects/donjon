## Compiles the picture's shaders before the first floor needs them. A shader is compiled the first time something wearing it is
## drawn, and each of the seven takes 150-280 ms to compile on an M4 Pro (4.7 s all together in a browser): drawn for the first
## time on the first step of the first floor, that is a freeze of about a second. Here each is drawn once in a small viewport of its
## own, one a frame, while the menu, the opening film or a story picture is on the screen. What is drawn is what the floor uses:
## the same meshes and materials, built by the same code (`DungeonMesh`, `WallArt`, `Figure`), so nothing is compiled twice.
## `begin` is safe to call again and again: it runs once per session, and never without a window.
extends RefCounted

const DungeonMesh = preload("res://src/view/dungeon_mesh.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Figure = preload("res://src/view/figure.gd")
const Materials = preload("res://src/view/materials.gd")
const Sprites = preload("res://src/view/sprites.gd")
const WallArt = preload("res://src/view/wall_art.gd")

const SIZE := Vector2i(96, 64)
const FIGURE := "slime" # any drawn species: its atlas is loaded with it, which the first monster in sight would otherwise do

static var _started := false
static var finished := false


## Start it, if it has not started: the set is drawn a step at a time over the next frames.
static func begin(tree: SceneTree) -> void:
	if _started or DisplayServer.get_name() == "headless":
		return
	_started = true
	_run(tree)


static func _run(tree: SceneTree) -> void:
	var t0 := Time.get_ticks_usec()
	var view := SubViewport.new()
	view.name = "ShaderWarmup"
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X # as the game's picture, which is where these shaders will be drawn
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child.call_deferred(view)
	await tree.process_frame
	await tree.process_frame
	var camera := Camera3D.new()
	camera.position = Vector3(4.0, 0.85, 4.2)
	camera.fov = 68.0
	view.add_child(camera)
	camera.make_current()
	var floor_map := _room()
	var accent := Color(1.0, 0.6, 0.2)
	var steps := {
		"walls and floor": func() -> Node3D:
			var m := MeshInstance3D.new()
			m.mesh = DungeonMesh.build(floor_map, Materials.wire(0, Color.WHITE, accent), Materials.wire(1, Color.WHITE, accent))
			return m,
		"stairs and marks": func() -> Node3D:
			var m := MeshInstance3D.new()
			m.mesh = DungeonMesh.stairwell(accent)
			m.material_override = Materials.prop()
			m.position = DungeonMesh.center(Vector2i(2, 2)) + Vector3(0, 0, -1.2)
			return m,
		"drawings and flame": func() -> Node3D: return WallArt.sample(Vector2i(2, 1), accent, 0),
		"drawn flame": func() -> Node3D: return WallArt.sample(Vector2i(2, 1), accent, 1),
		"a figure": func() -> Node3D:
			var n: Node3D = Figure.make(FIGURE, Color.WHITE) if Sprites.has(FIGURE) else Node3D.new()
			n.position = DungeonMesh.center(Vector2i(2, 2)) + Vector3(0, 0, -1.5)
			return n,
	}
	for what in steps:
		var step_t0 := Time.get_ticks_usec()
		var node: Node3D = steps[what].call()
		view.add_child(node)
		await tree.process_frame
		await tree.process_frame
		print_verbose("shader warm-up: %s, %d ms" % [what, (Time.get_ticks_usec() - step_t0) / 1000])
		node.queue_free()
	view.queue_free()
	finished = true
	print("shader warm-up: %d shaders drawn once, %d ms" % [steps.size(), (Time.get_ticks_usec() - t0) / 1000])


## A 5x5 plot with a 3x3 room in it: walls on every side of the camera.
static func _room() -> Object:
	var f := FloorMap.new()
	f.size = 5
	for y in 5:
		var row := []
		for x in 5:
			row.append(1 if x in [1, 2, 3] and y in [1, 2, 3] else 0)
		f.grid.append(row)
	f.stairs = Vector2i(2, 2)
	return f
