## A clan's asker (rules/envoys.gd): what it wants of you, a line for its request (and for the clan's others you took that
## only an asker can finish), and the handing over of the ones that are done at it. In a clan's hall the one you walk into is its lord, which says its piece a line at a time and
## then pays. Nothing here takes a turn. An asker you say NO to asks if you are sure, and a second NO is a fight (rules/tempers.gd).
extends "res://src/game/stages/list_stage.gd"

const Clans = preload("res://src/rules/clans.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Tempers = preload("res://src/rules/tempers.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")
const State = preload("res://src/game/state.gd")

var _who := {} # the asker or the lord, as the floor holds it
var _asked := "" # "new" while it waits on a yes or no to something it just asked, "sure" while it asks if you mean your no
var _rows: Array = [] # what each line of the menu does: {do: "take" | "give" | "say" | "next" | "leave", request}
var _page := 0 # how far into its piece a lord is
var _answered := {} # what envoy_say brings back from a lord's question: {passed, lines}
var _tests := {} # "run seed|clan" -> {heard, passed, fails}: how far a lord's test has got (not saved: a lord met again starts over)


func enter(flow, args: Dictionary) -> void:
	var s = flow.state
	if args.has("who"):
		_who = args.who
		_page = int(args.get("page", 0))
	_answered = args.get("answered", {})
	_asked = ""
	s.hint = "ENTER CHOOSE · X LEAVE"
	if _who.get("lord", false):
		_lord(flow)
		return
	var t := Envoys.table()
	var clan := str(_who.clan)
	if args.get("sure", false): # you said no: it asks once whether you mean it
		var words := Tempers.line("sure", str(_who.species))
		flow.event("shout", {"text": words, "species": str(_who.species), "boss": false})
		s.say([State.speech(str(_who.name), words)])
		_rows = []
		s.menu = []
		_add(s, str(Tempers.table().back), str(Tempers.table().back_sub), "back", {})
		_add(s, str(Tempers.table().no_again), str(Tempers.table().no_again_sub), "no_again", {})
		_asked = "sure"
		s.hint = "ENTER CHOOSE"
		return
	var heavy: bool = flow.feature("heavy-strike") and not flow.feature("skill-combat") # the menu's HEAVY (stages/menu.gd)
	var open := Envoys.asked_by(s, _who).filter(func(r): return Envoys.can_do(r, heavy))
	var said := []
	_rows = []
	s.menu = []
	for r in open:
		var words := Envoys.speak(s, r)
		said.append(State.speech(str(_who.name), words))
		var now := Envoys.status(s, r)
		if now == "new":
			_add(s, str(r.label), Envoys.sub(r, heavy), "take", r)
		elif now == "ready" and str(r.kind) in Envoys.SAID_AT:
			_add(s, str(r.label), Envoys.sub(r, heavy), "say", r)
		elif now == "ready":
			var friend = Envoys.friend_for(s, r)
			var label := str(r.give) % (friend.name if friend != null else int(r.get("count", 0)))
			_add(s, label, str(t.lines.pay_sub) % [int(t.pays.gold), int(t.pays.heal)], "give", r)
		else:
			_add(s, str(r.label), Envoys.sub(r, heavy), "leave", r)
	if open.is_empty():
		said.append(State.sys_line(str(t.lines.nothing_left) % str(_who.name)))
		if s.gates.has(clan):
			said.append(State.sys_line(str(t.lines.open_line)))
	if not said.is_empty() and said[0].kind == "say":
		flow.event("shout", {"text": said[0].text, "species": str(_who.species), "boss": false})
	s.say(said)
	if _rows.any(func(row): return str(row.do) == "take"): # it has just asked for something: you take it or refuse it to its face. There is no putting it off
		_add(s, str(Tempers.table().no), str(Tempers.table().no_sub), "no", {})
		_asked = "new"
		s.hint = "ENTER CHOOSE"
	else:
		_add(s, str(t.lines.leave if open.is_empty() else t.lines.not_now), str(t.lines.not_now_sub), "leave", {})
	print("envoy: %s of %s, %d to do" % [_who.name, clan, open.size()])


func _add(s, label: String, sub: String, what: String, r: Dictionary) -> void:
	s.menu.append({"label": label, "sub": sub})
	_rows.append({"do": what, "request": r})


func pick(flow, index: int) -> void:
	var s = flow.state
	var row: Dictionary = _rows[index]
	var r: Dictionary = row.request
	match str(row.do):
		"take":
			Envoys.take(s, str(r.id))
			flow.event("sound", {"name": "good"})
			if str(r.kind) in Envoys.SAID_AT:
				await flow.go("envoy_say", {"who": _who, "request": r})
			elif Envoys.status(s, r) == "ready":
				await flow.go("envoy", {"who": _who}) # the friend or the gold is here already: the line to hand it over
			else:
				await flow.go("explore", {"lines": [State.sys_line(str(r.sub) + ".")]})
		"say":
			await flow.go("envoy_say", {"who": _who, "request": r})
		"give":
			await _give(flow, r)
		"next":
			await flow.go("envoy", {"who": _who, "page": _page + 1})
		"celebrate":
			await flow.go("end", {"clan": str(_who.clan)})
		"test":
			await flow.go("envoy_say", {"who": _who, "test": r, "fails": int(_progress(s).fails)})
		"no":
			await flow.go("envoy", {"who": _who, "sure": true})
		"no_again":
			await turns_on_you(flow, _who, "mad")
		"back":
			await flow.go("envoy", {"who": _who})
		_:
			await _walk_off(flow)


## X: walking off. From one that has just asked you something it is a no (it asks if you are sure), and from that question
## it is going back to hear it again: there is no leaving without an answer.
func cancel(flow) -> void:
	match _asked:
		"new":
			await flow.go("envoy", {"who": _who, "sure": true})
		"sure":
			await flow.go("envoy", {"who": _who})
		_:
			await _walk_off(flow)


func _walk_off(flow) -> void:
	if _who.get("lord", false):
		await flow.go("explore", {"lines": []})
		return
	await flow.go("explore", {"lines": [State.sys_line(str(Envoys.table().lines.farewell) % str(_who.name))]})


## The one asking has had enough (rules/tempers.gd): it says so the way its race does, and it is a fight. `what` is the line it
## says: "mad" for a request refused twice, "wrong" for one wrong answer too many.
static func turns_on_you(flow, who: Dictionary, what: String) -> void:
	var words := Tempers.line(what, str(who.species))
	var m = Tempers.turn(flow.state.floor_map, who)
	flow.event("sound", {"name": "bad"})
	flow.event("shout", {"text": words, "species": m.species, "boss": false})
	print("temper: %s has had enough (%s) and fights" % [m.name, what])
	await flow.go("intro", {"foe": m, "before": [State.speech(m.name, words)]})


## A friend or the gold is handed over, and the request is done.
func _give(flow, r: Dictionary) -> void:
	var s = flow.state
	var lines := []
	var done_words := str(r.done)
	if str(r.kind) == "company": # the friend is only shown: it stays
		if Envoys.friend_for(s, r) == null:
			await _walk_off(flow)
			return
		print("envoy: %s is shown to %s" % [Envoys.friend_for(s, r).name, _who.name])
	elif str(r.kind) == "bring":
		var friend = Envoys.friend_for(s, r)
		if friend == null:
			await _walk_off(flow)
			return
		if done_words.contains("%s"):
			done_words = done_words % Envoys.spoken(friend.name)
		s.allies.erase(friend)
		flow.event("ally_left", {"species": friend.species})
		var gone := str(Envoys.table().lines[str(r.gone)])
		lines.append(State.sys_line(gone % ([friend.name, str(_who.name)] if gone.count("%s") == 2 else [friend.name])))
		print("envoy: %s is handed over" % friend.name)
	elif str(r.kind) == "gold":
		s.gold -= int(r.count)
		print("envoy: %d gold handed over" % int(r.count))
	lines.push_front(State.speech(str(_who.name), done_words))
	await finished(flow, r, lines)


## A request is done, here or anywhere: it pays, the picture says so, and the log carries `lines` and what it opened. Goes back
## to the walk when it was done at the asker (`to_walk`); a fight's end carries the lines itself.
static func finished(flow, r: Dictionary, lines: Array, to_walk := true) -> Array:
	var s = flow.state
	var t := Envoys.table()
	var got := Envoys.finish(s, str(r.id))
	if got.is_empty():
		return lines
	var clan_name := Clans.title(str(r.clan))
	flow.event("sound", {"name": "good"})
	var paid := str(t.lines.done_line) % [int(got.gold), int(got.healed), clan_name]
	if not flow.banner_up():
		flow.announce(str(t.lines.done_title), paid)
	else:
		lines.append(State.sys_line(paid))
	if str(got.opened) != "":
		lines.append(State.sys_line("%s. %s" % [str(t.lines.open_title) % clan_name.to_upper(), str(t.lines.open_line)]))
	if to_walk:
		await flow.go("explore", {"lines": lines})
	return lines


# ---------------------------------------------------------------- the lord, in its hall

func _lord(flow) -> void:
	var s = flow.state
	var t := Envoys.table()
	var clan := str(_who.clan)
	var piece: Array = Envoys.entry(clan).lord_says
	var test: Array = Envoys.lord_test(clan)
	var at := _progress(s)
	_rows = []
	s.menu = []
	if s.lords_met.has(clan) and _page == 0:
		s.say([State.sys_line(str(t.hall.again) % str(_who.name))])
		_celebrate(s, clan, test)
		_add(s, str(t.lines.leave), str(t.lines.not_now_sub), "leave", {})
		return
	var said: Array = _answered.get("lines", [])
	var wrong := false
	if _answered.has("passed"): # back from a question (stages/envoy_say.gd)
		if _answered.passed:
			at.passed += 1
			at.fails = 0
			if int(at.passed) < test.size():
				said = said.slice(1) # the lord's answer and its next question are what the log has room for
		else:
			at.fails += 1
			wrong = true
	_answered = {}
	if at.heard and _page < piece.size(): # met again with its test not passed: its piece is not said twice
		_page = piece.size()
	if _page < piece.size():
		if _page == 0:
			said.append(State.sys_line("%s, %s." % [_who.name, _who.title]))
		var words := str(piece[_page])
		said.append(State.speech(str(_who.name), words))
		flow.event("shout", {"text": words, "species": str(_who.species), "boss": false})
		if _page < piece.size() - 1 or not test.is_empty(): # more of its piece, or its test, is still to come
			s.say(said)
			_add(s, str(t.hall.hear), str(t.hall.hear_sub), "next", {})
			_add(s, str(t.lines.not_now), str(t.lines.not_now_sub), "leave", {})
			return
	at.heard = true
	if int(at.passed) < test.size(): # its piece is said: now it asks, and it pays once every answer is one it wanted
		var q: Dictionary = test[int(at.passed)]
		if not wrong: # a wrong answer leaves what you said and what it said to that: the question is the one just asked
			said.append(State.speech(str(_who.name), str(q.ask)))
			flow.event("shout", {"text": str(q.ask), "species": str(_who.species), "boss": false})
		s.say(said)
		_add(s, str(t.hall.answer), str(t.hall.answer_sub), "test", q)
		_add(s, str(t.lines.not_now), str(t.lines.not_now_sub), "leave", {})
		return
	var got := Envoys.meet_lord(s, clan) # its piece is said and its test passed: it pays, and the clan stands with you
	if not got.is_empty():
		flow.event("sound", {"name": "good"})
		flow.announce(str(t.hall.met_title) % str(_who.name), str(t.hall.met_line) % [int(got.gold), int(got.healed), Clans.title(clan)])
		if not test.is_empty() and Trinkets.known(clan) and not s.testing: # its test passed: its clan's trinket, yours on every run from here
			var lines: Dictionary = Trinkets.table().lines
			if flow.trinkets.has(clan):
				said.append(State.sys_line(str(lines.kept) % Trinkets.name_of(clan)))
			elif flow.trinkets_grey.has(clan):
				said = said.slice(-1) + [State.sys_line(str(lines.mended) % [_who.name, Trinkets.name_of(clan), Trinkets.text_of(clan)])]
				flow.trinkets_grey.erase(clan)
				flow.trinkets.append(clan)
				flow.event("trinket", {"clan": clan})
			else:
				said = said.slice(-1) + [State.sys_line(str(lines.given) % [_who.name, Trinkets.name_of(clan), Trinkets.text_of(clan)])]
				flow.trinkets.append(clan)
				flow.event("trinket", {"clan": clan})
	s.say(said)
	_celebrate(s, clan, test)
	_add(s, str(t.lines.leave), str(t.lines.not_now_sub), "leave", {})


## The row that ends the run with this clan (its ending, rules/trinkets.gd), for a lord whose test was passed.
func _celebrate(s, clan: String, test: Array) -> void:
	if test.is_empty() or not Trinkets.known(clan) or s.testing:
		return
	var lines: Dictionary = Trinkets.table().lines
	_add(s, str(lines.celebrate), str(lines.celebrate_sub) % Clans.title(clan), "celebrate", {})


## How far this lord's test has got this run.
func _progress(s) -> Dictionary:
	var key := "%d|%s" % [s.run_seed, str(_who.clan)]
	if not _tests.has(key):
		_tests[key] = {"heard": false, "passed": 0, "fails": 0}
	return _tests[key]
