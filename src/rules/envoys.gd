## The clans' requests (the feature clan-requests, the owner's design): every clan has a handful (data/envoys.json), and each
## one is asked by a clan member of its own, standing somewhere on a floor. The run's seed spreads them over the floors before
## the last (`schedule`), leaning each floor toward the clans at home in its biome, so a walk has its fights and a request
## every so often; one that was walked past, or that has to be finished at an asker, is asked again further down (`due`). A
## request is taken from its asker and kept for the run: some are done at an asker of that clan (bring it a friend, show it
## one, hand over gold, say something to it the mind has to judge), the others wherever they happen (say something to a
## dragon, a slime or a bandit, win a fight with heavy strikes only, kill five of something, walk a slime up to a dragon, make
## a meal of one). Each one done pays a little and pleases the clan; every one of a clan done opens its teleporter, offered
## at the next stairs, to the hall where its lord stands among its own (rules/clan_hall.gd).
##
## What a run has of them is `state.errands` (id -> {taken, done, n}), `state.gates` (the clans whose teleporter is open) and
## `state.lords_met` (the lords seen in their halls). Pure rules: the stages `envoy` and `envoy_say` do the talking, and
## view/quest_bar.gd shows what was taken (`board`).
extends RefCounted

const Clans = preload("res://src/rules/clans.gd")
const Content = preload("res://src/rules/content.gd")
const Floors = preload("res://src/rules/floors.gd")
const Rng = preload("res://src/utils/rng.gd")

const SEED := 500 # the askers' own draws (rules/floors.gd has 100 and 200, the practice floor 300, the test room and a lord 400)
const KINDS := ["ask_dragon", "tell", "bring", "company", "heavy_win", "say", "slay", "gold", "escort", "butcher"]
const SAID_AT := ["say"] # the kinds typed to the asker itself
const GIVEN_AT := ["bring", "gold", "company"] # the kinds handed over, or shown, at the asker
const AT_ASKER := ["say", "bring", "gold", "company"] # both: the kinds that need an asker of the clan to be finished
const TOLD := ["ask_dragon", "tell"] # the kinds said to somebody else, in a fight
const COUNTED := ["slay"] # the kinds with a count to show


static func table() -> Dictionary:
	return Content.table("envoys")


static func clans() -> Array:
	return table().clans.keys()


static func is_clan(clan: String) -> bool:
	return table().clans.has(clan)


## A clan's asker: {name, species, hall, lord_says, requests}.
static func entry(clan: String) -> Dictionary:
	return table().clans[clan]


## A clan's requests, each with its `clan` beside it.
static func requests_of(clan: String) -> Array:
	return entry(clan).requests.map(func(r): return _with_clan(r, clan))


## The request with this id (with its `clan`), or {}.
static func request(id: String) -> Dictionary:
	for clan in clans():
		for r in entry(clan).requests:
			if str(r.id) == id:
				return _with_clan(r, clan)
	return {}


static func _with_clan(r: Dictionary, clan: String) -> Dictionary:
	var out := r.duplicate()
	out.clan = clan
	return out


## Who asks a request: its own clan member, or the clan's asker where it names nobody.
static func asker_name(r: Dictionary) -> String:
	return str(r.get("who", entry(str(r.clan)).name))


## Whether a friend of this species is one a request means: `species` is one, or a list of them.
static func wants(r: Dictionary, species: String) -> bool:
	var wanted = r.get("species", "")
	return wanted.has(species) if wanted is Array else str(wanted) == species


## Every request of the run, floor by floor: [[ids of B1F], [of B2F], ...], over the floors before the last (a request first
## asked at the Last Door could not be done, and its teleporter would have no stairs to wait at). Each floor has its even
## share, and takes most from the clans at home in its biome (the biome's own weights, squared, against how many of the
## clan's requests are still to place and how many it has here already), so the Crew asks most in the Old Halls and still
## turns up elsewhere, as its bandits do.
static func schedule(run_seed: int) -> Array:
	var floors := maxi(1, int(Content.table("floors").run_floors) - 1)
	var rng := Rng.new(Rng.offset(run_seed, SEED))
	var left := {}
	var total := 0
	for clan in clans():
		var ids: Array = entry(clan).requests.map(func(r): return str(r.id))
		rng.shuffle(ids)
		left[clan] = ids
		total += ids.size()
	var out := []
	for depth in range(1, floors + 1):
		var weights: Dictionary = Floors.biome(run_seed, depth).get("weights", {})
		var here := []
		var placed := {}
		for _i in ceili(float(total) / (floors - depth + 1)):
			var best := ""
			var best_score := 0.0
			for clan in clans():
				var w := float(weights.get(str(entry(clan).species), 1.0))
				var score: float = w * w * left[clan].size() / (1.0 + int(placed.get(clan, 0)))
				if score > best_score:
					best = clan
					best_score = score
			if best == "":
				break
			here.append(left[best].pop_front())
			placed[best] = int(placed.get(best, 0)) + 1
			total -= 1
		out.append(here)
	return out


