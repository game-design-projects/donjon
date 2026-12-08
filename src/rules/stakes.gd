## The mini-games (#320): which one a fight's turn brings, and how much it asks. Every `every`th attack of a fight is a
## mini-game instead of the monster's own attack (data/minigames.json); the games themselves are in rules/minigames/, played
## in the dodge box by rules/dodge_run.gd.
##
## A mini-game has a level, 1 to 5, and the level is the sum of where you are and what you have done:
##   the floor      half a level a floor down
##   your hands     `state.mini_skill`: a mini-game played with no hit in it adds half a level to the next ones, one with
##                  hits takes some off, so the games settle where you are hit now and then (`learn`)
##   your deeds     a clan you have angered asks more of you, by how angry it is; so do halls gone cold; so does a monster
##                  you have made angry, and a frightened one asks less
##   the setting    EASY DODGE takes a level off (and slows the pace, as it does every dodge: rules/pace.gd)
## Kindness is paid another way: a clan that likes you plays for more, and each star is worth more than its usual 1 (`prize`).
## Why a level is what it is goes on the card that names the game, in words (`why`).
extends RefCounted

const Clans = preload("res://src/rules/clans.gd")
const Content = preload("res://src/rules/content.gd")
const Feelings = preload("res://src/rules/feelings.gd")
const Warmth = preload("res://src/rules/warmth.gd")

const LEVELS := 5
const PLAYED_MAX := 64 # how many of the games played a run remembers
const WHY_MAX := 3 # how many reasons a card has room for


static func table() -> Dictionary:
	return Content.table("minigames")


## Every mini-game's id, in the table's order.
static func ids() -> Array:
	return table().games.map(func(g): return str(g.id))


static func is_mini(genre: String) -> bool:
	return ids().has(genre)


## A game's line in the table: {id, from, tone, kind} (a monster's game has `monster` instead of `from`), or {}.
static func game(id: String) -> Dictionary:
	for g in table().games + table().get("monster_games", []):
		if g.id == id:
			return g
	return {}


## The monsters' own games (docs/MONSTER_GAMES.md): three for each kind, the second to fourth of its four attacks (data/kinds.json
## `attacks`). They are played like the mini-games (a level, a card, a first-time lesson, `learn`), but only by their monster,
## never picked for a mini-game's turn.
static func monster_ids() -> Array:
	return table().get("monster_games", []).map(func(g): return str(g.id))


static func is_monster_game(genre: String) -> bool:
	return monster_ids().has(genre)


## A mini-game or a monster's game: anything played for a level.
static func is_game(genre: String) -> bool:
	return is_mini(genre) or is_monster_game(genre)


## Whether `m`'s next attack is a mini-game: the second of every `every`.
static func turn(m) -> bool:
	var every := int(table().every)
	return every > 0 and m.turn % every == every - 1


## The mini-game this turn of `m`'s brings. The run plays the games it has played least first (so a run sees many of them),
## then the ones that fit how things stand with this monster and its clan: a game to play with a friend, a test from one
## that has a grudge. The same run, monster and turn pick the same game, and it never is the one played last.
static func pick(state, m) -> String:
	var depth: int = maxi(1, state.depth)
	var last: String = state.mini_played.back() if not state.mini_played.is_empty() else ""
	var pool: Array = table().games.filter(func(g): return int(g.from) <= depth and g.id != last)
	if pool.is_empty():
		return str(table().games[0].id)
	var wanted := tone(state, m)
	var best := ""
	var best_key := []
	for g in pool:
		var key := [state.mini_played.count(str(g.id)), 0 if wanted == "" or g.tone == wanted else 1, hash("%d %s %s %d" % [state.run_seed, g.id, m.name, m.turn])]
		if best == "" or key < best_key:
			best = str(g.id)
			best_key = key
	return best


## What kind of game this monster would rather bring: "play" (it likes you, or its clan does), "test" (it is angry, or its
## clan is), or "" for either.
static func tone(state, m) -> String:
	var mood := Feelings.mood(m)
	if mood == "angry" or Clans.hostility_of(state, m.species) != "":
		return "test"
	if mood == "friendly" or Clans.favour_of(state, m.species) != "":
		return "play"
	return ""


