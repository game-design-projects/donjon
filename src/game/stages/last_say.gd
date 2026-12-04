## Behind the Last Door with the champion the trinkets brought back (encounter.gd `_revive`): the hoard in front of you, and he
## asks what you want to do. One typed line, which the mind judges twice: is it taking the gold, and if not, is it an answer at
## all. Taking it throws you back to the top (a new run, with the trinkets still grey). Anything else that is an answer is the
## true ending (stages/end.gd). Something that is no answer, or that nobody could judge, is asked again.
extends "res://src/game/stages/stage.gd"

const Envoys = preload("res://src/rules/envoys.gd")
const Floors = preload("res://src/rules/floors.gd")
const State = preload("res://src/game/state.gd")

const MAX_CHARS := 140
const STORY := "last_question" # its picture (data/story.json): the hoard, with a box to type in


func enter(flow, args: Dictionary) -> void:
	var s = flow.state
	var last := Floors.last_champion()
	var ask := str(last.after.ask)
	s.vignette = "door"
	s.menu = []
	s.hint = str(last.after.ask_hint)
	var before: Array = args.get("lines", [])
	s.say(before + [State.speech(str(last.name), ask)])
	var shown := ask if before.is_empty() else "%s %s" % [str(before[-1].text), ask]
	# not flow.story: it is told once a run, and this is asked for as long as it takes
	flow.event("story", {"id": STORY, "title": str(last.name), "text": shown, "pictured": flow.story_pictures.call(STORY)})
	print("last_say: %s asks" % last.name)


func handle(flow, key: String) -> void:
	if key == "cancel":
		flow.event("leave", {"to": "menu"})


## The line the player sent.
func submit(flow, raw: String) -> void:
	var s = flow.state
	var last := Floors.last_champion()
	var text := raw.strip_edges().left(MAX_CHARS)
	if text == "":
		return
	flow.event("said", {"text": text})
	s.listening = true
	var takes: float = await flow.mind.sounds_like(text, "takes_gold")
	var answer := takes
	if takes >= 0.0 and not Envoys.passes(takes):
		answer = await flow.mind.sounds_like(text, "any_answer")
	s.listening = false
	print("last_say: \"%s\" takes the gold %.2f, an answer %.2f" % [text, takes, answer])
	if takes < 0.0 or answer < 0.0: # nobody could judge it (Mind.UNHEARD)
		flow.event("sound", {"name": "bad"})
		await flow.go("last_say", {"lines": [State.sys_line(str(Envoys.table().lines.unheard))]})
	elif Envoys.passes(takes):
		await _greed(flow)
	elif not Envoys.passes(answer):
		flow.event("sound", {"name": "bad"})
		await flow.go("last_say", {"lines": [State.speech(str(last.name), str(last.after.not_answer))]})
	else:
		s.wish = text
		await flow.go("end", {"wish": text})


## You took it. It was bait the first time too: the run is over, not cleared, and the next one starts where every run starts.
func _greed(flow) -> void:
	var s = flow.state
	s.revived = false
	flow.event("sound", {"name": "sad"})
	flow.event("run_ended", {"how": "greed"})
	flow.close_run(false)
	print("last_say: took the gold, back to the top")
	await flow.new_run()