## The requests whose askers stand on floor `depth` of this run, as it stands: the floor's own share, and behind them the ones
## of the floors above that are still to be had: never taken, or taken and only an asker can finish them. No more than
## `per_floor_most`, and none that is done.
static func due(s, depth: int) -> Array:
	var plan := schedule(int(s.run_seed))
	var out := []
	var most := int(table().per_floor_most)
	var own: Array = plan[depth - 1] if depth >= 1 and depth <= plan.size() else []
	var above := []
	for d in mini(depth - 1, plan.size()):
		above.append_array(plan[d])
	for id in own + above:
		if out.size() >= most:
			break
		var r := request(str(id))
		if is_done(s, str(id)) or (is_taken(s, str(id)) and str(r.kind) not in AT_ASKER):
			continue
		out.append(str(id))
	return out


## An asker as a floor holds it: {cell, clan, name, species}. This one asks for its clan: everything of the clan's still to do.
static func figure(clan: String, cell: Vector2i) -> Dictionary:
	return {"cell": cell, "clan": clan, "name": str(entry(clan).name), "species": str(entry(clan).species)}


## The clan member who asks request `id`, as a floor holds it: {cell, clan, name, species, request}.
static func asker(id: String, cell: Vector2i) -> Dictionary:
	var r := request(id)
	return {"cell": cell, "clan": str(r.clan), "name": asker_name(r), "species": str(entry(str(r.clan)).species), "request": id}


## What an asker has to say to you, as the run stands: its own request while that is to do, and the clan's others that you took
## and only an asker can finish (you may be three floors from the one who asked). An asker with no request of its own (an old
## save's, or one made by `figure`) asks everything of its clan's that is still to do.
static func asked_by(s, who: Dictionary) -> Array:
	var clan := str(who.clan)
	var own := str(who.get("request", ""))
	if own == "":
		return open_for(s, clan)
	return open_for(s, clan).filter(func(r): return str(r.id) == own or (is_taken(s, str(r.id)) and str(r.kind) in AT_ASKER))


# ---------------------------------------------------------------- what the run has of them

static func _log(s, id: String) -> Dictionary:
	if not s.errands.has(id):
		s.errands[id] = {"taken": false, "done": false, "n": 0}
	return s.errands[id]


static func is_taken(s, id: String) -> bool:
	return bool(s.errands.get(id, {}).get("taken", false))


static func is_done(s, id: String) -> bool:
	return bool(s.errands.get(id, {}).get("done", false))


## How far along a counted request is.
static func count(s, id: String) -> int:
	return int(s.errands.get(id, {}).get("n", 0))


## How many of a clan's requests are done.
static func done_for(s, clan: String) -> int:
	return requests_of(clan).filter(func(r): return is_done(s, str(r.id))).size()


## A clan's requests that are still to do.
static func open_for(s, clan: String) -> Array:
	return requests_of(clan).filter(func(r): return not is_done(s, str(r.id)))


## You said you would.
static func take(s, id: String) -> void:
	_log(s, id).taken = true
	print("envoys: %s taken" % id)


## The friend a request wants (bring, company, escort, butcher), if one walks with you: the first of its species. Or null.
static func friend_for(s, r: Dictionary):
	for a in s.allies:
		if wants(r, str(a.species)):
			return a
	return null


## How a request stands: "done", "new" (not taken), "ready" (it can be finished at the asker now: the friend is with you, the
## gold is in your purse, or it only wants words), or "waiting".
static func status(s, r: Dictionary) -> String:
	var id := str(r.id)
	if is_done(s, id):
		return "done"
	if str(r.kind) == "company" and friend_for(s, r) != null:
		return "ready" # the friend is with you already: nothing to go away and do
	if not is_taken(s, id):
		return "new"
	match str(r.kind):
		"bring", "company":
			return "ready" if friend_for(s, r) != null else "waiting"
		"gold":
			return "ready" if s.gold >= int(r.count) else "waiting"
		"say":
			return "ready"
	return "waiting"


