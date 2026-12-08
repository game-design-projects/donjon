## Authored, source-labeled evidence. A theory is the player's writing; it never becomes a world fact.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Clans = preload("res://src/rules/clans.gd")
const Living = preload("res://src/rules/living.gd")
const Lore = preload("res://src/rules/lore.gd")
const Rng = preload("res://src/utils/rng.gd")
const Secrets = preload("res://src/rules/secrets.gd")
const SALT := 812
const NOTE_MAX := 500
const THEORY_MAX := 12
const MAX_PRESENTED := 25 # ten records plus fifteen possible wall writings
const ARTICLES := ["A ", "An ", "The "] # what a title may open with, dropped when the record is named in a sentence

static func clues() -> Array:
	return Content.table("investigation").clues

static func clue(id: String) -> Dictionary:
	for c in clues():
		if c.id == id:
			return c
	if id.begins_with("lore_") and Lore.known(id.trim_prefix("lore_")):
		var parts := id.trim_prefix("lore_").split("-")
		var writing := Lore.piece(int(parts[0]), str(parts[1]))
		return {"id": id, "floor": int(parts[0]), "place": "wall", "title": writing.title, "source": "wall writing", "text": writing.text, "links": [], "topic": ["wick", "crew", "burrow", "cycle", "door"][int(parts[0]) - 1]}
	return {}

## A record's name inside a sentence, from its title: "A mended torch wick" is "the mended torch wick", "The Crew's
## tally" is "the Crew's tally", and a title that opens with whose it is ("Wick's unfinished account") stays as it is.
## A wall writing is named as one, with its heading as it is written.
static func named(c: Dictionary) -> String:
	var title := str(c.title)
	if str(c.get("source", "")) == "wall writing":
		return "the wall writing \"%s\"" % title
	for article in ARTICLES:
		if title.begins_with(article):
			return "the " + title.trim_prefix(article)
	if title.get_slice(" ", 0).ends_with("'s"):
		return title
	return "the " + title.left(1).to_lower() + title.substr(1)

static func for_floor(depth: int, place: String) -> Dictionary:
	for c in clues():
		if int(c.floor) == depth and c.place == place:
			return c
	return {}

## Separate seeded draw leaves the existing floor and combat rolls intact.
static func place(f, depth: int, walk: Dictionary, hall: Vector2i) -> void:
	var main := for_floor(depth, "stairs")
	if main.is_empty():
		return
	f.evidence.append({"cell": f.stairs, "id": str(main.id)})
	var other := for_floor(depth, "quiet")
	if other.is_empty():
		return
	var stood := {f.stairs: true}
	for m in f.monsters:
		stood[m.cell] = true
	var reachable := walking_reach(f)
	for c in walk.order:
		if not reachable.has(c):
			stood[c] = true
	var cell: Variant = Secrets.quiet_spot(Rng.new(Rng.offset(f.seed_value, SALT)), f, walk, hall, stood)
	if cell == null:
		var reserved: Dictionary = f.reserved()
		for c in walk.order:
			if reachable.has(c) and c != f.start and not stood.has(c) and not reserved.has(c):
				cell = c
				break
	if cell != null:
		f.evidence.append({"cell": cell, "id": str(other.id)})

