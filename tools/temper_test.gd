extends "res://tools/test_base.gd"

const Envoys = preload("res://src/rules/envoys.gd")
const FloorMap = preload("res://src/rules/floor_map.gd")
const Flow = preload("res://src/game/flow.gd")
const LocalMind = preload("res://src/mind/local_mind.gd")
const Monster = preload("res://src/rules/monster.gd")
const Rng = preload("res://src/utils/rng.gd")
const Roaming = preload("res://src/rules/roaming.gd")
const State = preload("res://src/game/state.gd")
const Tempers = preload("res://src/rules/tempers.gd")

func _name() -> String:
	return "temper_test"

func _run() -> void:
	await _refused()
	await _wrong()
	_past_the_asker()
	_dragons()
	_finish()

## A cell of the floor nobody and nothing is on, for someone to ask from.
func _spot(s) -> Vector2i:
	var f = s.floor_map
	var taken: Dictionary = f.reserved()
	for y in f.grid.size():
		for x in f.grid[y].size():
			var c := Vector2i(x, y)
			if f.is_open(c) and c != s.cell and c != f.stairs and not taken.has(c) and f.monster_at(c) == null:
				return c
	return s.cell

func _row(s, label: String) -> int:
	for i in s.menu.size():
		if str(s.menu[i].label) == label:
			return i
	return -1

func _refused() -> void:
	var t := Tempers.table()
	var flow = Flow.new(Rng.new(7042), LocalMind.new())
	await flow.new_run(false)
	var s = flow.state
	var f = s.floor_map
	f.quester = {"cell": _spot(s), "species": "bandit", "name": "TESTER", "kind": "rid", "target": 0, "want": "", "taken": false}
	await flow.go("request")
	var no := _row(s, str(t.no))
	_check(no == 1 and s.menu.size() == 2, "a request that is new is taken or refused: it can't be put off")
	await flow.press(str(no + 1))
	_check(s.stage == "request" and str(s.lines[0].text) == Tempers.line("sure", "bandit") and str(s.menu[-1].label) == str(t.no_again) and not f.quester.is_empty(), "a first no and it asks if you are sure, the way its race does")
	var were: int = f.monsters.size()
	await flow.press(str(s.menu.size()))
	var m = s.foe
	_check(s.stage == "intro" and m != null and str(m.name) == "TESTER" and m.species == "bandit" and f.quester.is_empty(), "a second no and it is a fight with the one that asked")
	_check(f.monsters.size() == were + 1 and f.monsters.has(m) and f.monsters.back().boss, "it is one of the floor's monsters now, and the champion is still the last")
	_check(m != null and float(m.meters.anger) >= float(t.anger) and s.lines.any(func(l): return str(l.text) == Tempers.line("mad", "bandit")), "it starts angry, and says so first")
	var saved = State.from_dict(s.to_dict())
	_check(saved != null and saved.floor_map.quester.is_empty() and saved.floor_map.monsters.any(func(x): return str(x.name) == "TESTER"), "a save keeps it a monster")
	# thinking again at "are you sure?" takes the request, and a lord is never refused this way
	var again = Flow.new(Rng.new(7042), LocalMind.new())
	await again.new_run(false)
	var a = again.state
	a.floor_map.quester = {"cell": _spot(a), "species": "rock", "name": "TESTER", "kind": "rid", "target": 0, "want": "", "taken": false}
	await again.go("request", {"sure": true})
	await again.press("1")
	_check(a.stage == "explore" and a.floor_map.quester.get("taken", false) == true, "saying you will do it after all takes the request")
	a.floor_map.quester.taken = false
	a.floor_map.quester.title = "LORD OF TESTS"
	a.floor_map.quester.lord = "old_stone"
	await again.go("request")
	_check(_row(a, str(t.no)) == -1, "a lord's request has no NO")
	for race in ["slime", "bandit", "snake", "rock", "dragon"]:
		for what in ["sure", "mad", "wrong"]:
			_check(t[what].has(race) and str(t[what][race]) != str(t[what].other), "%s has its own line for %s" % [race, what])

