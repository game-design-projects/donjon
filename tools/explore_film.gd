## Walks a floor for a film of it (godot's `--write-movie`), for a trailer. It needs a real window:
##   godot --path . --write-movie /some/dir/walk.avi --fixed-fps 30 -s res://tools/explore_film.gd -- nosave floor=3 [only=crack] [seed=7] [nofocus]
## Without `only` it walks from where the floor starts towards the stairs, turns and all, so the floor is seen opening up
## ahead and on the map; `only=crack` walks into a cracked wall and through it. With FILM_COLD=6 in the environment the halls
## go cold at the walk's sixth step, the way a run of killing leaves them, and with FILM_HELLO=1 it only stands where the
## run opens, while Wick hops up to say hello. With FILM_HALL=coil (or burrow, crew, old_stone) it takes that clan's teleporter
## at the stairs and walks up its hall to its lord. With FILM_HUNT=pebble (a kind, data/kinds.json) and
## FILM_DEED=slain:pebble:GLOP (a deed, the kind it was done to, and to whom) three of that kind stand down a hall from you,
## their clan has heard of the deed, and you back away while they come after you; then you stop, and one catches you. Monsters
## other than the champion and the clans' askers are taken off the floor, so nothing stops the walk, and the party's tab and
## achievement pop-ups are left off the picture. It prints the frame the walk begins on (`mark walk <frame>`). Nothing reaches
## the player's saves.
extends SceneTree