## What a mini-game is played for against `m` now: {level, why, prize, raw} and its card's (`card`). `why` is the log's words
## for everything that moved the level or the prize, the strongest first. (`_genre` is which game; the stakes are the same for all.)
static func level(state, m, easy: bool, _genre := "") -> Dictionary:
	var t: Dictionary = table()
	var k: Dictionary = t.level
	var depth: int = maxi(1, state.depth)
	var raw := 1.0 + float(k.per_floor) * (depth - 1)
	var why := []
	var skill: float = state.mini_skill
	raw += skill
	if skill >= 1.0:
		why.append(str(t.why.roll))
	elif skill <= -0.5:
		why.append(str(t.why.eased))
	if depth > 1:
		why.push_front(str(t.why.floor) % [depth, float(k.per_floor) * (depth - 1)])
	var clan := Clans.of(m.species)
	var hostile := Clans.hostility_of(state, m.species)
	if hostile != "":
		raw += float(k.hostile.get(hostile, 0.0))
		why.push_front(str(t.why.hostile) % [Clans.title(clan), hostile.to_upper()])
	var cold := float(k.cold.get(Warmth.level_id(Warmth.level(Warmth.of(state))), 0.0))
	if cold > 0.0:
		raw += cold
		why.append(str(t.why.cold))
	var mood := Feelings.mood(m)
	if k.mood.has(mood):
		raw += float(k.mood[mood])
		why.append(str(t.why[mood]))
	if easy:
		raw += float(k.easy)
		why.append(str(t.why.easy))
	var prize := int(t.prize.get(Clans.favour_of(state, m.species), 0))
	if prize > 0:
		why.push_front(str(t.why.prize) % [Clans.title(clan), 1 + prize])
	return card({"level": clampi(roundi(raw), 1, LEVELS), "why": why.slice(0, WHY_MAX), "prize": prize, "raw": raw})


## What a mini-game picked in the test room (rules/test_room.gd) is played for: the level the player chose, and that is the
## whole of why. No floor, hands, deeds or setting reach it, and nothing is learned from it (`learn` is not called), so a
## stand can be played again and again at the same level. `tutorial` is the first-time version (see `teach`), played at level 1.
static func chosen(level_picked: int, tutorial := false) -> Dictionary:
	var level_now: int = 1 if tutorial else clampi(level_picked, 1, LEVELS)
	return card({"level": level_now, "why": [], "prize": 0, "raw": float(level_now), "tutorial": tutorial})


## What every mini-game's stakes carry for its card (#341): it waits for a key (`watch`), takes none in its first `guard` ms, and
## grows into the box in `lead` ms once one sends it.
static func card(stakes: Dictionary) -> Dictionary:
	var c: Dictionary = table().card
	stakes.watch = true
	stakes.guard = float(c.guard_ms)
	stakes.lead = float(c.zoom_ms)
	return stakes


## The first time a player meets a mini-game: its card takes no key before its demo has played one whole round (DodgeRun
## `first_look`), and the game is level 1, slowed and with nothing that hurts, but looks and plays like any other go: nothing is
## shown over it (stages/dodge.gd). `stakes` is what the game was going to be played for; this is what it is instead. The pace
## the dodge runs at comes down to `table().teach.pace` at most.
static func teach(stakes: Dictionary) -> Dictionary:
	var out := stakes.duplicate()
	out.level = 1
	out.raw = 1.0
	out.prize = 0
	out.why = []
	out.tutorial = true
	return card(out)


## The id a game's tutorial is remembered by, in the same set as the first-time tips (game/coach.gd `seen`).
static func seen_id(genre: String) -> String:
	return "mini_" + genre


## A mini-game is over: `hits` landed in it, and `done` is whether what it asked was done (the run's `wins` reached its
## `needs`). Your hands are read from it, for the level of the ones to come, and the run remembers the game was played.
## Returns how far the skill moved.
static func learn(state, genre: String, hits: int, done: bool) -> float:
	var k: Dictionary = table().level.skill
	var by := 0.0
	if hits == 0:
		by = float(k.clean) if done else 0.0
	else:
		by = float(k.hit) if hits == 1 else float(k.hits)
	var was: float = state.mini_skill
	state.mini_skill = clampf(was + by, float(k.least), float(k.most))
	state.mini_played.append(genre)
	if state.mini_played.size() > PLAYED_MAX:
		state.mini_played = state.mini_played.slice(-PLAYED_MAX)
	return state.mini_skill - was