## What the asker says about a request as it stands.
static func speak(s, r: Dictionary) -> String:
	match status(s, r):
		"new":
			return str(r.ask)
		"ready":
			var friend = friend_for(s, r)
			var words := str(r.get("ready", r.wait))
			return words % spoken(friend.name) if friend != null and words.contains("%s") else words
		"done":
			return str(r.done)
	var wait := str(r.wait)
	return wait % [count(s, str(r.id)), int(r.count)] if str(r.kind) == "slay" and wait.contains("%d") else wait


## A NAME as it is said out loud: Name. The stages have it too (a friend handed over is named in the asker's line), so it is
## not private to this file.
static func spoken(a_name: String) -> String:
	return a_name.left(1) + a_name.substr(1).to_lower()


## Whether a game played with the fight menu as it stands can do this request at all. Every kind can now: a heavy_win is done
## by a fight won with HEAVY strikes only or by one ended with no strike at all (#288), so a menu with no HEAVY in it (the
## feature `heavy-strike` off, or the `skill-combat` experiment) and a player who never strikes can both do it. Kept so a kind
## added later that some menu can't do has the one place to say so: an asker that keeps asking for what you cannot give holds
## its teleporter shut for good.
static func can_do(_r: Dictionary, _heavy: bool) -> bool:
	return true


## What the menu says a request wants: a heavy_win asked where the menu has no HEAVY says only its peaceful half.
static func sub(r: Dictionary, heavy: bool) -> String:
	if not heavy and r.has("sub_still"):
		return str(r.sub_still)
	return str(r.sub)


## How many requests a clan has: all of them done open its teleporter.
static func needed(clan: String) -> int:
	return entry(clan).requests.size()


## A request is done: it pays, its clan hears, and the last one done for a clan opens its teleporter. Returns {gold, healed,
## opened}: `opened` is the clan whose way is now open, or "". {} when it was done already.
static func finish(s, id: String) -> Dictionary:
	var r := request(id)
	if r.is_empty() or is_done(s, id):
		return {}
	var log := _log(s, id)
	log.taken = true
	log.done = true
	var pays: Dictionary = table().pays
	var before: int = s.hp
	s.gold += int(pays.gold)
	s.hp = mini(s.max_hp, s.hp + int(pays.heal))
	Clans.favour(s, str(entry(r.clan).species), float(pays.standing))
	var opened := ""
	if done_for(s, r.clan) >= needed(r.clan) and not s.gates.has(r.clan) and not s.lords_met.has(r.clan):
		s.gates.append(r.clan)
		opened = r.clan
	print("envoys: %s done: %d gold, %d health%s" % [id, int(pays.gold), s.hp - before, ", and %s's teleporter is open" % opened if opened != "" else ""])
	return {"gold": int(pays.gold), "healed": s.hp - before, "opened": opened}


# ---------------------------------------------------------------- what happens away from the asker

## A monster was killed: the taken requests that count its kind count it. Returns the ids this finishes (to be `finish`ed).
static func slain(s, m) -> Array:
	var out := []
	for clan in clans():
		for r in entry(clan).requests:
			var id := str(r.id)
			if str(r.kind) != "slay" or str(r.species) != str(m.species) or not is_taken(s, id) or is_done(s, id):
				continue
			var log := _log(s, id)
			log.n = int(log.n) + 1
			print("envoys: %s, %d of %d" % [id, log.n, int(r.count)])
			if int(log.n) >= int(r.count):
				out.append(id)
	return out


## A fight ended (`how`: "slain" or "spared"): the taken heavy_win requests are done if no strike of yours in it was a light
## one, and either it fell to heavy strikes (one landed at least) or it was spared or won over (#288: a player who never
## strikes can do it too, the stillness a rock respects).
static func fight_ended(s, m, how: String) -> Array:
	var out := []
	var heavy := int(m.strikes.get("heavy", 0))
	if int(m.strikes.get("light", 0)) > 0 or (how == "slain" and heavy <= 0) or how not in ["slain", "spared"]:
		return out
	for clan in clans():
		for r in entry(clan).requests:
			if str(r.kind) == "heavy_win" and is_taken(s, str(r.id)) and not is_done(s, str(r.id)):
				out.append(str(r.id))
	return out


## The taken request that wants something said to this monster in a fight (ask_dragon to a dragon, tell to one of its
## `species`), or {}.
static func to_ask(s, m) -> Dictionary:
	for clan in clans():
		for r in entry(clan).requests:
			if str(r.kind) not in TOLD or not is_taken(s, str(r.id)) or is_done(s, str(r.id)):
				continue
			if str(m.species) == ("dragon" if str(r.kind) == "ask_dragon" else str(r.get("species", ""))):
				return _with_clan(r, clan)
	return {}


