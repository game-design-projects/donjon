## The one asking has had enough of you: two wrong answers to what it asked you to say, or its request refused twice, and it
## stops asking and fights. Only an asker does this, never a lord. What each race says and the numbers are in data/npcs.json
## (`temper`); the stages `request`, `envoy` and `envoy_say` do the talking.
extends RefCounted

const Content = preload("res://src/rules/content.gd")
const Monster = preload("res://src/rules/monster.gd")
const Rng = preload("res://src/utils/rng.gd")

const SALT := 977 # its own draws, off the floor's seed: the fights and the floor are left as they were


static func table() -> Dictionary:
	return Content.table("npcs").temper


## What one of this race says: `what` is "sure" (to a first no), "mad" (to the second) or "wrong" (to the last wrong answer).
static func line(what: String, species: String) -> String:
	var said: Dictionary = table()[what]
	return str(said.get(species, said.other))


## Whether this one can lose its temper at all: a lord keeps its own count and its own patience (stages/envoy.gd).
static func has_one(who: Dictionary) -> bool:
	var lord = who.get("lord", false) # an asker in a hall says true, the floor's own asker names the lord's clan
	return not (lord is bool and lord) and not (lord is String and lord != "") and str(who.get("title", "")) == ""


## One more wrong answer is counted against the one asking (kept on it, so the floor's save has it). True when that was the last
## it will hear.
static func wrong(who: Dictionary) -> bool:
	who.wrong = int(who.get("wrong", 0)) + 1
	return int(who.wrong) >= int(table().wrong_most)


## The one asking becomes a monster where it stood, with its own name, angry: it is off the floor's askers and among its
## monsters, in front of the champion, which stays the last of them. Returns it.
static func turn(f, who: Dictionary):
	var roster: Array = Content.table("encounter").roster
	var entry: Dictionary = roster[0].duplicate()
	for e in roster:
		if str(e.species) == str(who.species):
			entry = e.duplicate()
	entry.species = str(who.species)
	entry.hp = roundi(float(entry.hp) * (f.hp_scale if f.hp_scale > 0.0 else 1.0))
	var m = Monster.make(Rng.new(Rng.offset(f.seed_value, SALT + f.monsters.size())), entry, who.cell)
	m.name = str(who.name).to_upper()
	m.meters.anger = maxf(float(m.meters.anger), float(table().anger))
	m.meters.friendliness = minf(float(m.meters.friendliness), float(table().friendliness))
	if not f.quester.is_empty() and f.quester.cell == who.cell:
		f.quester = {}
	f.envoys = f.envoys.filter(func(e): return e.cell != who.cell)
	var at: int = f.monsters.size() - 1 if not f.monsters.is_empty() and f.monsters.back().boss else f.monsters.size()
	f.monsters.insert(at, m)
	return m
