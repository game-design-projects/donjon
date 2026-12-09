## A monster with a request: what it wants, and whether you'll do it; when it's done, you are paid and it goes. Nothing here takes a turn.
## Say NO to one that isn't a lord and it asks if you are sure; say NO again and it fights you (rules/tempers.gd).
extends "res://src/game/stages/list_stage.gd"

const Clans = preload("res://src/rules/clans.gd")
const Content = preload("res://src/rules/content.gd")
const Envoy = preload("res://src/game/stages/envoy.gd")
const Lords = preload("res://src/rules/lords.gd")
const Requests = preload("res://src/rules/requests.gd")
const State = preload("res://src/game/state.gd")
const Tempers = preload("res://src/rules/tempers.gd")

var _status := ""
var _asked := "" # "new" while it waits on a yes or no, "sure" while it asks if you mean your no
var _rows: Array = [] # what each line of the menu does: "take", "pay", "leave", "no" or "no_again"


func enter(flow, args: Dictionary) -> void:
	var s = flow.state
	var q: Dictionary = s.floor_map.quester
	var t := Requests.table()
	var kind: Dictionary = t.kinds[q.kind]
	_status = Requests.status(q, s)
	_asked = ""
	var temper := Tempers.table()
	var what: String = kind.sub % Requests.subject(q, s.floor_map)
	s.hint = "ENTER CHOOSE · X LEAVE · I INFO"
	if args.get("sure", false): # you said no: it asks once whether you mean it
		var sure := Tempers.line("sure", str(q.species))
		flow.event("shout", {"text": sure, "species": q.species, "boss": false})
		s.say([State.speech(q.name, sure)])
		s.menu = [{"label": kind.yes, "sub": what}, {"label": temper.no_again, "sub": temper.no_again_sub}]
		_rows = ["take", "no_again"]
		_asked = "sure"
		s.hint = "ENTER CHOOSE · I INFO"
		return
	var words := Requests.speak(q, s)
	flow.event("shout", {"text": words, "species": q.species, "boss": false})
	var said := []
	if q.get("title", "") != "": # a lord says who it is before what it wants (rules/lords.gd)
		said.append(State.sys_line("%s, %s." % [q.name, q.title]))
	said.append(State.speech(q.name, words))
	s.say(said)
	if not s.questers_met.has(q.name): # heard now: its floor keeps the name for the next one, this keeps it for the run
		s.questers_met.append(q.name)
	match _status:
		"new":
			if Tempers.has_one(q): # you take it or refuse it to its face: there is no putting it off
				s.menu = [{"label": kind.yes, "sub": what}, {"label": temper.no, "sub": temper.no_sub}]
				_rows = ["take", "no"]
				_asked = "new"
				s.hint = "ENTER CHOOSE · I INFO"
			else: # a lord is not refused, and can wait
				s.menu = [{"label": kind.yes, "sub": what}, {"label": t.not_now, "sub": t.not_now_sub}]
				_rows = ["take", "leave"]
		"ready":
			s.menu = [{"label": kind.give, "sub": t.reward_sub % [int(t.gold), int(t.heal)]}, {"label": t.not_now, "sub": t.not_now_sub}]
			_rows = ["pay", "leave"]
		_:
			s.menu = [{"label": t.leave, "sub": what if _status == "waiting" else t.not_now_sub}]
			_rows = ["leave"]
	print("request: %s, %s" % [q.name, _status])


func pick(flow, index: int) -> void:
	match str(_rows[index]):
		"take":
			flow.state.floor_map.quester.taken = true
			print("request: taken")
			await _leave(flow, Requests.table().kinds[flow.state.floor_map.quester.kind].sub % Requests.subject(flow.state.floor_map.quester, flow.state.floor_map))
		"pay":
			await _paid(flow)
		"no":
			await flow.go("request", {"sure": true})
		"no_again":
			await Envoy.turns_on_you(flow, flow.state.floor_map.quester, "mad")
		_:
			await cancel(flow)


## X: walking off from one that has just asked is a no, and from "are you sure?" it is hearing it again (as stages/envoy.gd).
func cancel(flow) -> void:
	if _asked != "":
		await flow.go("request", {"sure": _asked == "new"})
		return
	if _status == "failed":
		flow.state.floor_map.quester = {}
		print("request: it has nothing more to say")
	await _leave(flow, Requests.table().farewell)


func _leave(flow, line: String) -> void:
	await flow.go("explore", {"lines": [State.sys_line(line)]})


func _paid(flow) -> void:
	var s = flow.state
	var q: Dictionary = s.floor_map.quester
	var t := Requests.table()
	var got := Requests.settle(q, s)
	if q.get("redeem", false): # a lord of a clan you angered: the way back is paid (rules/lords.gd)
		var mine: Dictionary = Lords.redemption()
		var name: String = Clans.title(str(q.lord))
		flow.announce(str(mine.done_title) % name.to_upper(), str(mine.done_line) % name)
	elif q.get("big", false): # a lord's second favour: the clan is sworn (rules/lords.gd)
		var pact: Dictionary = Lords.pact()
		var clan_name: String = Clans.title(str(q.lord))
		flow.announce(str(pact.title) % clan_name.to_upper(), str(pact.line) % clan_name)
		if got.joined: # it fills a place, and a full table is an achievement like any other (rules/achievements.gd)
			flow.event("lord_joined", {"species": str(q.species)})
	else:
		flow.announce(t.done_title, t.done_line % [got.gold, got.healed])
	flow.event("sound", {"name": "good"})
	var thanks: String = Requests.thanks(q, s.floor_map)
	flow.event("shout", {"text": thanks, "species": q.species, "boss": false})
	s.floor_map.quester = {}
	await flow.go("explore", {"lines": [State.speech(q.name, thanks)]})