## You meet `m` with your friends behind you: the taken escort request it finishes, as {request, friend}, or {}. The friend is
## the one that does not come back.
static func to_escort(s, m) -> Dictionary:
	for clan in clans():
		for r in entry(clan).requests:
			if str(r.kind) != "escort" or str(r.get("to", "")) != str(m.species) or not is_taken(s, str(r.id)) or is_done(s, str(r.id)):
				continue
			var friend = friend_for(s, r)
			if friend != null:
				return {"request": _with_clan(r, clan), "friend": friend}
	return {}


## A friend of `species` was made a meal of: the taken butcher requests that asked for it. Returns their ids (to be `finish`ed).
static func butchered(s, species: String) -> Array:
	var out := []
	for clan in clans():
		for r in entry(clan).requests:
			if str(r.kind) == "butcher" and wants(r, species) and is_taken(s, str(r.id)) and not is_done(s, str(r.id)):
				out.append(str(r.id))
	return out


## A lord's test (`test` of its clan): the questions it asks once its piece is said, each {ask, sounds, fail, pass, hint?}. Every
## one has to be answered well enough before it pays; a wrong answer may be tried again for as long as it takes.
static func lord_test(clan: String) -> Array:
	return entry(clan).get("test", [])


## What a lord says to a wrong answer: its `fail`, and from the `hint_after`th wrong answer on its `hint` too, when it has one.
static func test_fail(q: Dictionary, fails: int) -> String:
	if q.has("hint") and fails >= int(table().hall.hint_after):
		return "%s %s" % [str(q.fail), str(q.hint)]
	return str(q.fail)


## Whether what the mind made of the words (0..1, Mind.sounds_like) is enough.
static func passes(score: float) -> bool:
	return score >= float(table().pass_at)


# ---------------------------------------------------------------- the quest bar

## What the quest bar shows (view/quest_bar.gd): a row for every clan you took something from or did something for, {clan,
## title, done, of, open: its teleporter is open, quests: [{id, label, tally}]}, its requests taken and still to do under it
## (`tally` is "2/5" for a counted one, else ""). Clans in the data's order, requests in theirs. [] with nothing taken.
static func board(s) -> Array:
	var out := []
	for clan in clans():
		var quests := []
		var touched := false
		for r in entry(clan).requests:
			var id := str(r.id)
			touched = touched or is_taken(s, id) or is_done(s, id)
			if is_taken(s, id) and not is_done(s, id):
				quests.append({"id": id, "label": str(r.label), "tally": str(table().bar.tally) % [count(s, id), int(r.count)] if str(r.kind) in COUNTED else ""})
		if touched:
			out.append({"clan": clan, "title": Clans.title(clan).to_upper(), "done": done_for(s, clan), "of": needed(clan), "open": s.gates.has(clan), "quests": quests})
	return out


# ---------------------------------------------------------------- the teleporter and the hall

## The clans whose teleporter is open, to be offered at the stairs.
static func ways(s) -> Array:
	return s.gates.filter(func(clan): return is_clan(str(clan)))


## The stairs' line for a clan's teleporter: {label, sub, hall}.
static func way(clan: String) -> Dictionary:
	var lines: Dictionary = table().lines
	var hall := str(entry(clan).hall.name)
	return {"label": str(lines.way_label) % Clans.title(clan).to_upper(), "sub": str(lines.way_sub) % hall, "hall": clan}


## The lord was heard out in its hall: it pays, its clan stands with you, and the run remembers. Returns {gold, healed}.
static func meet_lord(s, clan: String) -> Dictionary:
	if s.lords_met.has(clan):
		return {}
	s.lords_met.append(clan)
	var pays: Dictionary = table().hall.pays
	var before: int = s.hp
	s.gold += int(pays.gold)
	s.hp = mini(s.max_hp, s.hp + int(pays.heal))
	Clans.favour(s, str(entry(clan).species), float(pays.standing))
	print("envoys: the lord of %s was heard out: %d gold, %d health" % [clan, int(pays.gold), s.hp - before])
	return {"gold": int(pays.gold), "healed": s.hp - before}


# ---------------------------------------------------------------- saves

## What a save may hold as `errands`: the known ids only, each {taken, done, n}. Anything else is dropped.
static func from_saved(saved) -> Dictionary:
	var out := {}
	if not saved is Dictionary:
		return out
	for id in saved:
		var entry_saved = saved[id]
		if request(str(id)).is_empty() or not entry_saved is Dictionary:
			continue
		var n = entry_saved.get("n", 0)
		out[str(id)] = {"taken": entry_saved.get("taken") == true, "done": entry_saved.get("done") == true, "n": clampi(int(n) if (n is float or n is int) else 0, 0, 999)}
	return out
