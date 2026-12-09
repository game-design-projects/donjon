## Makes a floor in passes: a layout from the biome's generator (rules/maps), checked and carved again if it won't do; the secrets;
## the stairs at the far end; and the monsters spread along the way from near to far. Every draw comes from the floor's generator, so
## the same seed makes the same floor. With no biome it is the classic maze, drawing the numbers it always drew.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Grid = preload("res://src/rules/maps/grid.gd")
const Items = preload("res://src/rules/items.gd")
const Investigation = preload("res://src/rules/investigation.gd")
const Architecture = preload("res://src/rules/architecture.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Lords = preload("res://src/rules/lords.gd")
const DodgeRun = preload("res://src/rules/dodge_run.gd")
const Kinds = preload("res://src/rules/kinds.gd")
const Monster = preload("res://src/rules/monster.gd")
const Requests = preload("res://src/rules/requests.gd")
const Rng = preload("res://src/utils/rng.gd")
const Secrets = preload("res://src/rules/secrets.gd")

## A biome names one of these (data/biomes.json); each is a file of its own in rules/maps, with `carve(rng, size, params)`.
const GENERATORS := {
	"halls": preload("res://src/rules/maps/halls.gd"),
	"chunks": preload("res://src/rules/maps/chunks.gd"),
	"caves": preload("res://src/rules/maps/caves.gd"),
}
const SIZE := 13 # the classic floor
const HALL_RADIUS := Grid.HALL_RADIUS
const SHORTCUT_TRIES := 12
const CARVE_TRIES := 100 # a layout that won't do is carved again, from the same generator, so a seed still makes one floor
const EXTRA_MONSTER_CELLS := 3 # a floor this much wider than the classic one has one more monster
const MIN_MONSTER_DISTANCE := 3 # steps from the start before the first monster may stand
const MONSTER_SPACING := 2 # no two monsters within this many cells of each other (Manhattan)
const LORD_SEED := 400 # a lord's own draws, apart from the floor's: the layout stays what the floor's seed always made
const LORE_SEED := 300 # the writing is placed from a generator of its own, so the rest of a floor is what that seed always made


## `plan` (rules/floors.gd) says how deep the floor is, who guards it, its biome and its secrets; without one it is the classic first
## floor.
static func generate(rng: Rng, plan := {}):
	var maker = begin(rng, plan)
	while maker.step():
		pass
	return maker.map


## The same floor made a pass at a time, for the game to spread over frames (`step` does one pass, true while there are more): a
## floor takes 25-70 ms in one go, a freeze on the stairs. Whatever makes the passes, in whatever pauses, the floor is the same.
static func begin(rng: Rng, plan := {}):
	return new(rng, plan)


# The passes: instance state of the floor being made (see `begin`).
const PASSES := 11 # the cases of `step`

var map # the FloorMap being made, the whole floor once `step` has said there is no more
var _rng: Rng
var _plan: Dictionary
var passes := 0
var spent_us := 0
var _next := 0
var _hall := Vector2i.ZERO
var _walk := {}
var _secrets := {}
var _lord := {}
var _stirs := {}
var _envoy_rng: Rng
var _envoys_placed := 0
var _stood := {}

func _init(r: Rng, p: Dictionary) -> void:
	_rng = r
	_plan = p.duplicate()
	_plan.taken = (_plan.get("names_taken", {}) as Dictionary).duplicate() # the names met this run, and this floor's as they are given
	map = FloorMap.new()
	map.seed_value = _rng.seed_value
	map.hp_scale = float(_plan.get("hp_scale", 1.0))

## One pass of the floor; true while another is left.
func step() -> bool:
	var t0 := Time.get_ticks_usec()
	var stay := false # this pass comes round again
	match _next:
		0:
			var biome: Dictionary = _plan.get("biome", {})
			map.biome = str(biome.get("id", ""))
			_hall = _lay_out(map, _rng, biome)
		1:
			_walk = _walk_from(map, map.start, _hall)
			_secrets = (_plan.get("secrets", {}) as Dictionary).duplicate() # a copy: the vault is this floor's, and the biome's numbers stay as they are
			if bool(_plan.get("vault", false)):
				_secrets.vault = true
			if not _secrets.is_empty():
				Secrets.hide_chests(_rng, map, _walk, _hall, _secrets)
				_walk = _walk_from(map, map.start, _hall)
			map.stairs = _walk.farthest
		2:
			if not _secrets.is_empty():
				Secrets.place_pads(_rng, map, _walk, _hall, _secrets)
			if _plan.get("shop", false):
				var cell: Variant = Secrets.place_trader(_rng, map, _walk, _hall)
				if cell != null:
					map.merchant = {"cell": cell, "stock": Items.stock(_rng, _plan)}
		3:
			if _plan.get("lords", false) or _plan.get("lords_return", false): # at home here, or back where its biome comes round again
				_lord = Lords.due(str(map.biome), int(map.seed_value), _plan.get("lords_done", []), _plan.get("lords_sworn", []), bool(_plan.get("lords_return", false)), _plan.get("lords_standing", {}))
			if _plan.get("request", false):
				var cell: Variant = Secrets.place_trader(_rng, map, _walk, _hall)
				if cell != null:
					map.quester = {"cell": cell} # the draw is made whether or not a lord takes the asker's part, so the floor keeps its seed
		4:
			if _plan.get("lurkers", false) and int(_plan.get("count", -1)) <= 0: # a quiet way down is quiet
				var numbers: Dictionary = Content.table("npcs").lurkers
				for cell in Secrets.place_lurkers(_rng, map, _walk, _hall, _rng.int_range(int(numbers.count[0]), int(numbers.count[1]))):
					_stirs[cell] = true
			if _plan.get("items", false):
				for item in Items.floor_finds(_rng, _plan):
					var cell: Variant = Secrets.quiet_spot(_rng, map, _walk, _hall, _stirs)
					if cell != null:
						map.pickups.append({"cell": cell, "item": item})
		5:
			var reserved: Dictionary = map.reserved()
			reserved.merge(_stirs)
			map.monsters = _place_monsters(_rng, _walk, _hall, _plan, reserved)
			_add_lurkers(_rng, map, _stirs.keys(), _plan)
			if not _lord.is_empty(): # after the monsters stand: on a floor that already had someone asking, the lord is that one
				_place_lord(map, _walk, _hall, _lord)
		6:
			if _plan.has("envoys"): # the clans' askers stand here instead of a stray one: its place was drawn and kept clear, so the floor is laid out as its seed always made it, and nobody takes it
				map.quester = {}
			if not map.quester.is_empty():
				_finish_request(_rng, map, _walk, _hall, _plan, _stirs)
		7:
			if _plan.get("lore", false):
				_write_on_a_wall(map, _walk, _hall)
		8:
			stay = _place_an_envoy() # one asker a pass: each looks for its place over the floor
		9:
			if _plan.has("depth") and not _plan.get("practice", false):
				Investigation.place(map, int(_plan.depth), _walk, _hall)
		_:
			if _plan.has("depth") and not _plan.get("practice", false):
				Architecture.place(map, int(_plan.depth))
	if not stay:
		_next += 1
	passes += 1
	spent_us += Time.get_ticks_usec() - t0
	var more := _next <= PASSES - 1
	if not more:
		print("floor: seed %d, %s %dx%d, stairs at %s, %d monsters, %d chests, %d pads, %d items%s%s%s, in %d ms" % [_rng.seed_value, map.biome if map.biome != "" else "classic", map.size, map.size, map.stairs, map.monsters.size(), map.treasure.size(), map.teleports.size() * 2, map.pickups.size(), ", a trader" if not map.merchant.is_empty() else "", ", someone asking" if not map.quester.is_empty() else "", ", writing at %s" % map.lore.cell if not map.lore.is_empty() else "", spent_us / 1000])
	return more


## The floor's lord (rules/lords.gd) in its biome: its place drawn from a generator of its own, so the floor's own draws, and
## so its layout, are what the seed always made. A lord is due here (#166), so its place is not given up for want of the
## usual stretch of the walk: `Secrets.place_lord` falls back on any cell it may stand on that leaves a way through the floor
## whole, and a floor that somehow has none says so rather than quietly losing the run's second favour, the pact and the warren.
static func _place_lord(f, walk: Dictionary, hall: Vector2i, lord: Dictionary) -> void:
	if f.quester.is_empty(): # no one was asking here: a place of its own, from the lord's generator, after the monsters stand
		var lrng := Rng.new(Rng.offset(int(f.seed_value), LORD_SEED))
		var stood := {}
		for m in f.monsters: # they are here already, and `reserved()` does not know them
			stood[m.cell] = true
		var cell: Variant = Secrets.place_lord(lrng, f, walk, hall, stood)
		if cell == null:
			print("floor: no place for %s, the lord of %s" % [lord.name, lord.clan])
			return
		f.quester = {"cell": cell}
	f.quester["lord"] = lord # the asker is the lord; `_finish_request` fills it with the lord's own favour


## The clans' askers (rules/envoys.gd), each at a place of its own drawn from the askers' generator once everything else is
## down, so the floor's own draws, and so its layout, are what its seed always made. `asking` names a request for each (its
## own clan member asks it), or a clan (its asker, with everything the clan wants).
func _place_an_envoy() -> bool:
	var asking: Array = _plan.get("envoys", [])
	if _envoy_rng == null:
		_envoy_rng = Rng.new(Rng.offset(int(map.seed_value), Envoys.SEED))
		for m in map.monsters: # they are here already, and `reserved()` does not know them
			_stood[m.cell] = true
	if _envoys_placed >= asking.size():
		return false
	var what = asking[_envoys_placed]
	var cell: Variant = Secrets.place_asker(_envoy_rng, map, _walk, _hall, _envoys_placed, asking.size(), _stood)
	if cell == null:
		print("floor: no place for the asker of %s" % what)
	else:
		map.envoys.append(Envoys.figure(str(what), cell) if Envoys.is_clan(str(what)) else Envoys.asker(str(what), cell))
		_stood[cell] = true
	_envoys_placed += 1
	return _envoys_placed < asking.size()


## The writing (rules/lore.gd), on a wall nobody stands in front of. Which piece it is is decided when it is read.
static func _write_on_a_wall(f, walk: Dictionary, hall: Vector2i) -> void:
	var keep_off := {}
	for m in f.monsters:
		keep_off[m.cell] = true
	var spot: Variant = Secrets.lore_spot(Rng.new(Rng.offset(f.seed_value, LORE_SEED)), f, walk, hall, keep_off)
	if spot == null:
		print("floor: no wall for the writing")
		return
	f.lore = {"cell": spot.cell, "side": int(spot.side), "read": false}


## Whoever stirs in these cells: a monster like the floor's others, with a purse. The champion stays the last of the list.
static func _add_lurkers(rng: Rng, f, cells: Array, plan: Dictionary) -> void:
	var numbers: Dictionary = Content.table("npcs").lurkers
	var roster: Array = _kinds_here(plan)
	var champion = f.monsters.pop_back()
	for c: Vector2i in cells:
		var m = Monster.make(rng, roster_line(_one_of(roster, plan.get("biome", {}).get("weights", {}), rng), plan), c, plan.taken)
		m.lurking = true
		m.purse = rng.int_range(int(numbers.purse[0]), int(numbers.purse[1]))
		f.monsters.append(m)
	f.monsters.append(champion)


## Who asks, and what it asks for; what's fetched lies on this floor. Nobody asks when there is nothing to ask about. A thing
## the floor already has is asked for where it lies, and nothing is put down for it; only a floor with nothing lying about
## has its kind's gift placed, as it always did.
static func _finish_request(rng: Rng, f, walk: Dictionary, hall: Vector2i, plan: Dictionary, stirs: Dictionary) -> void:
	var draws = rng # what places what's fetched: the floor's own draws, or a lord's (rules/lords.gd)
	if f.quester.has("lord"): # a lord asks its own favour, on its own draws
		var lord: Dictionary = f.quester.lord
		f.quester.erase("lord")
		draws = Rng.new(Rng.offset(int(f.seed_value), LORD_SEED))
		if not Requests.fill_lord(draws, f, lord, plan):
			f.quester = {}
			return
	elif not Requests.fill(rng, f, plan):
		f.quester = {}
		return
	if f.quester.kind != "fetch":
		return
	if f.pickups.any(func(p): return str(p.item) == str(f.quester.want)):
		return # the ask is a thing already lying here: it is not put down a second time (requests.gd: want_for)
	var taken := stirs.duplicate()
	for m in f.monsters:
		taken[m.cell] = true
	var cell: Variant = Secrets.quiet_spot(draws, f, walk, hall, taken)
	if cell == null: # no quiet spot at all: the thing still gets a place that leaves the way through whole, so the favour can be finished
		cell = Secrets.place_lord(draws, f, walk, hall, taken)
	if cell == null:
		f.quester = {}
		return
	f.pickups.append({"cell": cell, "item": f.quester.want})


## Gives the floor its grid, start and size, and returns where its hall is.
static func _lay_out(f, rng: Rng, biome: Dictionary) -> Vector2i:
	if biome.is_empty():
		return _use(f, GENERATORS.halls.carve(rng, SIZE, {"shortcuts": SHORTCUT_TRIES}))
	var size := int(biome.size)
	for i in CARVE_TRIES:
		var hall := _use(f, GENERATORS[biome.generator].carve(rng, size, biome.params))
		if _will_do(f, hall, biome):
			if i > 0:
				print("floor: %s took %d tries" % [biome.id, i + 1])
			return hall
	push_warning("floor: %s made nothing usable in %d tries; plain halls instead" % [biome.id, CARVE_TRIES])
	return _use(f, GENERATORS.halls.carve(rng, size | 1, {"shortcuts": SHORTCUT_TRIES}))


static func _use(f, layout: Dictionary) -> Vector2i:
	f.grid = layout.grid
	f.size = layout.grid.size()
	f.start = layout.start
	return layout.hall


## All the floor in one piece, enough of it, and the stairs a good walk from the start.
static func _will_do(f, hall: Vector2i, biome: Dictionary) -> bool:
	if not f.is_open(f.start) or not f.is_open(hall):
		return false
	var open := 0
	for row in f.grid:
		open += row.count(1)
	var walk := _walk_from(f, f.start, hall)
	return walk.order.size() == open and float(open) / (f.size * f.size) >= float(biome.params.get("min_open", 0.0)) and walk.dist[walk.farthest] >= f.size


## Breadth-first from `from`: `order` is the cells in discovery order, `dist` the steps to each, `farthest` the
## farthest cell outside the hall (where the stairs go).
static func _walk_from(f, from: Vector2i, hall: Vector2i) -> Dictionary:
	var dist := {from: 0}
	var order: Array = [from]
	var farthest := from
	var head := 0
	while head < order.size():
		var cur: Vector2i = order[head]
		head += 1
		for d in FloorMap.DIRS:
			var next: Vector2i = cur + d
			if f.is_open(next) and not dist.has(next):
				dist[next] = dist[cur] + 1
				order.append(next)
				if not Grid.in_hall(next, hall) and dist[next] > dist[farthest]:
					farthest = next
	return {"dist": dist, "order": order, "farthest": farthest}


## Roster monsters spread out nearest first, evenly through the candidate cells; the champion stands on the stairs, or in the
## hall when the plan keeps it there (no `boss_at_exit`).
static func _place_monsters(rng: Rng, walk: Dictionary, hall: Vector2i, plan: Dictionary, reserved: Dictionary) -> Array:
	var candidates := []
	for i in walk.order.size():
		var c: Vector2i = walk.order[i]
		var d: int = walk.dist[c]
		if d >= MIN_MONSTER_DISTANCE and not Grid.in_hall(c, hall) and c != walk.farthest and not reserved.has(c):
			candidates.append({"cell": c, "dist": d, "order": i})
	candidates.sort_custom(func(a, b): return a.dist < b.dist or (a.dist == b.dist and a.order < b.order))
	var monsters := []
	var used: Array = []
	var roster: Array = _roster_for(_kinds_here(plan), plan, rng)
	for i in roster.size():
		var target := floori(float(i + 1) / (roster.size() + 1) * candidates.size())
		var spot: Vector2i = candidates[target % candidates.size()].cell
		for j in candidates.size():
			var c: Vector2i = candidates[(target + j) % candidates.size()].cell
			if used.all(func(u): return absi(u.x - c.x) + absi(u.y - c.y) > MONSTER_SPACING):
				spot = c
				break
		used.append(spot)
		monsters.append(Monster.make(rng, roster_line(roster[i], plan), spot, plan.taken))
	var post: Vector2i = walk.farthest if plan.get("boss_at_exit", false) else hall
	monsters.append(Monster.make(rng, champion_line(plan), post))
	return monsters


## The roster line of the champion of the plan's floor: the Hoard's, with its floor's name and health, fighting in every attack
## of its floor's kinds: their signatures, then its own (`also`), then their trumps, the fourth of each kind's attacks
## (docs/ATTACKS.md), one a turn.
static func champion_line(plan: Dictionary) -> Dictionary:
	var boss: Dictionary = Content.table("encounter").boss
	var champion: Dictionary = plan.get("champion", boss)
	var depth := int(plan.get("depth", 1))
	var genres: Array = Kinds.genres_at(depth)
	if genres.is_empty():
		genres = boss.genres
	genres = genres + champion.get("also", []) # attacks that are this champion's alone, after its floor's
	genres = genres + Kinds.trumps_at(depth).filter(func(g): return DodgeRun.MINI_GAMES.has(g)) # its floor's kinds' worst, last
	return {"species": boss.species, "genre": genres[0], "genres": genres, "hp": champion.hp, "name": champion.name, "boss": true}


## The roster lines that live on this floor: its depth's five kinds (rules/kinds.gd), or down a warren every kind of that clan met so
## far, the floor's own first.
static func _kinds_here(plan: Dictionary) -> Array:
	var depth := int(plan.get("depth", 1))
	var only := str(plan.get("only_species", ""))
	var out: Array = Kinds.of_species(only, depth) if only != "" else Kinds.at_depth(depth)
	if out.is_empty():
		push_error("floor: no kinds of monster for depth %d%s" % [depth, " (%s)" % only if only != "" else ""])
		out = Content.table("encounter").roster
	return out


## Who lives on this floor: one of each of its kinds, more on a bigger floor (the biome says of which clans), or fewer down a quiet
## way. A warren's roster is already all one clan.
static func _roster_for(roster: Array, plan: Dictionary, rng: Rng) -> Array:
	var out := roster
	if str(plan.get("only_species", "")) != "": # as many as a floor has kinds, round the clan's
		out = range(Kinds.at_depth(int(plan.get("depth", 1))).size()).map(func(i): return roster[i % roster.size()])
	var biome: Dictionary = plan.get("biome", {})
	if not biome.is_empty():
		out = out.duplicate()
		for _i in maxi(0, (int(biome.size) - SIZE) / EXTRA_MONSTER_CELLS):
			out.append(_one_of(roster, biome.get("weights", {}), rng))
	if int(plan.get("count", -1)) > 0:
		var scale := float(biome.get("size", SIZE)) / SIZE
		out = out.slice(0, ceili(int(plan.count) * scale))
	return out


## A roster line, the biome's favourites more often.
static func _one_of(roster: Array, weights: Dictionary, rng: Rng) -> Dictionary:
	var total := 0.0
	for e in roster:
		total += float(weights.get(e.species, 1))
	var roll := rng.real() * total
	for e in roster:
		roll -= float(weights.get(e.species, 1))
		if roll < 0.0:
			return e
	return roster[-1]


## A roster line with the floor's toughness.
static func roster_line(entry: Dictionary, plan: Dictionary) -> Dictionary:
	var out := entry.duplicate()
	out.hp = roundi(float(entry.hp) * float(plan.get("hp_scale", 1.0)))
	return out