const Clans = preload("res://src/rules/clans.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Kinds = preload("res://src/rules/kinds.gd")

const STEPS := 30

var _game
var _story_frames := 0
var _no_banners := false # in a hall, and while you are hunted: Wick's hello there would sit over the walk


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev"]))
	root.get_node("Store")._persist = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if Flags.on("nofocus"):
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	# a window with another one over it isn't drawn, and the film would hold its last picture: draw every frame anyway
	process_frame.connect(_each_frame)
	_game = load("res://src/gameplay/gameplay.tscn").instantiate()
	root.add_child(_game)
	await _wait(0.6)
	await _game._begin()
	var waited := 0.0
	while (_game.flow.state.stage != "explore" or _game._story.visible) and waited < 20.0:
		if _game._story.visible: # a story picture holds the game until a key
			_game._story._age = 99.0
			_game._story._dismiss()
		await _wait(0.2)
		waited += 0.2
	var s = _game.flow.state
	var f = s.floor_map
	var deed := OS.get_environment("FILM_DEED").split(":", false) # what the clans have heard of, done before the film: deed, kind, who
	var hunters: Array = []
	if OS.has_environment("FILM_HUNT"): # the ones that will come after you; nobody with the name of the one the deed was done to
		hunters = f.monsters.filter(func(m): return not m.boss and (deed.size() < 3 or str(m.name) != deed[2])).slice(0, 3)
	f.monsters = f.monsters.filter(func(m): return m.boss or hunters.has(m)) # nobody else to walk into
	f.envoys = []
	for e in _game._stage._envoys: # the set has already built them
		e.node.queue_free()
		e.tag.queue_free()
	_game._stage._envoys = []
	f.quester = {} # the stage hides the one who asks when the floor has none
	_game._toast.modulate.a = 0.0 # an achievement earned mid-film would sit over the picture
	_game._tips.modulate.a = 0.0 # nor the party's tab in the corner: a film shows the halls, not the screen's furniture
	if OS.has_environment("FILM_HELLO"): # only how a run opens: the Last Door's rule, then Wick hopping up to say hello
		print("mark hello %d" % Engine.get_process_frames())
		await _wait(7.0)
		quit()
		return
	await _wait(1.2)
	s.banner = null # Wick's hello, which every run opens on
	if not hunters.is_empty():
		await _hunt(s, hunters, OS.get_environment("FILM_HUNT"), deed)
	elif Flags.value("only") == "crack":
		await _crack(s)
	elif Envoys.is_clan(OS.get_environment("FILM_HALL")):
		await _hall(s, OS.get_environment("FILM_HALL"))
	else:
		await _walk(s, s.floor_map.stairs, STEPS, 3)
	await _wait(1.0)
	quit()


## A story picture (a clan's hall has one) holds the game until a key: it gets its moment, then goes.
func _each_frame() -> void:
	RenderingServer.force_draw(false)
	if _no_banners:
		_game.flow.state.banner = null
	var story = _game.get("_story") if _game != null else null
	if story == null or not story.visible:
		_story_frames = 0
		return
	_story_frames += 1
	if _story_frames > 50 and _story_frames % 12 == 0:
		story._age = 99.0 # past the guard that keeps the key that brought it on from sending it away
		story._dismiss()


## To a clan's hall by its teleporter, taken at the stairs, and up the hall to its lord.
func _hall(s, clan: String) -> void:
	var flow = _game.flow
	if not s.gates.has(clan):
		s.gates.append(clan)
	await flow.go("end")
	print("mark stairs %d" % Engine.get_process_frames())
	await _wait(1.0)
	var wanted := str(Envoys.way(clan).label)
	await flow.press(str(s.menu.find_custom(func(r): return str(r.label) == wanted) + 1))
	print("mark teleport %d" % Engine.get_process_frames())
	_no_banners = true
	await _wait(0.5)
	while _game._story.visible: # the hall's own picture
		await _wait(0.1)
	print("mark hall %d" % Engine.get_process_frames())
	await _wait(1.2)
	var lord: Dictionary = s.floor_map.envoys[0]
	await _walk(s, lord.cell, STEPS, 1)
	await _game.flow.press("up") # into the lord: it speaks
	print("mark lord %d" % Engine.get_process_frames())
	await _wait(2.5)


## A clan's own come after you for what you did to one of them: you back away down a hall, they follow step for step, and
## when you stop and step their way one of them has you.
func _hunt(s, hunters: Array, kind: String, deed: PackedStringArray) -> void:
	var f = s.floor_map
	var best := {}
	for y in f.size: # the hall with the most room: four cells to back into, five ahead, and floor either side of where they stand
		for x in f.size:
			for i in 4:
				var c := Vector2i(x, y)
				var d: Vector2i = FloorMap.DIRS[i]
				var side := Vector2i(-d.y, d.x)
				if range(-4, 6).any(func(k): return not _plain(f, c + d * k)):
					continue
				var wide := [side, -side].filter(func(v): return _plain(f, c + d * 3 + v)).size()
				if best.is_empty() or wide > best.wide:
					best = {"cell": c, "facing": i, "wide": wide}
	if best.is_empty():
		print("explore_film: no hall long enough to be hunted down on this floor")
		return
	var ahead: Vector2i = FloorMap.DIRS[best.facing]
	var across := Vector2i(-ahead.y, ahead.x)
	var places: Array = [best.cell + ahead * 3 + across, best.cell + ahead * 3 - across].filter(func(c): return _plain(f, c))
	places = [best.cell + ahead * 2] + places + [best.cell + ahead * 4, best.cell + ahead * 5]
	for i in hunters.size():
		var m = hunters[i]
		_forget(m)
		m.species = str(Kinds.info(kind).species)
		m.kind = kind
		m.genre = str(Kinds.info(kind).genre)
		m.cell = places[i]
		m.lurking = false
		m.hold = 0
	if deed.size() == 3:
		Clans.record(s, {"species": str(Kinds.info(deed[1]).species), "name": deed[2], "boss": false}, deed[0])
	s.cell = best.cell
	s.facing = best.facing
	s.look()
	_no_banners = true # Wick's hello would sit over them
	await _wait(1.6)
	print("mark hunt %d (B%dF)" % [Engine.get_process_frames(), s.depth])
	for step in 4:
		await _game.flow.press("down")
		await _wait(0.34)
	_no_banners = false # what the one that catches you has heard is said on the picture
	print("mark turn %d" % Engine.get_process_frames())
	var tries := 0
	while s.stage == "explore" and tries < 4: # their way: the nearest walks into you
		await _game.flow.press("up")
		await _wait(0.34)
		tries += 1
	print("mark caught %d" % Engine.get_process_frames())
	await _wait(4.0)


## Floor with nothing on it: no pad to be carried off by, no stairs.
func _plain(f, c: Vector2i) -> bool:
	return f.is_open(c) and f.pad_partner(c) == null and c != f.stairs


## The set builds a monster's model once; drop it, so a changed kind shows.
func _forget(m) -> void:
	var stage = _game._stage
	if stage._models.has(m):
		stage._models[m].queue_free()
		stage._tags[m].queue_free()
		stage._models.erase(m)
		stage._tags.erase(m)
		stage._tag_light.erase(m)


## Towards a cell (the stairs) by the shortest way, stopping `short` cells before it: short of the champion by the stairs.
func _walk(s, to: Vector2i, steps: int, short: int) -> void:
	var f = s.floor_map
	var from := {s.cell: s.cell}
	var queue: Array = [s.cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in FloorMap.DIRS:
			var n: Vector2i = c + d
			if (f.is_open(n) or n == to) and not from.has(n):
				from[n] = c
				queue.append(n)
	var path: Array = []
	var at: Vector2i = to
	while from.has(at) and at != s.cell:
		path.push_front(at)
		at = from[at]
	print("mark walk %d (%d cells to go, B%dF)" % [Engine.get_process_frames(), path.size(), s.depth])
	var cold_at := int(OS.get_environment("FILM_COLD")) if OS.has_environment("FILM_COLD") else -1
	for i in mini(steps, path.size() - short):
		if i == cold_at: # as cold as a run of killing leaves the halls (rules/warmth.gd), from this step on
			s.tally.slain += 14
			print("mark cold %d" % Engine.get_process_frames())
		await _face(s, FloorMap.DIRS.find(path[i] - s.cell))
		await _game.flow.press("up")
		s.banner = null
		await _wait(0.3)


## Into a cracked wall from three cells back, and on through it.
func _crack(s) -> void:
	var f = s.floor_map
	for y in f.size:
		for x in f.size:
			var c := Vector2i(x, y)
			if not f.is_cracked(c):
				continue
			for i in 4:
				var d: Vector2i = FloorMap.DIRS[i]
				if f.is_open(c - d) and f.is_open(c - d * 2) and f.is_open(c - d * 3):
					s.cell = c - d * 3
					s.facing = i
					s.look()
					await _wait(0.8)
					s.banner = null
					print("mark crack %d (B%dF)" % [Engine.get_process_frames(), s.depth])
					for step in 5:
						await _game.flow.press("up")
						await _wait(0.5)
					await _wait(1.5)
					return
	print("explore_film: no cracked wall with a run-up on this floor")


func _face(s, facing: int) -> void:
	while facing >= 0 and s.facing != facing:
		await _game.flow.press("right" if (facing - s.facing + 4) % 4 == 1 else "left")
		await _wait(0.22)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
