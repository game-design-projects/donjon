## You reached the stairs. With real floors they lead on down: the log says how the floor went, and you go down or back to the
## main menu. The last floor's stairs end the run, and so do any stairs without the feature: the log sums up your route, and
## then a new run or the main menu. The very last door only opens for someone with a friend (last-door): alone you can turn back
## and look for one, or take the lonely way out, which ends the run without clearing it.
extends "res://src/game/stages/list_stage.gd"

const Envoys = preload("res://src/rules/envoys.gd")
const Investigation = preload("res://src/rules/investigation.gd")
const Floors = preload("res://src/rules/floors.gd")
const Legacy = preload("res://src/rules/legacy.gd")
const Practice = preload("res://src/rules/practice.gd")
const State = preload("res://src/game/state.gd")
const Survival = preload("res://src/rules/survival.gd")
const TestRoom = preload("res://src/rules/test_room.gd")
const Texts = preload("res://src/game/texts.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")

const TURN_BACK := 0
const LEAVE_ALONE := 1

var _at_door := false
var _at_open := false # the Last Door, open for you and the champion the trinkets brought back: GO THROUGH, or MAIN MENU
var _at_toll := false # the gate that wants someone left at its chain: HOLD IT YOURSELF, then one line per ally, then MAIN MENU
var _ways: Array = [] # the ways down on offer (Floors.paths)


func enter(flow, args: Dictionary) -> void:
	var s = flow.state
	s.foe = null
	_at_open = false
	if args.has("wish"): # what you said at the hoard was not "take it" (stages/last_say.gd)
		_at_door = false
		_at_toll = false
		_ways = []
		_true_ending(flow)
		s.hint = "ENTER PICK · ESC MAIN MENU"
		return
	if args.has("clan"): # a lord's celebration: the run ends in its hall, with its clan's ending
		_at_door = false
		_at_toll = false
		_ways = []
		_finish(flow, Trinkets.ending(str(args.clan)), "clan")
		s.hint = "ENTER PICK · ESC MAIN MENU"
		return
	flow.event("stairs")
	s.run_over = not s.practice and not s.testing and Floors.is_last(s.depth)
	_at_door = false
	_at_toll = false
	_ways = []
	if s.testing: # the test room's stairs are its way out: stay, or the main menu
		var room := TestRoom.table()
		s.vignette = "stairs"
		s.say([State.sys_line(str(room.out))])
		s.menu = [{"label": str(room.stay), "sub": str(room.stay_sub)}, {"label": "MAIN MENU", "sub": ""}]
		print("end: at the test room's way out")
	elif s.run_over and s.revived: # he is the friend the Door wanted
		s.run_over = false
		_at_open = true
		s.vignette = "door"
		s.say([State.sys_line(_after("opens", Texts.DOOR_HINT))])
		s.menu = [{"label": _after("through", "GO THROUGH"), "sub": _after("through_sub", "")}, {"label": "MAIN MENU", "sub": ""}]
		print("end: the Last Door opens for you and %s" % Floors.last_champion().name)
	elif s.run_over and flow.feature("last-door") and s.allies.is_empty():
		s.run_over = false
		_at_door = true
		s.vignette = "door"
		var shut := _after("door_" + _last_champion(s), Texts.DOOR_SHUT)
		s.say([State.sys_line(shut), State.sys_line(Texts.DOOR_HINT)])
		flow.story("door", str(Floors.premise().title), shut)
		s.menu = [{"label": "TURN BACK", "sub": "Find someone who will come with you"}, {"label": "LEAVE ALONE", "sub": "Ends the run, not cleared"}, {"label": "MAIN MENU", "sub": ""}]
		print("end: the Last Door stays shut, no allies")
	elif s.run_over:
		var behind: Dictionary = Floors.premise().get("behind", {})
		if not behind.is_empty(): # the door is open: what is behind it, and then how the run went
			flow.story("behind_door", str(behind.title), str(behind.text))
		_finish(flow, Texts.ending(s.tally, s.allies))
	elif s.practice:
		s.vignette = "stairs"
		s.say([State.sys_line(Practice.line("done"))])
		s.menu = [{"label": "GO DOWN", "sub": Practice.line("down_sub")}, {"label": "MAIN MENU", "sub": ""}]
		print("end: the practice floor done")
	elif s.visiting != "": # a clan's hall: its stairs go on down, as the floor's own would have
		_offer_ways(flow, [State.sys_line(str(Envoys.table().hall.out))])
	elif flow.feature("toll") and s.depth == int(Floors.toll().depth) and not s.allies.is_empty():
		_ask_toll(flow)
	else:
		_offer_ways(flow, [State.sys_line(Texts.floor_done(s.depth)), State.sys_line(s.summary() + ".")])
	s.hint = "ENTER PICK · ESC MAIN MENU"


