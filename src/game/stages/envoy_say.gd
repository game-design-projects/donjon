## Saying something to a clan's asker (rules/envoys.gd): one typed line, which the mind judges (a hiss long enough, a voice flat
## enough). Enough and the request is done; not enough and the asker says so, and you may try again once: a second wrong
## answer to the same asker and it fights you (rules/tempers.gd). A lord's question is not counted that way.
extends "res://src/game/stages/stage.gd"

const Envoy = preload("res://src/game/stages/envoy.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const State = preload("res://src/game/state.gd")
const Tempers = preload("res://src/rules/tempers.gd")
const Trinkets = preload("res://src/rules/trinkets.gd")

const MAX_CHARS := 140

var _who := {}
var _request := {}
var _test := {} # a lord's question instead of a request (Envoys.lord_test): {ask, sounds, fail, pass, hint?}
var _fails := 0 # how many wrong answers this question has had


func enter(flow, args: Dictionary) -> void:
	var s = flow.state
	_who = args.who
	_request = args.get("request", {})
	_test = args.get("test", {})
	_fails = int(args.get("fails", 0))
	s.menu = []
	if not _test.is_empty():
		s.hint = str(Envoys.table().hall.test_hint)
		s.say([State.speech(str(_who.name), str(_test.ask))])
		return
	s.hint = str(Envoys.table().lines.say_hint)
	s.say([State.speech(str(_who.name), Envoys.speak(s, _request))])


## What the one asking listens for (a key of the mind's SOUNDS).
func wants() -> String:
	return str(_test.sounds) if not _test.is_empty() else str(_request.get("sounds", ""))


func handle(flow, key: String) -> void:
	if key == "cancel":
		await flow.go("envoy", {"who": _who})


## The line the player sent.
func submit(flow, raw: String) -> void:
	var s = flow.state
	var text := raw.strip_edges().left(MAX_CHARS)
	if text == "":
		await flow.go("envoy", {"who": _who})
		return
	flow.event("said", {"text": text})
	s.listening = true
	var score := 1.0 # with VEXALITH'S RELIC whatever you say is believed: nobody is asked to judge it
	if not s.relic:
		score = await flow.mind.sounds_like(text, wants())
	s.listening = false
	var said := State.sys_line(str(Envoys.table().lines.said) % text)
	if s.relic:
		said = State.sys_line("%s %s" % [str(said.text), str(Trinkets.table().lines.relic_believed) % str(_who.name)])
		flow.event("believed", {"who": str(_who.name)})
	print("envoy_say: \"%s\" sounds %.2f like %s" % [text, score, wants()])
	if score < 0.0: # nobody could judge it (Mind.UNHEARD): neither right nor wrong, and it is said again
		var lost := State.sys_line(str(Envoys.table().lines.unheard))
		flow.event("sound", {"name": "bad"})
		print("envoy_say: nobody could judge it")
		if not _test.is_empty():
			await flow.go("envoy", {"who": _who, "page": 99, "answered": {"lines": [said, lost]}})
		else:
			await flow.go("explore", {"lines": [said, lost]})
		return
	if not _test.is_empty(): # a lord's question: its answer to yours, and back to it for the next one or this one again
		var passed := Envoys.passes(score)
		var back := str(_test.pass) if passed else Envoys.test_fail(_test, _fails + 1)
		flow.event("sound", {"name": "good" if passed else "bad"})
		flow.event("shout", {"text": back, "species": str(_who.species), "boss": false})
		await flow.go("envoy", {"who": _who, "page": 99, "answered": {"passed": passed, "lines": [said, State.speech(str(_who.name), back)]}})
		return
	if Envoys.passes(score):
		var words := str(_request.done)
		flow.event("shout", {"text": words, "species": str(_who.species), "boss": false})
		await Envoy.finished(flow, _request, [said, State.speech(str(_who.name), words)])
		return
	if Tempers.wrong(_who): # one wrong answer too many
		await Envoy.turns_on_you(flow, _who, "wrong")
		return
	var no := str(_request.fail)
	flow.event("sound", {"name": "bad"})
	flow.event("shout", {"text": no, "species": str(_who.species), "boss": false})
	await flow.go("explore", {"lines": [said, State.speech(str(_who.name), no), State.sys_line(str(Tempers.table().warn) % str(_who.name))]})
