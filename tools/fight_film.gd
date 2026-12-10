## Plays one fight for a film of it (godot's `--write-movie`), for a trailer: it walks up to a monster, lets the fight start,
## and takes its turns the way a player would, so the strike's line and the dodge's diamond are seen moving. It needs a real
## window:
##   FILM_KIND=gazer FILM_ACTS="strike|heavy" godot --path . --write-movie /some/dir/gazer.avi --fixed-fps 30 \
##       -s res://tools/fight_film.gd -- nosave floor=3 [seed=7] [nofocus]
## FILM_KIND is the kind the monster wears (data/kinds.json), or `boss` for the floor's champion. FILM_ACTS is what you do, turn
## by turn, split by `|`: `strike`, `heavy`, `talk:<a line to type>`, `spare` (it gives in and is asked along), `slay` (the
## next strike kills it) and `cold` (after the fight the halls are as cold as a run of killing leaves them, and you walk on).
## A line you talk with goes into the game's own talk box a letter at a time. The foe's attack is dodged between your turns.
## With FILM_DEED=slain:rock:GLOP (a deed, the kind it was done to, and to whom) the clans have heard of that deed before
## the fight, so the monster you walk up to has something to say about it (WORD HAS SPREAD), and the film stays on that.
## FILM_WHO=PATCH walks up to the monster of that name, not the floor's first. It prints the frame each moment begins on
## (`mark <name> <frame>`). The party's tab and achievement pop-ups are left off the picture. Nothing reaches the player's
## saves.
extends SceneTree

