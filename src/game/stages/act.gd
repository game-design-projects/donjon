## ACT: read the monster for free, do something it reacts to (each species has three), or say one line.
extends "res://src/game/stages/list_stage.gd"

const Clans = preload("res://src/rules/clans.gd")
const Combat = preload("res://src/rules/combat.gd")
const Content = preload("res://src/rules/content.gd")
const Envoys = preload("res://src/rules/envoys.gd")
const Investigation = preload("res://src/rules/investigation.gd")
const Reveal = preload("res://src/rules/reveal.gd")
const State = preload("res://src/game/state.gd")
const Texts = preload("res://src/game/texts.gd")

const CHECK := 0
const CASHES_IN := ["bandit", "snake"] # these two can be paid off


func enter(flow, _args: Dictionary) -> void:
	var s = flow.state
	var m = s.foe
	var items := [{"label": "CHECK", "sub": "Free: read one thing about it"}]
	for a in _acts(m):
		var pays: bool = m.species in CASHES_IN and a.intent == "gold"
		var tip: String = (str(Clans.no_mercy().cut) % m.name if Clans.enraged(s, m) else Texts.GOLD_ACT_TIP) if pays else ""
		items.append({"label": a.label, "sub": tip})
	var errand: Dictionary = Envoys.to_ask(s, m) if flow.feature("clan-requests") else {}
	if m.spoke:
		items.append({"label": "SAY SOMETHING", "sub": "Already spoke this fight"})
	elif not errand.is_empty(): # the request that sent you here says what to ask (#287)
		items.append({"label": "SAY SOMETHING", "sub": str(errand.get("say_sub", errand.sub))})
	else:
		items.append({"label": "SAY SOMETHING", "sub": "Ask about stairs, the champion or another monster; one line per fight"})
	if s.active_evidence != "" and s.evidence.has(s.active_evidence):
		items.append({"label": "PRESENT EVIDENCE", "sub": str(Investigation.clue(s.active_evidence).title)})
	if not s.theories.is_empty():
		items.append({"label": "DISCUSS THEORY", "sub": str(s.theories.back().text).left(60)})
	s.menu = items
	s.hint = "ENTER PICK · ESC BACK · I INFO"


func pick(flow, index: int) -> void:
	var s = flow.state
	var m = s.foe
	var acts := _acts(m)
	if index == CHECK:
		s.say([State.sys_line(Texts.check_piece(m, Reveal.next_piece(m)))])
		await flow.go("menu")
	elif index <= acts.size():
		await _do_act(flow, acts[index - 1])
	elif index == acts.size() + 2 and s.active_evidence != "" and s.evidence.has(s.active_evidence):
		var decision: Dictionary = await flow.encounter.decide(m, [{"intent": "question", "w": 1.0}], "PRESENT EVIDENCE")
		var answer: Dictionary = Investigation.present(m, s, s.active_evidence)
		if answer.is_empty():
			return
		flow.encounter.judge("question")
		flow.event("sound", {"name": "good" if float(answer.effect) > 4.0 else "odd"})
		await flow.encounter.after_player([State.sys_line("You show %s %s." % [m.name, Investigation.named(Investigation.clue(s.active_evidence))]), State.speech(m.name, str(answer.line))], decision, false)
	elif index == acts.size() + 2 + int(s.active_evidence != "" and s.evidence.has(s.active_evidence)) and not s.theories.is_empty():
		var decision: Dictionary = await flow.encounter.decide(m, [{"intent": "question", "w": 1.0}], "DISCUSS THEORY")
		var answer: Dictionary = Investigation.discuss_theory(m, s, s.theories.size() - 1)
		if answer.is_empty():
			return
		flow.encounter.judge("question")
		await flow.encounter.after_player([State.sys_line("You tell %s your theory." % m.name), State.speech(m.name, str(answer.line))], decision, false)
	elif m.spoke:
		s.say([State.sys_line(Texts.already_spoke())])
		await flow.go("menu")
	else:
		await flow.go("talk")


func cancel(flow) -> void:
	await flow.go("menu")


## This species' ACTs, with its kind ones, so every monster gets a way to be befriended (some species' only friendly act
## otherwise is one a good share of them dislike).
func _acts(m) -> Array:
	var enc: Dictionary = Content.table("encounter")
	return enc.acts[m.species] + enc.kind_acts.get(m.species, [])


func _do_act(flow, act: Dictionary) -> void:
	var s = flow.state
	var m = s.foe
	if m.species in CASHES_IN and act.intent == "gold":
		await flow.encounter.offer_cut(m, act.label)
		return
	var decision: Dictionary = await flow.encounter.decide(m, [{"intent": act.intent, "w": 1.0}], act.label)
	flow.encounter.judge(act.intent)
	var tone: String = decision.feeling.get("tone", "odd")
	flow.event("sound", {"name": "good" if tone == "good" else ("bad" if tone == "bad" else "odd")})
	var line := "%s %s" % [Texts.you(act.label), Texts.foe_feels(m, decision.feeling)]
	await flow.encounter.after_player([State.sys_line(line)], decision)
