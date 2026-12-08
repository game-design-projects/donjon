## The test room: one hall that holds every monster there is, for trying each of them out, and every mini-game. The hall lies on its
## side, running left to right from the start, and they stand in rows across it, one after another, with an aisle either side of each: first the mini-games' stands (one for each game in data/minigames.json, four to a row, and the
## level post beside the nearest row, which sets the level they are all played at), then the kinds of B1F nearest the start, each deeper floor's behind them, then one elite of every clan
## (data/floors.json's `test_room.elites` says of which kind), and the champions at the far end. Each is made as its own floor
## would make it (its health at that floor's toughness, a champion with its floor's attacks), nobody walks about, and the stairs
## in the corner behind you are the way out. The flow puts the room and the party back as they were after every fight
## (game/flow.gd), so one fight never colours the next. The hall is built from data/kinds.json, so a new kind has its place here
## without anyone drawing it in.
extends RefCounted

const Attacks = preload("res://src/rules/attacks.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Clans = preload("res://src/rules/clans.gd")
const Content = preload("res://src/rules/content.gd")
const FloorGen = preload("res://src/rules/floor_gen.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Floors = preload("res://src/rules/floors.gd")
const Kinds = preload("res://src/rules/kinds.gd")
const Lords = preload("res://src/rules/lords.gd")
const Requests = preload("res://src/rules/requests.gd")
const Monster = preload("res://src/rules/monster.gd")
const Rng = preload("res://src/utils/rng.gd")
const Stakes = preload("res://src/rules/stakes.gd")

const STAND_COLS := 6 # how many mini-game stands stand in a row; the level post stands beside the nearest row
const FORWARD := 1 # the way the hall runs from the start: east, the rows of stands and monsters side by side along it
const BACK := 3 # and the way to the start, from a stall: the aisle you came by
const SEED := 400 # its monsters are drawn from a seed of their own (rules/floors.gd has 100 and 200, the practice floor 300)


static func table() -> Dictionary:
	return Content.table("floors").test_room


## Who stands in each row, the nearest first: [{depth, lines: [roster line, with `elite` on an elite's]}]. A floor's kinds in
## the file's order, then the elites, then the champions in the order of their floors.
static func rows() -> Array:
	var out := []
	for depth in range(1, Kinds.deepest() + 1):
		out.append(Kinds.at_depth(depth).map(func(line): return FloorGen.roster_line(line, Floors.plan(depth))))
	var elites := []
	for id in table().elites:
		if not Kinds.has(str(id)):
			push_error("test room: no kind '%s' to make an elite of" % id)
			continue
		var line: Dictionary = FloorGen.roster_line(Kinds.line(str(id)), Floors.plan(int(Kinds.info(str(id)).depth)))
		line.elite = true
		elites.append(line)
	out.append(elites)
	out.append(range(1, Floors.run_floors() + 1).map(func(depth): return FloorGen.champion_line(Floors.plan(depth))))
	return out


## The games' stands, nearest the start first: a stand for every game (shared ones and every kind's own, docs/GAMES.md), grouped
## by the floor the game is from, B1F's first, each floor's in rows of `STAND_COLS` game ids in data/minigames.json's order.
static func stand_rows() -> Array:
	var out := []
	for depth in range(1, Stakes.LEVELS + 1):
		var ids: Array = Stakes.ids().filter(func(id): return int(Stakes.game(id).from) == depth)
		for i in range(0, ids.size(), STAND_COLS):
			out.append(ids.slice(i, i + STAND_COLS))
	return out


## The floor a row of stands is from (its games'), 1 to 5.
static func stand_floor(row: Array) -> int:
	return int(Stakes.game(str(row[0])).from) if not row.is_empty() else 1


## The foe a mini-game stand plays against: a B1F kind made on a seed of its own (the dodge box wants a foe, and what the game asks of
## you comes from the stand's level, not from it). Nothing about it is kept.
static func drill_foe():
	var line: Dictionary = FloorGen.roster_line(Kinds.at_depth(1)[0], Floors.plan(1))
	return Monster.make(Rng.new(SEED), line, Vector2i.ZERO, {})


## The level after `level` at the level post: one up to the fifth, then the tutorial (one past the fifth), then back to 1.
static func next_level(level: int) -> int:
	return level % (Stakes.LEVELS + 1) + 1


## Whether the stand for `id` plays its tutorial now: the post is on the tutorial, or the room has not shown that game yet.
static func teaches(id: String, level: int, seen: Dictionary) -> bool:
	return level > Stakes.LEVELS or not seen.has(id)


## The mini-game's name on its stand and in the log: its name in data/encounter.json.
static func game_name(id: String) -> String:
	return str(Content.table("encounter").genres[id].name)


## What the stand's tag says: its game and what it will be played as (a level, or the tutorial), or for the level post, its setting.
static func tag_of(stand: Dictionary, level: int, seen := {}) -> String:
	var t := table()
	if stand.kind == "level":
		return str(t.post_tutorial_tag) if level > Stakes.LEVELS else str(t.post_tag) % level
	if teaches(str(stand.game), level, seen):
		return str(t.stand_new_tag) % game_name(str(stand.game))
	return str(t.stand_tag) % [game_name(str(stand.game)), level]


## The colour of the walls beside the monsters of row `band` (0 is B1F's; then each deeper floor, the elites, the champions), so
## the walls say which floor the monsters before them are from: data/floors.json's `test_room.wall_colors`, round and round.
static func wall_color(band: int) -> Color:
	var colors: Array = table().wall_colors
	return Color(str(colors[band % colors.size()]))


## How many monsters the room holds.
static func count() -> int:
	var n := 0
	for row in rows():
		n += row.size()
	return n


## The room, with everyone in it. `rng` names them and rolls their moods and traits, as on any floor.
static func make(rng: Rng):
	var t0 := Time.get_ticks_usec()
	var all := rows()
	var cols := 0
	for row in all:
		cols = maxi(cols, row.size())
	var stands := stand_rows()
	cols = maxi(cols, STAND_COLS + 1) # the level post takes a stall beside the nearest row of stands
	var inner_w := cols * 2 + 1 # across the hall: an aisle, then a stall and an aisle for each
	var inner_h := (all.size() + stands.size()) * 2 + 1 # along it: the same, for each row of stands and monsters
	var f := FloorMap.new()
	f.seed_value = rng.seed_value
	f.size = maxi(inner_h, inner_w + 2) + 2 # a floor is square; the +2 across leaves a wall to cut the way out into
	var top := (f.size - inner_w) / 2
	var at := func(d: int, k: int) -> Vector2i: return Vector2i(1 + d, top + k) # `d` cells along the hall from its start end, `k` across it
	for y in f.size:
		var row := []
		for x in f.size:
			row.append(1 if x >= 1 and x <= inner_h and y >= top and y < top + inner_w else 0)
		f.grid.append(row)
	f.start = at.call(0, (cols / 2) * 2) # the middle of the start end, facing along the hall, so the rows run away on both sides
	f.entry = FORWARD
	f.stairs = at.call(0, -1)
	f.grid[f.stairs.y][f.stairs.x] = 1
	for r in stands.size(): # nearest the start: a stand for each mini-game, played by walking into it
		for c in stands[r].size():
			f.stands.append({"cell": at.call(1 + r * 2, 1 + c * 2), "kind": "game", "game": str(stands[r][c])})
	f.stands.append({"cell": at.call(1, 1 + STAND_COLS * 2), "kind": "level", "game": ""})
	var taken := {}
	for r in all.size():
		var row: Array = all[r]
		for c in row.size():
			var m = Monster.make(rng, row[c], at.call(1 + (r + stands.size()) * 2, 1 + c * 2), taken)
			if row[c].get("elite", false):
				m.become_elite(float(Clans.elite().hp_scale))
			f.monsters.append(m)
	for r in stands.size(): # a row of stands wears its floor's colour, as that floor's monsters do
		var stand_x: int = at.call(1 + r * 2, 0).x
		f.wall_tints[stand_x] = wall_color(stand_floor(stands[r]) - 1)
		f.wall_tints[stand_x + 1] = wall_color(stand_floor(stands[r]) - 1)
	for r in all.size(): # a row's zone, side by side along the hall: its stall's map column and the aisle beyond it wear that row's colour
		var stall_x: int = at.call(1 + (r + stands.size()) * 2, 0).x
		f.wall_tints[stall_x] = wall_color(r)
		f.wall_tints[stall_x + 1] = wall_color(r)
	# a clan's lord asking its favour, in a stall of the grid like everyone else (the aisles stay clear to walk): the walk's other half,
	# so a playtest can try a favour (and the request stage that carries it) without reaching the floor of a run that has one. It
	# takes the first stall nothing stands in, nearest the start, and the thing it wants lies in the next one. The room puts every
	# monster back after a fight, so a rid's target would be standing again before the favour could be reported and a spare's never
	# leaves at all: a fetch is the one favour the room can pay, and the lord asks for the thing that lies near it.
	var free := []
	for r in all.size() + stands.size():
		for c in cols:
			var stall: Vector2i = at.call(1 + r * 2, 1 + c * 2)
			if f.is_open(stall) and f.stand_at(stall).is_empty() and f.monster_at(stall) == null:
				free.append(stall)
	var lord: Dictionary = Lords.due("halls", f.seed_value, [], [], false, {})
	if not lord.is_empty() and free.size() >= 2:
		lord.kind = "fetch" # the room can pay no other favour (see above)
		f.quester = {"cell": free[0]}
		if Requests.fill_lord(Rng.new(f.seed_value), f, lord, {"items": true}) and str(f.quester.want) != "":
			f.pickups.append({"cell": free[1], "item": str(f.quester.want)})
			print("test room: the lord stands at %s, what it wants lies at %s" % [free[0], free[1]])
		else:
			f.quester = {} # a favour that could not be paid is no favour to show
	print("test room: %dx%d, %d monsters in %d rows, %d stands in %d rows, in %d ms" % [f.size, f.size, f.monsters.size(), all.size(), f.stands.size(), stands.size(), (Time.get_ticks_usec() - t0) / 1000])
	return f


## The floor a monster is from: its kind's, or for a champion the floor it guards. Its fight runs at that floor's pace.
static func depth_of(m) -> int:
	if m.boss:
		var champions: Array = Content.table("floors").champions
		for i in champions.size():
			if str(champions[i].name) == m.name:
				return i + 1
		return Floors.run_floors()
	return int(Kinds.info(str(m.kind)).get("depth", 1))


## One line about who this is, for the log: its name, what it is, where it is from, how it fights and its health.
static func describe(m) -> String:
	var t := table()
	if m.boss:
		return str(t.champion) % [m.name, depth_of(m), m.max_hp]
	var genres: Dictionary = Content.table("encounter").genres
	var genre := " / ".join(Attacks.list_of(m, DodgeRun.MINI_GAMES).map(func(g): return str(genres[g].name))) # its four, in the order the room's turns go round them
	return str(t.elite if m.elite else t.kind) % [m.name, Kinds.title(m), depth_of(m), genre, m.max_hp]


## What the log says standing at `cell` and facing `facing`: who (or which mini-game stand) is right in front of you, or failing
## that who stands at your sides, or "" with nobody near. `level` is the level the stands are set to.
static func ahead(floor_map, cell: Vector2i, facing: int, level := 1, seen := {}) -> String:
	var front = floor_map.monster_at(cell + FloorMap.DIRS[facing])
	if front != null:
		return describe(front)
	var stand: Dictionary = floor_map.stand_at(cell + FloorMap.DIRS[facing])
	if not stand.is_empty():
		return describe_stand(stand, level, seen)
	var left = _at(floor_map, cell + FloorMap.DIRS[(facing + 3) % 4])
	var right = _at(floor_map, cell + FloorMap.DIRS[(facing + 1) % 4])
	if left == null and right == null:
		return ""
	var t := table()
	return str(t.beside) % [_short(left, t), _short(right, t)]


## One line about a stand, for the log: the game and what kind it is and the level it is played at; for the level post, how to set it.
static func describe_stand(stand: Dictionary, level: int, seen := {}) -> String:
	var t := table()
	if stand.kind == "level":
		return str(t.post_tutorial) if level > Stakes.LEVELS else str(t.post) % [level, Stakes.LEVELS]
	var kind: String = Stakes.game(str(stand.game)).kind
	if teaches(str(stand.game), level, seen):
		return str(t.stand_new) % [game_name(str(stand.game)), kind]
	return str(t.stand) % [game_name(str(stand.game)), kind, level]


## A monster or a stand in `cell`, or null.
static func _at(floor_map, cell: Vector2i):
	var m = floor_map.monster_at(cell)
	if m != null:
		return m
	var stand: Dictionary = floor_map.stand_at(cell)
	return null if stand.is_empty() else stand


static func _short(who, t: Dictionary) -> String:
	if who == null:
		return str(t.nobody)
	if who is Dictionary: # a stand
		return str(t.post_name) if who.kind == "level" else game_name(str(who.game))
	return who.name if who.boss else "%s%s" % ["ELITE " if who.elite else "", Kinds.title(who)]
