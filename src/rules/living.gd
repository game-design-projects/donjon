## Bounded first-hand experience. Clan hearsay stays separate in `heard`.
extends RefCounted

const EVENTS := {
	"fight": [-5.0, 9.0, 8.0], "threat": [-4.0, 6.0, 12.0],
	"insult": [-4.0, 8.0, 0.0], "kindness": [8.0, -3.0, -4.0],
	"peace": [6.0, -3.0, -3.0], "question": [1.0, 0.0, 0.0],
	"promise": [12.0, -4.0, -4.0], "betrayal": [-35.0, 35.0, 20.0],
	"apology": [8.0, -10.0, -3.0], "apology_refused": [0.0, 2.0, 0.0],
	"flee": [0.0, 0.0, -4.0]}
const MAX_MEMORIES := 8
const TASTE_EVENTS := ["joke", "flattery", "gold", "rush", "noise", "cheap", "join"]

static func knows(event: String) -> bool:
	return EVENTS.has(event) or event in TASTE_EVENTS

static func remember(m, event: String, direct := true) -> void:
	if not direct or not knows(event):
		return
	var state: Dictionary = m.living
	var delta: Array = EVENTS.get(event, [0.0, 0.0, 0.0]).duplicate()
	if event in TASTE_EVENTS:
		var liking: float = m.affinity(event)
		delta = [liking * 3.0, maxf(0.0, -liking) * 3.0, 5.0 if event == "joke" and m.has_trait("jumpy") else 0.0]
	var scale := 1.0
	if event in ["fight", "threat"] and (m.has_trait("jumpy") or m.has_trait("shy")):
		scale = 1.4
	elif event in ["insult", "betrayal"] and m.has_trait("proud"):
		scale = 1.4
	elif event in ["kindness", "peace", "promise"] and m.has_trait("lonely"):
		scale = 1.3
	state.trust = clampf(float(state.get("trust", 0.0)) + float(delta[0]) * scale, -100.0, 100.0)
	state.resentment = clampf(float(state.get("resentment", 0.0)) + float(delta[1]) * scale, 0.0, 100.0)
	var emotions: Dictionary = state.get("emotions", {}).duplicate()
	for key in ["fear", "gratitude", "hope", "curiosity", "shame"]:
		emotions[key] = maxf(0.0, float(emotions.get(key, 0.0)) - 2.0)
	emotions.fear = clampf(float(emotions.fear) + float(delta[2]) * scale, 0.0, 100.0)
	var feeling: String = {"kindness": "gratitude", "peace": "hope", "promise": "hope", "question": "curiosity", "insult": "shame"}.get(event, "")
	if feeling != "":
		emotions[feeling] = minf(100.0, float(emotions[feeling]) + 12.0 * scale)
	state.emotions = emotions
	var memories: Array = state.get("memories", []).duplicate(true)
	if not memories.is_empty() and memories.back().event == event:
		memories[-1].count = mini(9, int(memories[-1].count) + 1)
	else:
		memories.append({"event": event, "source": "direct", "count": 1})
	state.memories = memories.slice(-MAX_MEMORIES)
	m.living = state

static func mercy(m, base: float) -> float:
	return clampf(base + (float(m.living.get("trust", 0.0)) - 0.7 * float(m.living.get("resentment", 0.0))) / 220.0, 0.0, 1.0)

static func join(m, base: float) -> float:
	return clampf(base + (float(m.living.get("trust", 0.0)) - float(m.living.get("resentment", 0.0))) / 240.0, 0.0, 1.0)

## An apology must overcome the actual grudge; a proud monster needs more proof.
static func apologize(m) -> bool:
	var trust: float = float(m.living.get("trust", 0.0))
	var resentment: float = float(m.living.get("resentment", 0.0))
	var score: float = trust + (float(m.meters.get("friendliness", 0.0)) - m.threshold) * 0.5 - resentment * (1.2 if m.has_trait("proud") else 0.8)
	var accepted: bool = score >= -10.0
	remember(m, "apology" if accepted else "apology_refused")
	return accepted

## A legal choice at the existing action boundary: attack or hesitate for one turn.
static func combat(m, base: float) -> Dictionary:
	var state: Dictionary = m.living
	var fear: float = maxf(float(state.get("emotions", {}).get("fear", 0.0)), float(m.meters.get("fear", 0.0)))
	var timid: bool = m.has_trait("jumpy") or m.has_trait("shy") or m.has_trait("easily startled")
	var proud: bool = m.has_trait("proud") or m.has_trait("old battle scars")
	var turn: int = int(state.get("combat_turn", 0)) + 1
	state.combat_turn = turn
	if timid and fear >= 58.0 and turn - int(state.get("last_hesitate", -10)) >= 3 and not m.social.get("betrayed", false):
		state.last_hesitate = turn
		var emotions: Dictionary = state.get("emotions", {}).duplicate()
		emotions.fear = maxf(0.0, float(emotions.get("fear", 0.0)) - 12.0)
		state.emotions = emotions
		m.meters.fear = maxf(0.0, float(m.meters.fear) - 8.0)
		return {"pressure": base, "hesitate": true, "cue": "%s flinches and holds back." % m.name}
	var shift := clampf((float(state.get("resentment", 0.0)) - float(state.get("trust", 0.0))) / 180.0, -0.35, 0.45)
	if fear >= 45.0:
		shift += 0.3 if proud else -0.25
	return {"pressure": clampf(base + shift, 0.0, 4.2), "hesitate": false,
		"cue": "%s masks its fear with a harder attack." % m.name if fear >= 45.0 and proud else ""}