func _offer_ways(flow, lines: Array) -> void:
	var s = flow.state
	s.vignette = "stairs"
	lines = lines + _record_line(s)
	s.say(lines)
	var branching: bool = flow.feature("branching")
	_ways = Floors.paths(s.run_seed, s.depth, true, s.lords_warren) if branching else []
	if branching: # no choice is offered with the feature off, so the mark waits for a stair that offers one
		s.lords_warren = [] # the offer is made once: the stairs below are the ones it was for
	if _ways.is_empty():
		_ways = [{"label": "GO DOWN", "sub": ""}]
	if flow.feature("clan-requests"): # a clan's teleporter, open once two of its requests are done (rules/envoys.gd)
		for clan in Envoys.ways(s):
			_ways.append(Envoys.way(str(clan)))
	s.menu = []
	for way in _ways:
		s.menu.append({"label": way.label, "sub": way.sub})
	s.menu.append({"label": "MAIN MENU", "sub": ""})
	print("end: B%dF done" % s.depth)


func _ask_toll(flow) -> void:
	var s = flow.state
	var toll := Floors.toll()
	_at_toll = true
	s.vignette = "gate"
	s.say([State.sys_line(Texts.floor_done(s.depth)), State.sys_line(toll.ask)] + _record_line(s))
	flow.story("gate", str(toll.title), str(toll.ask))
	s.menu = [{"label": toll.hold_label, "sub": toll.hold_sub % int(toll.hp)}]
	for a in s.allies:
		s.menu.append({"label": toll.leave_label % a.name, "sub": toll.leave_sub})
	s.menu.append({"label": "MAIN MENU", "sub": ""})
	print("end: the gate asks who stays, %d allies" % s.allies.size())


## 0 holds it yourself, the rest leave that ally. The health can't kill you: the choice is what you carry, not whether you live.
func _pay_toll(flow, index: int) -> void:
	var s = flow.state
	var toll := Floors.toll()
	var lines := []
	if index == 0:
		s.hp = maxi(1, s.hp - int(toll.hp))
		flow.event("sound", {"name": "hurt"})
		lines.append(State.sys_line(toll.held % int(toll.hp)))
		print("end: held the chain, HP %d" % s.hp)
	else:
		var ally = s.allies[index - 1]
		s.allies.erase(ally)
		s.left_behind.append(ally.name)
		for other in s.allies:
			other.loyalty = clampf(other.loyalty + float(toll.loyalty), 0.0, 100.0)
		flow.event("ally_left", {"species": ally.species})
		flow.event("sound", {"name": "sad"})
		lines.append(State.sys_line(toll.left % ally.name))
		if not s.allies.is_empty():
			lines.append(State.sys_line(toll.others))
		print("end: left %s at the chain, %d allies" % [ally.name, s.allies.size()])
	_at_toll = false
	s.selected = 0
	_offer_ways(flow, lines)


## The true ending: your words go to him, Wick gives back what she took, and he melts the hoard into the walls. The trinkets
## are whole again, and every run after this one starts with no bait (flow.gold_melted). After the ending a screen of words
## alone says his soul has crystallized into a relic: it is kept on every run, and everyone believes what you type from then on (stages/envoy_say.gd).
func _true_ending(flow) -> void:
	var last := Floors.last_champion()
	var after: Dictionary = last.after
	flow.story("vexalith_hope", str(last.name), str(after.hope))
	flow.story("wick_gold", str(after.wick_title), str(after.wick))
	flow.trinkets = Trinkets.clans()
	flow.trinkets_grey = []
	flow.gold_melted = true
	flow.event("hoard_melted")
	var told: Dictionary = after["true"]
	var first: bool = not flow.relic # his soul crystallizes once: the relic is kept from then on
	flow.relic = true
	_keep_relic(flow)
	_finish(flow, {"id": "end_true", "route": str(told.route), "text": str(told.text), "tail": str(told.tail) + ((" " + str(Trinkets.table().lines.relic_gain)) if first else "")}, "true")
	if first:
		flow.story("relic", "", str(after.relic))