## Actual corridors a player can walk without stepping through a trader, asker, or teleport pad.
static func walking_reach(f) -> Dictionary:
	var seen := {f.start: true}
	var queue: Array = [f.start]
	var at := 0
	while at < queue.size():
		var c: Vector2i = queue[at]
		at += 1
		for d in f.DIRS:
			var next: Vector2i = c + d
			if f.is_open(next) and not f.in_the_way(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen

static func collect(s, id: String) -> bool:
	if clue(id).is_empty() or s.evidence.has(id):
		return false
	s.evidence.append(id)
	s.active_evidence = id
	return true

static func note(s, id: String, words: String) -> bool:
	if not s.evidence.has(id):
		return false
	s.observations[id] = words.strip_edges().left(NOTE_MAX)
	return true

static func theory(s, words: String, links: Array) -> bool:
	var written := words.strip_edges().left(NOTE_MAX)
	if written == "" or s.theories.size() >= THEORY_MAX:
		return false
	for id in links:
		if not id is String or not s.evidence.has(id):
			return false
	s.theories.append({"text": written, "links": links.duplicate()})
	return true

static func revise(s, index: int, words: String, links: Array) -> bool:
	if index < 0 or index >= s.theories.size():
		return false
	var written := words.strip_edges().left(NOTE_MAX)
	if written == "":
		return false
	for id in links:
		if not id is String or not s.evidence.has(id):
			return false
	s.theories[index] = {"text": written, "links": links.duplicate()}
	return true

## What this individual can reasonably say: its clan or own role grants a perspective, not global truth.
static func response(m, id: String) -> Dictionary:
	var c := clue(id)
	if c.is_empty():
		return {}
	var clan: String = Clans.of(m.species)
	var topic: String = str(c.topic)
	var familiar: bool = (topic == "stone" and clan == "old_stone") or (topic == "crew" and clan == "crew") or (topic == "burrow" and clan in ["burrow", "hoard"]) or (topic == "vex" and clan == "hoard")
	var wary: bool = float(m.living.get("resentment", 0.0)) > float(m.living.get("trust", 0.0)) + 20.0
	if wary:
		return {"line": "You brought a record, but I remember how you treated me. I'm not explaining it to you.", "event": "question", "effect": -4.0}
	if topic == "door" and str(m.name).to_upper() == "VEXALITH":
		return {"line": "I cut a place for two. Those names tell you who stood there, not what waited beyond.", "event": "question", "effect": 2.0}
	if topic == "crew" and clan == "coil":
		return {"line": "Their tally leavesss out the sssnakes they hunted. That page isss a lie.", "event": "insult", "effect": -7.0}
	if topic == "vex" and clan == "crew":
		return {"line": "Bait for the greedy? So the Hoard was callin' us greedy before we even got to the Door.", "event": "insult", "effect": -5.0}
	if topic == "wick" and clan == "burrow":
		return {"line": "...her light came after the fire. ...she is sorry. before fire? after? ...don't know.", "event": "question", "effect": 4.0}
	if topic == "cycle" and float(m.living.get("emotions", {}).get("fear", 0.0)) > 40.0:
		return {"line": "Don't make me watch the halls fold again. Put that page away.", "event": "question", "effect": -2.0}
	if familiar:
		var line: String = {
			"stone": "...those seams are older than Vexalith's halls. ...they are ours. ...do not call them someone else's.",
			"crew": "We count each other 'cause the walls take you easy when you're alone.",
			"burrow": "...fire was real. some remember being saved. some remember burning.",
			"vex": "A door for two was the plan. The sketch does not tell you whether the plan worked.",
		}.get(topic, "")
		return {"line": line, "event": "kindness", "effect": 12.0}
	if topic == "cycle" and m.has_trait("curious"):
		return {"line": "A hall drawn twice? Show me where the two drawings are different.", "event": "question", "effect": 5.0}
	return {"line": "I don't know enough to say what that means. Keep the record.", "event": "question", "effect": 1.0}

static func present(m, s, id: String) -> Dictionary:
	if not s.evidence.has(id):
		return {}
	var seen: Array = m.social.get("evidence_seen", [])
	if seen.has(id):
		return {"line": "I already told you what I know about that record.", "event": "question", "effect": 0.0}
	var answer := response(m, id)
	if answer.is_empty():
		return {}
	seen = seen.duplicate()
	seen.append(id)
	m.social.evidence_seen = seen.slice(-MAX_PRESENTED)
	Living.remember(m, str(answer.event))
	m.meters.friendliness = clampf(float(m.meters.friendliness) + float(answer.effect), 0.0, 100.0)
	return answer

## Free speech can cite only an actually collected record. A selected record is addressed as "this record".
static func mentioned(s, words: String) -> String:
	var lower := words.to_lower()
	if s.active_evidence != "" and ("this record" in lower or "this evidence" in lower or "this clue" in lower):
		return s.active_evidence
	for id in s.evidence:
		var c := clue(str(id))
		if str(id).replace("_", " ") in lower or str(c.title).to_lower() in lower:
			return str(id)
	return ""

## A monster addresses the support it has been shown, never certifies the player's interpretation.
static func discuss_theory(m, s, index: int) -> Dictionary:
	if index < 0 or index >= s.theories.size():
		return {}
	var links: Array = s.theories[index].links
	for id in links:
		if not s.evidence.has(id):
			return {}
	if links.is_empty():
		return {"line": "What have you found that makes you think so?", "effect": 0.0}
	var id: String = s.active_evidence if links.has(s.active_evidence) else str(links[0])
	var answer := present(m, s, id)
	if answer.is_empty():
		return {}
	return {"line": "About the %s: %s You decide what it means." % [str(clue(id).title).to_lower(), str(answer.line)], "effect": float(answer.effect)}

static func door_line(s) -> String:
	if s.evidence.has("paired_names") and s.evidence.has("wick_account") and s.evidence.has("fold_diagram") and s.evidence.has("vex_draft"):
		return "The names in pairs, Wick's notes, the survey and the door design all say the same thing: the Door opens because you brought a friend. What happened to everyone the halls took is still not known."
	return ""
