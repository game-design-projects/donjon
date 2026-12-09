## What a monster thinks. A mind answers questions about the monster and the player's words, and the answers are
## probabilities, never decisions: the game rolls them with its own Rng, so the odds belong to the code and a mind
## can be swapped (rules, a seeded random one for tests, or Jev over the network) without changing what can happen.
##
## Every question may take time (a mind that calls out to Jev has to wait), so callers `await` the answer; the
## game stays playable while it waits. This base class only says what the questions are; subclasses answer them.
extends RefCounted

const UNHEARD := -1.0 # sounds_like's answer when the line could not be judged

## For logs and the debug panel.
func label() -> String:
	return "mind"


## Which kind of words did the player type? Intent -> probability, adding up to 1. Intents are the keys of
## words.cues plus "other" (said something, nothing we know) and "gibberish".
func read_words(_text: String) -> Dictionary:
	return _unanswered("read_words")


## How much does what the player typed sound like `what` (a key of words.gd's SOUNDS: "hiss", "monotone", "likes_slimes")? 0..1.
## A clan's asker wants something said a certain way, and a request sends you to ask a dragon something (rules/envoys.gd).
## UNHEARD when nobody could judge it (Jev was asked and gave no answer): the line is then neither right nor wrong, and no
## rule stands in for Jev's ear. The one who asked says so and it is said again.
func sounds_like(_text: String, _what: String) -> float:
	return _unanswered("sounds_like")


## How does the monster feel after being hit? Feeling id -> probability.
func feeling_when_hit(_m) -> Dictionary:
	return _unanswered("feeling_when_hit")


## How does it feel about what the player said or did? `intents` is [{intent, w}]: one entry for an ACT button, a
## spread for typed words. Feeling id -> probability.
func feeling_when_told(_m, _intents: Array) -> Dictionary:
	return _unanswered("feeling_when_told")


## Would it accept mercy now? 0..1
func mercy(_m) -> float:
	return _unanswered("mercy")


## Would it join the party if asked now? 0..1
func join(_m) -> float:
	return _unanswered("join")


## How hard will its next attack press the player? 0 (gentle) .. 3 (relentless)
func pressure(_m) -> float:
	return _unanswered("pressure")


## Mercy and pressure together: what the game asks right after a feeling has changed the monster. The answers are the two
## questions' own, in this order (a seeded mind draws from one generator, so the order is part of its seed). A mind that has to
## pay for each question (Jev) can answer both at once.
func mercy_and_pressure(m) -> Dictionary:
	var odds: float = await mercy(m)
	var press: float = await pressure(m)
	return {"mercy": odds, "pressure": press}


## The feeling after a blow (`act` is a String) or after what the player said or did (`act` is [{intent, w}]), and, for a mind
## that pays a round trip for each question (Jev), the odds of mercy and the pressure of its next attack in the same trip:
## {"feelings": {feeling: probability}, "mercy": 0..1, "pressure": 0..3}, the last two -1 when the mind has only the feeling
## (the game then asks the pair after the feeling has landed). Mercy and pressure are about the monster as it stands when the
## question is asked, the blow or the words in `just_happened`, rather than as the feeling will leave it.
func feeling_and_odds(m, act) -> Dictionary:
	var feelings: Dictionary = await (feeling_when_hit(m) if act is String else feeling_when_told(m, act))
	return {"feelings": feelings, "mercy": -1.0, "pressure": -1.0}


## The mercy and pressure that came with a feeling (`feeling_and_odds`), now that the feeling has landed: the monster as it stands is
## the one they are about, so a mind that remembers its answers keeps them for it, and the menu that follows does not ask again.
func settle(_m, _mercy: float, _pressure: float) -> void:
	pass


func _unanswered(question: String):
	push_error("mind: %s doesn't answer %s" % [label(), question])
	return {} if question in ["read_words", "feeling_when_hit", "feeling_when_told"] else 0.0