func _keep_relic(flow) -> void:
	flow.state.relic = true
	flow.event("relic")


func _finish(flow, ending: Dictionary, how := "cleared") -> void:
	var s = flow.state
	s.run_over = true
	s.vignette = "door" if how == "lonely" else "ending"
	flow.event("run_ended", {"how": how, "clan": str(ending.id).trim_prefix("end_")} if how == "clan" else {"how": how})
	var embers: int = flow.close_run(how in ["cleared", "true"])
	var tail: String = ending.tail
	if how in ["clan", "true"]:
		tail += (" " + Legacy.line("carried") % embers) if embers > 0 else ""
	elif Survival.ending_note(s) != "":
		tail = Survival.ending_note(s)
	elif flow.feature("toll") and not s.left_behind.is_empty():
		tail = Floors.toll().ending % s.left_behind[-1]
	elif embers > 0:
		tail += " " + Legacy.line("carried") % embers
	if how == "cleared" and _last_champion(s) == "with": # the one who built the Door goes through it beside you
		tail += " " + _after("second", "")
	if how == "cleared":
		var reflection: String = Investigation.door_line(s)
		if reflection != "":
			tail += " " + reflection
	s.say([State.speech(ending.route, ending.text), State.sys_line(tail)] + _record_line(s))
	flow.story(str(ending.id), str(ending.route), str(ending.text))
	s.menu = [{"label": "NEW RUN", "sub": ""}, {"label": "MAIN MENU", "sub": ""}]
	print("end: %s" % ending.route)


## What became of the last champion this run: "slain", "spared", "with" (it walks beside you) or "" (not met, or not this floor).
func _last_champion(s) -> String:
	var boss := str(Floors.last_champion().name)
	if s.allies.any(func(a): return str(a.name) == boss):
		return "with"
	if s.floor_map == null:
		return ""
	for m in s.floor_map.monsters:
		if m.boss and str(m.name) == boss:
			return str(m.gone)
	return ""


## The last champion's line for a moment after its fight (`after` in data/floors.json), or `otherwise` when it has none.
func _after(key: String, otherwise: String) -> String:
	return str(Floors.last_champion().get("after", {}).get(key, otherwise))


func _record_line(s) -> Array:
	var c: Dictionary = Investigation.for_floor(s.depth, "stairs")
	if not c.is_empty() and s.evidence.has(str(c.id)):
		return [State.sys_line("You have %s in your journal. J opens it." % Investigation.named(c))]
	return []


func pick(flow, index: int) -> void:
	if _at_open:
		if index == 0:
			await flow.go("last_say")
		else:
			flow.event("leave", {"to": "menu"})
		return
	if _at_door:
		match index:
			TURN_BACK:
				await flow.go("explore", {"lines": [State.sys_line(Texts.DOOR_HINT)]})
			LEAVE_ALONE:
				_at_door = false
				flow.state.selected = 0
				var lonely := Texts.lonely_ending()
				lonely.text = _after("lonely_" + _last_champion(flow.state), str(lonely.text))
				_finish(flow, lonely, "lonely")
			_:
				flow.event("leave", {"to": "menu"})
		return
	if index == flow.state.menu.size() - 1:
		flow.event("leave", {"to": "menu"})
	elif flow.state.testing:
		await flow.go("explore", {"lines": [State.sys_line(str(TestRoom.table().line))]})
	elif _at_toll:
		_pay_toll(flow, index)
	elif flow.state.run_over:
		await flow.new_run()
	elif index < _ways.size() and _ways[index].has("hall"):
		print("end: through %s" % _ways[index].label)
		await flow.visit_hall(str(_ways[index].hall))
	elif index < _ways.size():
		print("end: taking %s" % _ways[index].label)
		await flow.next_floor(_ways[index])
	else:
		await flow.next_floor()


## Esc is the way out: the main menu, as the route screen's Esc always was.
func cancel(flow) -> void:
	flow.event("leave", {"to": "menu"})