const Clans = preload("res://src/rules/clans.gd")
const Dodge = preload("res://src/rules/dodge.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Flags = preload("res://src/utils/flags.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Kinds = preload("res://src/rules/kinds.gd")

const DECIDE_MS := 130.0 # how often the dodging hand thinks
const LATENCY_MS := 90.0 # and how late it sees a warning
const STEPS := [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const KEYS := {Vector2i(1, 0): "right", Vector2i(-1, 0): "left", Vector2i(0, 1): "down", Vector2i(0, -1): "up"}

var _game
var _flow
var _s
var _story_frames := 0


func _initialize() -> void:
	Flags.set_args(OS.get_cmdline_user_args() as PackedStringArray + PackedStringArray(["nosave", "nosound", "notips", "nojev", "no-roaming"]))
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
	_flow = _game.flow
	var waited := 0.0
	while (_flow.state.stage != "explore" or _game._story.visible) and waited < 20.0:
		if _game._story.visible: # a story picture holds the game until a key
			_game._story._age = 99.0
			_game._story._dismiss()
		await _wait(0.2)
		waited += 0.2
	_s = _flow.state
	var f = _s.floor_map
	var kind := OS.get_environment("FILM_KIND")
	var deed := OS.get_environment("FILM_DEED").split(":", false) # what the clans have heard of, done before the film: deed, kind, who
	var who := OS.get_environment("FILM_WHO") # the one to walk up to, by name: the floor's first when it isn't said
	var m = f.monsters.filter(func(x): return x.boss).front() if kind == "boss" else f.monsters.filter(func(x): return not x.boss and (who == "" or str(x.name) == who) and (deed.size() < 3 or str(x.name) != deed[2])).front()
	for other in f.monsters: # nobody else to walk into, nor standing in the picture behind it
		if other != m and not other.boss:
			_forget(other)
	f.monsters = f.monsters.filter(func(x): return x == m or x.boss)
	if f.get("envoys") is Array:
		f.envoys = []
	if kind != "boss" and Kinds.has(kind):
		_forget(m)
		m.species = str(Kinds.info(kind).species)
		m.kind = kind
		m.genre = str(Kinds.info(kind).genre)
	_s.rotate_mini_games = false # its own attack, every turn
	_game._toast.modulate.a = 0.0 # an achievement earned mid-film would sit over the fight
	_game._tips.modulate.a = 0.0 # nor the party's tab in the corner: a film shows the fight, not the screen's furniture
	_s.max_hp = 60
	_s.hp = 60
	_s.banner = null
	if deed.size() == 3:
		Clans.record(_s, {"species": str(Kinds.info(deed[1]).species), "name": deed[2], "boss": false}, deed[0])
	await _approach(m)
	for act in OS.get_environment("FILM_ACTS").split("|", false):
		if _s.stage == "menu" or (act == "cold" and _s.stage == "explore"):
			await _act(m, act)
	await _wait(1.2)
	quit()


## A story picture (a champion's drawing) holds the game until a key: it gets its moment, then goes.
func _each_frame() -> void:
	RenderingServer.force_draw(false)
	var story = _game.get("_story") if _game != null else null
	if story == null or not story.visible:
		_story_frames = 0
		return
	_story_frames += 1
	if _story_frames == 1 and _s != null:
		_mark("story")
	if _story_frames > 60 and _story_frames % 12 == 0:
		story._age = 99.0 # past the guard that keeps the key that brought it on from sending it away
		story._dismiss()


## From a few cells off, straight at it, until the fight starts.
func _approach(m) -> void:
	for steps in [4, 3, 2]:
		if _stand_before(m, steps):
			break
	await _wait(0.9)
	_mark("approach")
	var tries := 0
	while _s.stage == "explore" and tries < 7:
		await _flow.press("up")
		if _s.stage == "explore": # what the picture says as the fight starts is left on it
			_s.banner = null
		await _wait(0.34)
		tries += 1
	if _s.stage == "explore": # it wandered off the line
		_stand_before(m, 1)
		await _flow.go("intro", {"foe": m})
	_mark("intro")
	if OS.has_environment("FILM_DEED"):
		await _wait(3.2) # what it has heard, on the picture, and what it says about it
	await _foe_turn()


func _act(m, act: String) -> void:
	if act.begins_with("talk:"):
		await _flow.press("2")
		await _wait(0.5)
		var say := -1
		for i in _s.menu.size():
			if str(_s.menu[i].label) == "SAY SOMETHING":
				say = i
		if say < 0:
			return
		await _flow.press(str(say + 1))
		await _wait(0.6)
		var line := act.trim_prefix("talk:")
		var box: LineEdit = _game._dock._talk # the game's own talk box: the line goes in a letter at a time, as it is typed
		_mark("typing")
		for i in line.length():
			box.text = line.left(i + 1)
			box.caret_column = i + 1
			await process_frame
			await process_frame
		await _wait(0.5)
		_mark("talk")
		box.clear()
		await _flow.submit_text(line)
		await _wait(2.4) # what it makes of the line, and what it says back, before the fight goes on
		await _foe_turn()
	elif act == "strike" or act == "heavy" or act == "slay":
		if act == "slay":
			m.hp = 1
		await _flow.press("5" if act == "heavy" else "1")
		var waited := 0.0
		while _s.bar == null and waited < 2.0:
			await process_frame
			waited += 1.0 / 30.0
		if _s.bar == null:
			return
		_mark(act)
		while _s.bar != null and (_flow.clock - float(_s.bar.t0)) / float(_s.bar.dur) < float(_s.bar.get("at", 0.5)) - 0.02:
			await process_frame
		await _flow.press("confirm")
		_mark(act + "_lands")
		await _foe_turn()
	elif act == "spare":
		_mark("spare")
		await _flow.encounter.defeat(m, "spared")
		await _wait(1.6)
		_mark("asked_along")
		if _s.stage == "ask":
			await _flow.press("1")
		await _wait(1.4)
		await _foe_turn()
		_mark("joined")
		await _wait(1.5)
	elif act == "cold":
		_s.tally.slain += 14 # a run of killing: the halls shut their eyes (rules/warmth.gd)
		await _wait(0.4)
		_mark("cold")
		for step in 6:
			await _flow.press("up" if step % 3 != 2 else "left")
			_s.banner = null
			await _wait(0.4)


## The foe's turn, and whatever waits on a key, until it is yours again or the fight is over.
func _foe_turn() -> void:
	var idle := 0.0
	var next_decide := 0.0
	var in_dodge := false
	while idle < 14.0:
		if _s.dodge != null:
			if not in_dodge:
				in_dodge = true
				_mark("dodge_" + str(_s.dodge.genre))
			if _flow.clock >= next_decide:
				next_decide = _flow.clock + DECIDE_MS
				var step := _plan(_s.dodge, _flow.clock)
				if step != Vector2i.ZERO:
					await _flow.press(KEYS[-step if _s.dodge.mirror else step])
		else:
			in_dodge = false
			if _s.stage in ["menu", "explore", "dead", "end", "keepsake"] and not _flow.busy:
				return
			if _s.stage == "ask" and not _flow.busy:
				if OS.get_environment("FILM_ACTS").contains("spare"):
					return
				await _flow.press("2") # it offered to come along and the film isn't about that
			elif _s.stage == "social" and not _flow.busy: # it asks for something of its own accord: looked at, then left
				_mark("social")
				await _wait(1.6)
				await _flow.press("cancel")
			elif _s.hint == "ANY KEY CONTINUE":
				await _wait(0.9) # long enough to read what it said
				await _flow.press("confirm")
		await process_frame
		idle += 1.0 / 30.0


## The dodging hand of tools/sim_dodge.gd: the step whose next two squares hurt least, standing still when nothing does.
func _plan(run, t: float) -> Vector2i:
	var best := INF
	var best_step := Vector2i.ZERO
	for a in STEPS:
		var c1: Vector2i = run.soul + a
		if not _open(run, c1):
			continue
		var cost1 := _danger(run, c1, t, t + DECIDE_MS, t)
		for b in STEPS:
			var c2: Vector2i = c1 + b
			if not _open(run, c2):
				continue
			var cost: float = cost1 * 2.0 + _danger(run, c2, t + DECIDE_MS, t + DECIDE_MS * 3.0, t) + (0.01 if a != Vector2i.ZERO else 0.0) + (0.005 if b != Vector2i.ZERO else 0.0)
			if cost < best:
				best = cost
				best_step = a
	return best_step


func _open(run, c: Vector2i) -> bool:
	return Dodge.in_box(c.x, c.y) and not run.blocked.has(Dodge.index(c.x, c.y))


func _danger(run, c: Vector2i, from: float, to: float, now: float) -> float:
	var k := Dodge.index(c.x, c.y)
	var out := 0.0
	for h in run.hazards:
		var drawn: float = maxf(h.warn, h.hit - float(h.shows)) if h.has("shows") else h.warn
		if DodgeRun.CATCHES.has(h.kind):
			if h.cells.has(k) and now >= drawn:
				out -= 0.004 # worth a step: a heart, a star, the dance's pad
			continue
		if now < drawn + LATENCY_MS:
			continue
		if h.cells.has(k) and h.hit < to and h.end > from:
			out += 1.0
	return out


func _stand_before(m, steps: int) -> bool:
	for i in 4:
		var c: Vector2i = m.cell
		var n := 0
		while n < steps and _s.floor_map.is_open(c - FloorMap.DIRS[i]):
			c -= FloorMap.DIRS[i]
			n += 1
		if n == steps:
			_s.cell = c
			_s.facing = i
			_s.look()
			return true
	return false


## The set builds a monster's model once; drop it, so a changed kind shows.
func _forget(m) -> void:
	var stage = _game._stage
	if stage._models.has(m):
		stage._models[m].queue_free()
		stage._tags[m].queue_free()
		stage._models.erase(m)
		stage._tags.erase(m)
		stage._tag_light.erase(m)


func _mark(name: String) -> void:
	print("mark %s %d" % [name, Engine.get_process_frames()])


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout
