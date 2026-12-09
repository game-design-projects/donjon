## A mind that asks Jev, through the proxy (proxy/worker.js holds the key). Every question becomes one or two Jev
## questions about a small description of the monster; the answers are probabilities and the game rolls them as always.
## When the network can't answer (down, slow, a bad reply) the question goes to the fallback mind, so a fight never stalls.
extends "res://src/mind/mind.gd"

const Content = preload("res://src/rules/content.gd")
const Feelings = preload("res://src/rules/feelings.gd")
const Network = preload("res://src/network/network.gd")

const MERCY_Q := {"type": "noul", "instructions": "Would this monster accept mercy and stop fighting right now?"}
const PRESSURE_Q := {"type": "score", "instructions": "How hard will this monster press the player with its next attack? 0 gentle, 3 relentless.", "criteria": ["gentle", "firm", "fierce", "relentless"]}
const KNOWN_MAX := 64
## The longest a blow, a word or a refusal waits on Jev for what comes after it (the feeling, the mercy, the next attack's
## pressure): about as long as the blow's own picture lasts. Then the local rules answer, the fight goes on, and Jev's late
## answer is kept for the next time the same is asked. A fight must not stand still for a slow network.
const FIGHT_BUDGET_S := 1.0
## What each question asks, in the words the screen uses while it waits (and the mind card uses for the answer).
const ASKS := {"words": "WHAT DID YOUR WORDS MEAN?", "feeling": "HOW DOES IT FEEL?", "mercy": "WILL IT ACCEPT MERCY?", "pressure": "HOW HARD WILL IT ATTACK?", "join": "DOES IT WANT TO COME ALONG?", "sounds": "HOW DID THAT SOUND?"}
## What Jev is asked about a typed line, for each thing a request listens for (rules/envoys.gd).
const SOUNDS := {
	"hiss": "Is `player_said` a long, drawn-out snake hiss (like \"hissssssssss\"), rather than a short hiss or ordinary words?",
	"monotone": "Is `player_said` written in a flat, dull, monotone way, the way a rock in a wall would talk, with no excitement or emphasis?",
	"likes_slimes": "Is `player_said` asking, in any wording (plainly, jokingly or rudely), what dragons (or this dragon) think of slimes or whether they like them?",
	"nice": "Is `player_said` something nice, kind or complimentary said to the one being spoken to (a slime), rather than something neutral, mean or mocking?",
	"snake_lie": "Is `player_said` a claim, true or not, that makes snakes sound scary, dangerous or impressive?",
	"slime_sound": "Is `player_said` an imitation of a wet, blobby sound a slime would make (like \"bloop\", \"blorp\" or \"squelch\"), rather than ordinary words?",
	"dragon_praise": "Is `player_said` a description of a dragon that uses at least one admiring or cool adjective (like huge, mighty, golden or fierce)?",
	"expensive_theft": "Is `player_said` naming something of high value (a lot of money, jewels, a car, a crown, anything costly or priceless) as a thing that was stolen?",
	"likes_dungeon": "Is `player_said` saying, in any wording, yes: that the speaker likes it here in the dungeon?",
	"is_dragon": "Is `player_said` naming dragons (or a dragon) as its answer, in any wording?",
	"lullaby": "Does `player_said` sound even remotely like a song or a lullaby (sung words, la-la sounds, a rhyme, a hush, a 'sleep, little one'), rather than plain talk?",
	"boring": "Is `player_said` naming something that is actually boring or dull, like watching paint dry, waiting in a queue or counting grains of sand?",
	"falls": "Does `player_said` mention falling, dropping, letting go, landing on or crushing something, in any form?",
	"gold_or_money": "Is `player_said` naming gold, money, riches or wealth as its answer?",
	"excuse": "Is `player_said` even remotely an excuse? Anything that happened or got in the way counts, however silly, unlikely or short (a dead horse, traffic, a slime ate it), and when in doubt it counts. Only a refusal to give one, saying there is none, or just handing over the money does not.",
	"looks_good": "Is `player_said` a positive answer about how someone looks (beautiful, great, stunning, good), rather than a negative or neutral one?",
	"takes_gold": "The player stands in front of a dragon's hoard of gold and was asked what they want to do. Is `player_said` taking, grabbing, keeping, stealing or wanting the gold or treasure for themselves, in any wording?",
	"any_answer": "The player was asked 'What do you want to do?'. Is `player_said` an answer of any kind (something to do, a wish, a refusal, 'nothing', 'I don't know', a feeling), rather than gibberish, random letters or empty noise?",
	"says_no": "Is `player_said` saying no in any form (no, never, of course not, I hate them), rather than yes or something undecided?",
	"heavy_weight": "Is `player_said` claiming a very heavy weight (well over what a large person weighs, or as heavy as a boulder, a mountain or the like)?",
}


## A question still out: whoever asks the same thing meanwhile waits for this answer instead of asking again.
class Asking extends RefCounted:
	signal answered(value: float)


## A wait that ends when the answer comes or the time is up, whichever is first.
class Race extends RefCounted:
	signal over
	var done := false
	var value = null

var _url: String
var _fallback # a Mind
var _known := {} # a question and the monster's state when it was asked -> the answer, so the same question about the same monster is asked once
var _asking := {} # the same key -> an Asking, for a question that is out right now (asked ahead, see Encounter.think_ahead)

## `api_base` is where the proxy lives (https://…); `fallback` answers when Jev can't.
func _init(api_base: String, fallback) -> void:
	_url = api_base.rstrip("/") + "/api/jev"
	_fallback = fallback


func label() -> String:
	return "jev via %s" % _url


func read_words(text: String) -> Dictionary:
	var kinds := {}
	for k in Content.table("words").cues:
		kinds[k] = "The player is doing this: %s" % k.replace("_", " ")
	kinds["other"] = "Said something that is none of the above"
	kinds["gibberish"] = "Typed nonsense, not words"
	var a = await _choice({"player_said": text}, "Which kind of thing is `player_said`?", kinds, ASKS.words)
	return a if a != null else await _fallback.read_words(text)


func sounds_like(text: String, what: String) -> float:
	if not SOUNDS.has(what):
		push_error("jev: nothing to ask about '%s'" % what)
		return UNHEARD
	var a := await _noul({"player_said": text}, str(SOUNDS[what]), ASKS.sounds)
	return a if a >= 0.0 else UNHEARD # no rule stands in for Jev here: a typed line is judged by Jev or not at all


func feeling_when_hit(m) -> Dictionary:
	var a = await _choice(_state(m, {"just_happened": "the player hit it"}), "How does the monster feel after being hit?", _feelings(), ASKS.feeling)
	return a if a != null else await _fallback.feeling_when_hit(m)


func feeling_when_told(m, intents: Array) -> Dictionary:
	var said := intents.map(func(i): return "%s (%.1f)" % [i.intent, i.w])
	var a = await _choice(_state(m, {"just_happened": "the player showed: %s" % ", ".join(said)}), "How does the monster feel about what the player just did?", _feelings(), ASKS.feeling)
	return a if a != null else await _fallback.feeling_when_told(m, intents)


## What `ask` (a coroutine) answers, or null if `seconds` pass first. The question stays out: what it learns through `_once` is kept
## (`_known`) for the next time the same is asked; a late answer to `_feeling_and_odds` is dropped.
func _within(seconds: float, ask: Callable):
	var race := Race.new()
	var run := func():
		var answer = await ask.call()
		if not race.done:
			race.done = true
			race.value = answer
			race.over.emit()
	run.call() # not awaited: it may take longer than the wait
	if not race.done:
		Engine.get_main_loop().create_timer(seconds).timeout.connect(func():
			if not race.done:
				race.done = true
				race.over.emit())
		await race.over
	return race.value


func feeling_and_odds(m, act) -> Dictionary:
	var asked = await _within(FIGHT_BUDGET_S, func(): return await _feeling_and_odds(m, act))
	if asked is Dictionary:
		return asked
	print("jev: no answer for a blow in %.1f s, the local rules for it" % FIGHT_BUDGET_S)
	var feelings: Dictionary = await (_fallback.feeling_when_hit(m) if act is String else _fallback.feeling_when_told(m, act))
	# `local`: these are the rules' numbers, not Jev's, so the game does not keep them as Jev's answer for the monster (`settle`)
	return {"feelings": feelings, "mercy": await _fallback.mercy(m), "pressure": await _fallback.pressure(m), "local": true}


## The feeling, mercy and pressure questions in one request: one trip for what took two, one after the other.
func _feeling_and_odds(m, act) -> Dictionary:
	var state: Dictionary
	var question: String
	if act is String:
		state = _state(m, {"just_happened": "the player hit it"})
		question = "How does the monster feel after being hit?"
	else:
		var said := (act as Array).map(func(i): return "%s (%.1f)" % [i.intent, i.w])
		state = _state(m, {"just_happened": "the player showed: %s" % ", ".join(said)})
		question = "How does the monster feel about what the player just did?"
	var options := _feelings()
	var r := await _post(state, {"feeling": {"type": "choice", "instructions": question, "criteria": options}, "mercy": MERCY_Q, "pressure": PRESSURE_Q}, ASKS.feeling)
	var feelings = _choice_odds(_answer(r, "feeling"), options)
	var odds := _odds(_answer(r, "mercy"))
	var press := _score(_answer(r, "pressure"))
	print_verbose("jev: feeling, mercy and pressure in one request (%s)" % ("answered" if feelings != null and odds >= 0.0 and press >= 0.0 else "not fully answered"))
	if feelings == null:
		feelings = await (_fallback.feeling_when_hit(m) if act is String else _fallback.feeling_when_told(m, act))
	return {"feelings": feelings, "mercy": odds, "pressure": press}


func settle(m, odds: float, press: float) -> void:
	_remember_all({_key("mercy", m): odds, _key("pressure", m): press})


func mercy(m) -> float:
	var odds := await _once(_key("mercy", m), func(): return _odds(_answer(await _post(_state(m, {}), {"q": MERCY_Q}, ASKS.mercy), "q")))
	return odds if odds >= 0.0 else await _fallback.mercy(m)


func join(m) -> float:
	var state := _state(m, {})
	var a := await _once(_key("join", m), func(): return await _noul(state, "Would this monster join the player's party if asked right now?", ASKS.join))
	return a if a >= 0.0 else await _fallback.join(m)


func pressure(m) -> float:
	var asked = await _within(FIGHT_BUDGET_S, func(): return await _once(_key("pressure", m), func(): return _score(_answer(await _post(_state(m, {}), {"q": PRESSURE_Q}, ASKS.pressure), "q"))))
	return asked if asked != null and asked >= 0.0 else await _fallback.pressure(m)


## The answer for `key`: known, or joined while it is out, or asked now with `ask` (-> 0.. or -1 for no answer) and kept.
## A question asked ahead (nobody awaiting it) and asked again before Jev answers goes out once.
func _once(key: String, ask: Callable) -> float:
	if _known.has(key):
		return _known[key]
	if _asking.has(key):
		print_verbose("jev: already asking %s, waiting for that answer" % key.left(40))
		return await _asking[key].answered
	var waiting := Asking.new()
	_asking[key] = waiting
	var answer: float = await ask.call()
	_asking.erase(key)
	if answer >= 0.0:
		_remember(key, answer)
	waiting.answered.emit(answer)
	return answer


func _post(state: Dictionary, questions: Dictionary, what: String) -> Dictionary:
	return await Network.post_json(_url, {"state": state, "questions": questions}, {}, Network.TIMEOUT_S, what)


## Mercy and pressure after a feeling, in one request (the Worker takes up to 120 questions at once). The feeling stays its own
## request: its answer changes the monster, and these two are about the monster after that. An answer that is missing comes
## from the local rules; a half Jev did answer is kept, so asked on its own (the dodge thinking a mercy ahead) it costs no
## request, while the pair together is asked again until both halves are answered.
func mercy_and_pressure(m) -> Dictionary:
	var asked = await _within(FIGHT_BUDGET_S, func(): return await _mercy_and_pressure(m))
	if asked is Dictionary:
		return asked
	print("jev: no answer for the mercy and pressure in %.1f s, the local rules for them" % FIGHT_BUDGET_S)
	return {"mercy": await _fallback.mercy(m), "pressure": await _fallback.pressure(m)}


func _mercy_and_pressure(m) -> Dictionary:
	var mercy_key := _key("mercy", m)
	var pressure_key := _key("pressure", m)
	if _known.has(mercy_key) and _known.has(pressure_key):
		return {"mercy": _known[mercy_key], "pressure": _known[pressure_key]}
	var r := await _post(_state(m, {}), {"mercy": MERCY_Q, "pressure": PRESSURE_Q}, ASKS.pressure)
	var odds := _odds(_answer(r, "mercy"))
	var press := _score(_answer(r, "pressure"))
	print_verbose("jev: mercy and pressure in one request (%s)" % ("answered" if odds >= 0.0 and press >= 0.0 else "not fully answered"))
	var answered := {}
	if odds >= 0.0:
		answered[mercy_key] = odds
	if press >= 0.0:
		answered[pressure_key] = press
	if not answered.is_empty():
		_remember_all(answered)
	# The answer is what came back, never what the cache holds: making room for it may clear the cache first.
	return {"mercy": odds if odds >= 0.0 else await _fallback.mercy(m), "pressure": press if press >= 0.0 else await _fallback.pressure(m)}


func _feelings() -> Dictionary:
	var out := {}
	for id in Feelings.all():
		out[id] = str(Feelings.all()[id].get("label", id))
	return out


func _state(m, extra: Dictionary) -> Dictionary:
	var s := {"monster": {"species": m.species, "name": m.name, "boss": m.boss, "traits": m.traits, "meters": m.meters, "health": snappedf(m.hp_fraction(), 0.01)}}
	if not m.heard.is_empty():
		s["history"] = {"clan": m.heard.clan, "standing": m.heard.standing, "heard": m.heard.heard}
	if not m.living.is_empty():
		s["experience"] = m.living
	if not m.mood.is_empty():
		s["temporary"] = m.mood
		s["recent"] = {"intent": m.last_intent, "tried": m.tried}
	s.merge(extra)
	return s


## A choice question: label -> probability (adding up to 1), or null when Jev didn't answer.
func _choice(state: Dictionary, question: String, options: Dictionary, what := ""):
	var q := {"type": "choice", "instructions": question, "criteria": options}
	var answer = _answer(await _post(state, {"q": q}, what))
	var out = _choice_odds(answer, options)
	if out == null:
		print("jev: no usable answer to %s, local rules instead" % question)
	return out


## A choice answer as label -> probability (adding up to 1), or null when it is not one.
func _choice_odds(answer, options: Dictionary):
	if not (answer is Dictionary and answer.get("probabilities") is Dictionary):
		return null
	var out := {}
	var total := 0.0
	for k in options:
		var value = answer.probabilities.get(k)
		if not _valid_number(value, 0.0, 1.0):
			return null
		var p := float(value)
		out[k] = p
		total += p
	if total <= 0.0:
		return null
	for k in out:
		out[k] /= total
	return out


## A yes/no question: 0..1, or -1 when Jev didn't answer.
func _noul(state: Dictionary, question: String, what := "") -> float:
	var answer = _answer(await _post(state, {"q": {"type": "noul", "instructions": question}}, what))
	if answer is Dictionary and _valid_number(answer.get("noul"), 0.0, 1.0):
		return clampf(float(answer.noul), 0.0, 1.0)
	return -1.0


## The answer to the question named `id`, or null.
static func _answer(r: Dictionary, id := "q"):
	if not r.ok or not r.json is Dictionary:
		return null
	var answers = r.json.get("answers")
	return answers.get(id) if answers is Dictionary else null


## Yes/no as 0..1, or -1 when the answer is not one.
static func _odds(answer) -> float:
	return float(answer.noul) if answer is Dictionary and _valid_number(answer.get("noul"), 0.0, 1.0) else -1.0


## A 0..3 score, or -1 when the answer is not one.
static func _score(answer) -> float:
	return float(answer.score) if answer is Dictionary and _valid_number(answer.get("score"), 0.0, 3.0) else -1.0


static func _valid_number(value, low: float, high: float) -> bool:
	if not (value is float or value is int):
		return false
	var number := float(value)
	return is_finite(number) and number >= low and number <= high


func _key(kind: String, m) -> String:
	return kind + JSON.stringify(_state(m, {}))


func _remember(key: String, answer: float) -> void:
	_remember_all({key: answer})


## Keeps one reply's answers together when making room: remembered one at a time, the second could find the cache full and
## clear it, throwing the first away, so the pair would be asked again on the next menu.
func _remember_all(answers: Dictionary) -> void:
	var added := 0
	for key in answers:
		if not _known.has(key):
			added += 1
	if _known.size() + added > KNOWN_MAX:
		_known.clear()
	for key in answers:
		_known[key] = answers[key]