func _wrong() -> void:
	var t := Tempers.table()
	var flow = Flow.new(Rng.new(7042), LocalMind.new())
	await flow.new_run(false)
	var s = flow.state
	var f = s.floor_map
	var who := {"cell": _spot(s), "clan": "coil", "name": "HISSER", "species": "snake"}
	f.envoys.append(who)
	var r: Dictionary = Envoys.request("coil_hiss")
	Envoys.take(s, "coil_hiss")
	await flow.go("envoy", {"who": who})
	await flow.go("envoy_say", {"who": who, "request": r})
	await flow.submit_text("qwrtp zxcv")
	_check(s.stage == "explore" and int(who.get("wrong", 0)) == 1 and f.envoys.has(who), "one wrong answer and it still waits")
	_check(s.lines.any(func(l): return str(l.text) == str(t.warn) % "HISSER"), "and you are told it is losing patience")
	var kept = FloorMap.from_dict(f.to_dict(), Monster)
	_check(kept.envoys.any(func(e): return str(e.name) == "HISSER" and int(e.get("wrong", 0)) == 1), "the floor's save keeps the count")
	await flow.go("envoy", {"who": who})
	await flow.go("envoy_say", {"who": who, "request": r})
	await flow.submit_text("qwrtp zxcv")
	_check(s.stage == "intro" and s.foe != null and str(s.foe.name) == "HISSER" and not f.envoys.any(func(e): return str(e.name) == "HISSER"), "a second wrong answer and it fights you")
	_check(s.lines.any(func(l): return str(l.text) == Tempers.line("wrong", "snake")), "saying so the way a snake does")
	# an asker with something new to ask can be refused to its face too
	var other = Flow.new(Rng.new(7042), LocalMind.new())
	await other.new_run(false)
	var o = other.state
	var asker := {"cell": _spot(o), "clan": "crew", "name": "ASKER", "species": "bandit"}
	o.floor_map.envoys.append(asker)
	await other.go("envoy", {"who": asker})
	var no := _row(o, str(t.no))
	if no >= 0: # it has something new to ask on this run
		_check(_row(o, str(Envoys.table().lines.not_now)) == -1, "an asker with a new request can't be put off: there is no NOT NOW")
		await other.press("cancel")
		_check(o.stage == "envoy" and str(o.lines[0].text) == Tempers.line("sure", "bandit"), "walking off from it is a no: it asks if you are sure")
		_check(_row(o, str(t.back)) >= 0 and _row(o, str(Envoys.table().lines.not_now)) == -1, "and there you take it back or refuse again")
		await other.press("cancel")
		_check(o.stage == "envoy" and _row(o, str(t.no)) >= 0, "walking off from that is hearing it again")
		no = _row(o, str(t.no))
		await other.press(str(no + 1))
		_check(o.stage == "envoy" and str(o.lines[0].text) == Tempers.line("sure", "bandit"), "and asks if you are sure")
		await other.press(str(_row(o, str(t.no_again)) + 1))
		_check(o.stage == "intro" and str(o.foe.name) == "ASKER" and not o.floor_map.envoys.any(func(e): return str(e.name) == "ASKER"), "and fights on the second NO")
	else:
		_check(_row(o, str(Envoys.table().lines.not_now)) >= 0 or _row(o, str(Envoys.table().lines.leave)) >= 0, "an asker with nothing new to ask has no NO, and can be left")

## A corridor with someone asking in the middle of it: a monster after you goes past them, and never stands where they do.
func _past_the_asker() -> void:
	var f = FloorMap.new()
	f.size = 9
	f.grid = [[0, 0, 0, 0, 0, 0, 0, 0, 0], [0, 1, 1, 1, 1, 1, 1, 1, 0], [0, 0, 0, 0, 0, 0, 0, 0, 0]]
	f.stairs = Vector2i(7, 1)
	f.start = Vector2i(6, 1)
	f.seed_value = 11
	var m = Monster.given({"species": "rock", "genre": "rhythm", "hp": 30}, Vector2i(1, 1), "ROLLER", [], {"friendliness": 0.0, "anger": 100.0, "fear": 0.0})
	f.monsters = [m]
	f.envoys = [{"cell": Vector2i(3, 1), "clan": "coil", "name": "HISSER", "species": "snake"}]
	var s = State.new()
	s.floor_map = f
	s.cell = Vector2i(6, 1)
	var field: Dictionary = Roaming._field(f, s.cell, Roaming._barred(f))
	_check(field.has(Vector2i(1, 1)) and int(field[Vector2i(1, 1)]) == 5, "a monster's way to you goes past someone asking in a corridor")
	Roaming.turn(s)
	_check(m.cell == Vector2i(2, 1), "it comes up to the one asking (%s)" % str(m.cell))
	Roaming.turn(s)
	_check(m.cell == Vector2i(4, 1), "and its next step is past them, never onto them (%s)" % str(m.cell))
	f.quester = {"cell": Vector2i(3, 1), "species": "rock", "name": "ASKS", "kind": "rid", "target": 0, "want": "", "taken": false}
	f.envoys = []
	m.cell = Vector2i(2, 1)
	Roaming.turn(s)
	_check(m.cell == Vector2i(4, 1), "the floor's own asker is gone past the same way")
	f.monsters.append(Monster.given({"species": "rock", "genre": "rhythm", "hp": 30}, Vector2i(4, 1), "BLOCKER", [], {"friendliness": 0.0, "anger": 0.0, "fear": 0.0}))
	m.cell = Vector2i(2, 1)
	f.monsters[1].cell = Vector2i(4, 1)
	f.monsters[1].hold = 5
	Roaming.turn(s)
	_check(m.cell == Vector2i(2, 1), "with somebody standing beyond them, it waits")

func _dragons() -> void:
	var taste: Dictionary = preload("res://src/rules/content.gd").table("taste").affinity
	var liked := 0.0
	var others := 0.0
	for intent in taste.dragon:
		liked += float(taste.dragon[intent])
	for race in ["slime", "bandit", "snake", "rock"]:
		var sum := 0.0
		for intent in taste[race]:
			sum += float(taste[race][intent])
		others = minf(others, sum) if race != "slime" else sum
	_check(liked < others - 4.0, "a dragon likes what you do far less than any other race (%.2f against %.2f at the least)" % [liked, others])
	var dragon: Dictionary = preload("res://src/rules/content.gd").species("dragon")
	for race in ["slime", "bandit", "snake", "rock"]:
		var sp: Dictionary = preload("res://src/rules/content.gd").species(race)
		_check(float(dragon.start.friendliness) < float(sp.start.friendliness) and float(dragon.joinThreshold) > float(sp.joinThreshold), "a dragon starts colder than a %s and takes more to win over" % race)
